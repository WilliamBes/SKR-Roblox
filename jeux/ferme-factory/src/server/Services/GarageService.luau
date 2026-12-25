-- Le garage de chaque ferme (voir shared/Garage) : la station dressée à chacune des deux places suit le véhicule qui y dort,
-- la borne montre lequel, et le joueur choisit devant elle. Son menu s'ouvre sur l'appareil du joueur (voir client/Borne).
-- Un changement attend que l'ancien véhicule soit rentré et vide : voir VehicleService et CourierService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Modeles = script.Parent.Parent.Modeles
local Bloc = require(Modeles.Bloc)
local ModeleGarage = require(Modeles.Garage)
local Stations = require(Modeles.Stations)
local Vehicules = require(Modeles.Vehicules)
local Corps = require(script.Parent.Corps)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local GarageService = {}

local FARM = Config.Farm.garage
local REACH = 24 -- studs autour de la borne où le choix est permis

type Bay = { look: string, station: Model, shown: Model? }

local bays: { [string]: Bay } = {} -- « numéro de ferme.place »

-- Ce qu'on voit à une place : la station de quel véhicule, et faut-il y poser le véhicule lui-même ? Celui du joueur est
-- posé par VehicleService, celui du livreur dessiné par les appareils ; sans livreur, le véhicule qui lui est promis attend là.
local function wanted(data: any, place: string): (string, boolean)
	if not data then
		return "libre", false
	elseif place == "player" or (data.owned.courier and data.owned.barn) then
		return Garage.driven(Config, data, place), false
	end
	local kind = data.garage.now.courier
	return if kind == "" then "libre" else kind, kind ~= ""
end

-- Cette station et l'icône de la borne ont-elles toutes leurs formes ? (voir Formes.prete)
local function prete(kind: string): boolean
	return Formes.prete("station." .. kind, function(bin)
		Stations.build(bin, CFrame.identity, kind, 1)
		if kind ~= "libre" then
			Bloc.dessin(bin, Config.Vehicles[kind].icon, CFrame.identity, 1)
		end
	end, true)
end

local function show(farm: PlotService.Farm, data: any)
	local garage = farm.builds.garage
	if not garage then
		return -- pas encore construit
	end
	local model = garage.model :: Model
	local decor = model.Parent :: Instance
	for place, spot in FARM.places do
		local kind, alone = wanted(data, place)
		local key, look = `{farm.index}.{place}`, kind .. tostring(alone)
		local bay = bays[key]
		if bay and bay.look == look or not prete(kind) or (alone and not Vehicules.prete(kind)) then
			continue
		end
		if bay then
			bay.station:Destroy()
			if bay.shown then
				bay.shown:Destroy()
			end
		end
		local station = Stations.build(decor, PlotService.at(farm, spot, Config.Ground.road), kind, if spot[1] > FARM.at[1] then 1 else -1)
		local shown = if alone then Vehicules.build(kind, decor, PlotService.at(farm, Plan.garee(Config, place, kind), Config.Ground.road)) else nil
		bays[key] = { look = look, station = station, shown = shown }
		Corps.degager({ station })
		ModeleGarage.montre(model, place, if kind == "libre" then "" else Config.Vehicles[kind].icon)
	end
end

function GarageService.init()
	PlotService.onRefresh(show)
	-- Choisir le véhicule d'une place ; kind "" : le livreur reprend son vélo de service
	Session.onAction("garage", function(player, data, place, kind)
		local farm = PlotService.get(player)
		if not farm then
			return
		elseif not Session.near(player, PlotService.at(farm, FARM.kiosk).Position, REACH) then
			Session.hint(player, "hint_garageFar")
			return
		end
		if Garage.assign(Config, data, place, kind) then
			Session.changed(player)
		end
	end)
	Session.onTick(0.5, function()
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			if farm then
				-- Sans livreur, le véhicule qui lui est promis change tout de suite de place
				if not data.owned.courier and Garage.settle(data, "courier") then
					Session.changed(player)
				end
				show(farm, data)
			end
		end
	end)
end

return GarageService
