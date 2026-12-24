-- Le magasin de véhicules du village : la vente, puis le départ au volant. Son menu s'ouvre sur l'appareil du joueur (voir
-- client/MagasinVehicules).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)
local VehicleService = require(script.Parent.VehicleService)
local WorldService = require(script.Parent.WorldService)

local ConcessionService = {}

function ConcessionService.init()
	local counter: BasePart? = nil
	local exit: BasePart? = nil
	WorldService.quand("magasin", function(folder)
		local shop = folder:FindFirstChild("MagasinVehicules") :: Instance
		counter, exit = shop:FindFirstChild("Comptoir") :: BasePart, shop:FindFirstChild("Sortie") :: BasePart
	end)
	local function here(player: Player): boolean
		if counter and Session.near(player, counter.Position, Config.Map.shopReach) then
			return true
		end
		Session.hint(player, "hint_shopFar")
		return false
	end

	Session.onAction("buyVehicle", function(player, data, kind)
		local farm = PlotService.get(player)
		local before = data.money
		-- L'écran du joueur explique déjà pourquoi un véhicule ne s'achète pas
		if type(kind) ~= "string" or not farm or not here(player) or not Garage.buy(Config, data, kind) then
			return
		end
		StatsService.shop(player, data, before, kind)
		-- Le nouveau véhicule prend tout de suite la place de l'ancien, s'il est vide (voir VehicleService)
		PlotService.refresh(farm, data)
		-- Meilleur que celui du joueur, il devient le sien : prêt, ou en attente que l'ancien soit vide
		local mine = data.garage.want.player == kind
		Session.send(player, "vehicleBought", kind, mine, mine and data.garage.now.player == kind)
		Session.changed(player)
	end)
	-- Partir du magasin au volant : le véhicule attend devant le porche
	Session.onAction("driveOut", function(player, data)
		if data.vehicle == "" and here(player) and exit then
			VehicleService.ride(player, exit.CFrame)
		end
	end)
end

return ConcessionService
