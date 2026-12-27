-- Les convoyeurs de chaque ferme : posés à l'achat, ils portent leur article d'un bâtiment à l'autre. Le serveur compte les
-- objets et dit quand le tapis tourne ; chaque appareil dessine ce qui avance dessus (voir client/Convoyeurs).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Convoyeurs = require(ReplicatedStorage.Shared.Convoyeurs)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Convoyeur = require(script.Parent.Parent.Modeles.Convoyeur)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local ConveyorService = {}

local TICK = 0.5

type Belt = { model: Model, idle: number }
-- known : la sauvegarde pour laquelle la ferme a déjà été dressée ; old : les tapis que le joueur avait déjà en arrivant ; plugs :
-- la pelouse sur les tunnels pas encore creusés, par convoyeur
type Works = { belts: { [string]: Belt }, known: any, old: { [string]: boolean }, plugs: { [string]: Model } }

local works: { [number]: Works } = {}

-- Le chemin fait par le tapis jusqu'ici, et l'instant où on le note : chaque appareil continue le compte tout seul
local function mark(model: Model, active: boolean)
	local now = workspace:GetServerTimeNow()
	local avance = Convoyeurs.avance(model:GetAttribute("Avance") :: number, model:GetAttribute("Depuis") :: number, model:GetAttribute("Active") == true, now, Config.BeltLook.speed)
	model:SetAttribute("Avance", avance)
	model:SetAttribute("Depuis", now)
	model:SetAttribute("Active", active)
	Convoyeur.tourne(model, active)
end

local function build(farm: PlotService.Farm, key: string, full: boolean): Belt
	local model = Convoyeur.build(farm.folder, farm.cf, key)
	model:SetAttribute("Key", key)
	model:SetAttribute("Base", farm.cf)
	model:SetAttribute("Active", false)
	model:SetAttribute("Rang", 1)
	model:SetAttribute("Depuis", workspace:GetServerTimeNow())
	model:SetAttribute("Avance", if full then Convoyeurs.trace(Config, key).length else 0)
	model:AddTag("Convoyeur")
	return { model = model, idle = math.huge }
end

local function refresh(farm: PlotService.Farm, data: any)
	local work = works[farm.index]
	-- À l'arrivée du joueur, le tapis est déjà chargé d'un bout à l'autre ; après un achat, il se remplit sous ses yeux
	if work.known ~= data then
		work.known = data
		work.old = if data then table.clone(data.owned) else {}
	end
	for _, key in Config.BeltOrder do
		local belt = work.belts[key]
		local owned = data ~= nil and data.owned[key] == true
		if owned and not belt and Formes.prete("tapis." .. key, function(bin)
			Convoyeur.build(bin, CFrame.identity, key)
		end, true) then
			work.belts[key] = build(farm, key, work.old[key] == true)
		elseif not owned and belt then
			belt.model:Destroy()
			work.belts[key] = nil
		end
		local plug = work.plugs[key]
		if work.belts[key] and plug then
			plug:Destroy()
			work.plugs[key] = nil
		elseif not work.belts[key] and not plug and #Convoyeurs.tranchees(Config, key) > 0 then
			work.plugs[key] = Convoyeur.bouchons(farm.folder, farm.cf, key)
		end
	end
end

function ConveyorService.init()
	for _, farm in PlotService.farms() do
		works[farm.index] = { belts = {}, known = nil, old = {}, plugs = {} }
		refresh(farm, nil)
	end
	PlotService.onRefresh(refresh)
	Session.onTick(TICK, function(seconds)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if not farm then
				continue
			end
			for key, belt in works[farm.index].belts do
				local moved, rarity = Convoyeurs.move(Config, data, key, seconds)
				if moved > 0 then
					belt.idle = 0
					if belt.model:GetAttribute("Rang") ~= rarity then
						belt.model:SetAttribute("Rang", rarity)
					end
					if Config.Belts[key].from == "field" then
						FieldService.refreshOutput(player)
					end
					Session.changed(player)
				else
					belt.idle += seconds
				end
				local active = belt.idle < Config.BeltLook.linger
				if belt.model:GetAttribute("Active") ~= active then
					mark(belt.model, active)
				end
			end
		end
	end)
end

return ConveyorService
