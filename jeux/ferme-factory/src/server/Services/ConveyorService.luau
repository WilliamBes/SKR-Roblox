-- Les convoyeurs de chaque ferme : posés à l'achat, ils portent leur article d'un bâtiment à l'autre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Convoyeurs = require(ReplicatedStorage.Shared.Convoyeurs)
local Convoyeur = require(script.Parent.Parent.Modeles.Convoyeur)
local FieldService = require(script.Parent.FieldService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local ConveyorService = {}

local TICK = 0.5

local belts: { [number]: { [string]: { model: Model, idle: number } } } = {}

local function refresh(farm: PlotService.Farm, data: any)
	for _, key in Config.BeltOrder do
		local belt = belts[farm.index][key]
		local owned = data ~= nil and data.owned[key] == true
		if owned and not belt then
			local model = Convoyeur.build(farm.folder, farm.cf, Config.Belts[key].path)
			model:SetAttribute("Key", key)
			model:SetAttribute("Base", farm.cf)
			model:SetAttribute("Active", false)
			model:AddTag("Convoyeur")
			belts[farm.index][key] = { model = model, idle = math.huge }
		elseif not owned and belt then
			belt.model:Destroy()
			belts[farm.index][key] = nil
		end
	end
end

function ConveyorService.init()
	for _, farm in PlotService.farms() do
		belts[farm.index] = {}
	end
	PlotService.onRefresh(refresh)
	Session.onTick(TICK, function(seconds)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if not farm then
				continue
			end
			for key, belt in belts[farm.index] do
				local moved = Convoyeurs.move(Config, data, key, seconds)
				if moved > 0 then
					belt.idle = 0
					if Config.Belts[key].from == "field" then
						FieldService.refreshOutput(player)
					end
					Session.changed(player)
				else
					belt.idle += seconds
				end
				local active = belt.idle < Config.BeltLook.linger
				if belt.model:GetAttribute("Active") ~= active then
					belt.model:SetAttribute("Active", active)
				end
			end
		end
	end)
end

return ConveyorService
