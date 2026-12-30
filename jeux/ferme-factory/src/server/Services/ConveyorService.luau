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

-- raccord : le bout de tapis tout droit que l'aiguillage d'une dérivation a remplacé
type Belt = { model: Model, idle: number, raccord: Instance? }
-- known : la sauvegarde pour laquelle la ferme a déjà été dressée ; old : les tapis que le joueur avait déjà en arrivant ; plugs :
-- la pelouse sur les tunnels pas encore creusés, par convoyeur
type Works = { belts: { [string]: Belt }, known: any, old: { [string]: boolean }, plugs: { [string]: Model } }

local works: { [number]: Works } = {}

-- Le chemin fait par le tapis jusqu'ici, et l'instant où on le note : chaque appareil continue le compte tout seul. quoi : "" pour le
-- tapis, "Tronc" pour la partie commune à deux tapis, jusqu'à leur aiguillage
local function mark(model: Model, active: boolean, quoi: string)
	local now = workspace:GetServerTimeNow()
	local avance = Convoyeurs.avance(model:GetAttribute(quoi .. "Avance") :: number, model:GetAttribute(quoi .. "Depuis") :: number, model:GetAttribute(quoi .. "Active") == true, now, Config.BeltLook.speed)
	model:SetAttribute(quoi .. "Avance", avance)
	model:SetAttribute(quoi .. "Depuis", now)
	model:SetAttribute(quoi .. "Active", active)
end

-- Ce qui tourne dans la ferme a changé : les sols et les témoins suivent. Le tronc tourne dès que l'un de ses deux tapis tourne
local function tourner(work: Works)
	for key, belt in work.belts do
		local fork = Config.Belts[key].fork
		local active = belt.model:GetAttribute("Active") == true
		local other = work.belts[fork or Convoyeurs.derivation(Config, key) or ""]
		local tronc = active or other ~= nil and other.model:GetAttribute("Active") == true
		if other and not fork and (belt.model:GetAttribute("TroncActive") == true) ~= tronc then
			mark(belt.model, tronc, "Tronc")
		end
		Convoyeur.tourne(belt.model, active, tronc)
	end
end

-- La dérivation de ce tapis vient d'être posée, ou enlevée : l'aiguillage remplace son bout droit, et le tronc a son propre compte
local function partager(belt: Belt, shared: boolean)
	local model = belt.model
	if shared then
		local raccord = model:FindFirstChild("Raccord")
		if raccord then
			raccord.Parent = nil
			belt.raccord = raccord
		end
	elseif belt.raccord then
		belt.raccord.Parent = model
		belt.raccord = nil
	end
	for _, name in { "Avance", "Depuis", "Active" } do
		model:SetAttribute("Tronc" .. name, if shared then model:GetAttribute(name) else nil)
	end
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
		local fork = Config.Belts[key].fork
		local owned = data ~= nil and data.owned[key] == true and (not fork or work.belts[fork] ~= nil)
		if owned and not belt and Formes.prete("tapis." .. key, function(bin)
			Convoyeur.build(bin, CFrame.identity, key)
		end, true) then
			if fork then
				partager(work.belts[fork], true)
			end
			work.belts[key] = build(farm, key, work.old[key] == true)
			tourner(work)
		elseif not owned and belt then
			belt.model:Destroy()
			if belt.raccord then
				belt.raccord:Destroy()
			end
			work.belts[key] = nil
			if fork and work.belts[fork] then
				partager(work.belts[fork], false)
			end
			tourner(work)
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
			local work, changed = works[farm.index], false
			for key, belt in work.belts do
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
					mark(belt.model, active, "")
					changed = true
				end
			end
			if changed then
				tourner(work)
			end
		end
	end)
end

return ConveyorService
