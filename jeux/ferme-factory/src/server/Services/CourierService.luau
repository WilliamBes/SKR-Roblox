-- Le livreur de chaque ferme : il charge au stockage, conduit jusqu'au village, vend, achète des graines, puis
-- revient. Comme pour les autres employés, le serveur ne pose qu'un repère avec le but et la charge : chaque
-- appareil dessine le personnage et son véhicule (voir client/Fermiers).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Livraison = require(ReplicatedStorage.Shared.Livraison)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Trajets = require(ReplicatedStorage.Shared.Trajets)
local Bloc = require(script.Parent.Parent.Modeles.Bloc)
local Deplacement = require(script.Parent.Deplacement)
local MarketService = require(script.Parent.MarketService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local CourierService = {}

-- place : où il est ("home", "load" ou "sell") ; goal : où mène le trajet en cours
type Courier = { anchor: Part, wait: number, place: string, goal: string? }

local couriers: { [number]: Courier } = {}
local lastSale: { [Player]: number } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

local function worker(): any
	return Config.Workers.courier
end

-- Trajet d'un de ses lieux à un autre
local function way(farm: PlotService.Farm, data: any, from: string, to: string): { Trajets.Point }
	return Trajets.livreur(Config, Progression.lanePaved(Config, data), from, to, Trajets.arret(Config, farm.index))
end

-- Allure qui donne la durée voulue entre le stockage et le marchand, aller et retour
local function pace(farm: PlotService.Farm, data: any): number
	local length = Trajets.longueur(Config, way(farm, data, "load", "sell")) + Trajets.longueur(Config, way(farm, data, "sell", "load"))
	return length / (worker().tripSeconds - 2 * worker().gesture)
end

local function showLoad(courier: Courier, crates: { any })
	local names = {}
	for _, crate in crates do
		table.insert(names, crate.item .. "." .. crate.rarity .. "." .. math.floor(crate.n) .. "." .. crate.cap)
	end
	courier.anchor:SetAttribute("Load", table.concat(names, ","))
end

local function showVehicle(courier: Courier, data: any)
	courier.anchor:SetAttribute("Vehicle", Garage.driven(Config, data, "courier"))
end

-- A-t-il un autre véhicule à prendre ?
local function waitsVehicle(data: any): boolean
	return data.garage.want.courier ~= data.garage.now.courier
end

local function leave(farm: PlotService.Farm, data: any, courier: Courier, to: string)
	local points = way(farm, data, courier.place, to)
	local seconds = Trajets.longueur(Config, points) / (pace(farm, data) * Progression.staffSpeed(Config, data, "barn", "speed"))
	Deplacement.suivre(farm, courier.anchor, points, seconds, Config.Paths.ease.drive)
	courier.wait += seconds
	courier.goal = to
end

local function advance(player: Player, data: any, farm: PlotService.Farm, courier: Courier)
	if courier.goal then
		-- Arrivé : le temps de charger ou de vendre. De retour à la ferme, il range les graines rapportées.
		courier.place = courier.goal :: string
		courier.goal = nil
		if courier.place ~= "sell" and Livraison.deliver(data) > 0 then
			Session.changed(player)
		end
		if courier.place ~= "home" then
			courier.wait += worker().gesture
			return
		end
	end

	local factors = MarketService.factors()
	if courier.place == "sell" then
		local amount = Livraison.sell(Config, data, factors)
		if amount > 0 then
			lastSale[player] = amount
			showLoad(courier, {})
		end
		Livraison.buy(Config, data, chance)
		Session.changed(player)
	end
	-- Un autre véhicule l'attend : il rentre le chercher, à vide
	if courier.place == "home" and Garage.settle(data, "courier") then
		showVehicle(courier, data)
		Session.changed(player)
	elseif courier.place == "load" and waitsVehicle(data) then
		leave(farm, data, courier, "home")
		return
	end
	local waiting = Livraison.waiting(Config, data, factors)
	courier.anchor:SetAttribute("Status", if waiting == "price" then "price" else "")
	if waiting ~= "go" then
		if courier.place == "home" then
			courier.wait += worker().rest
		else
			leave(farm, data, courier, "home")
		end
	elseif courier.place == "load" then
		showLoad(courier, Livraison.load(Config, data, factors))
		Session.changed(player)
		leave(farm, data, courier, "sell")
	else
		leave(farm, data, courier, "load")
	end
end

local function appear(farm: PlotService.Farm): Courier
	-- Il attend sous l'abri à véhicules, prêt à sortir
	local home = Config.Farm.courier.home
	local start = Deplacement.but(farm, home, { home[1], home[2] - 10 }, true)
	local anchor = Bloc.ghost(Bloc.part(farm.folder:FindFirstChild("Employes") :: Folder, Vector3.one, start, Color3.new()))
	anchor.Name = "Livreur"
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	anchor:SetAttribute("Kind", "courier")
	anchor:SetAttribute("Trajet", "")
	anchor:SetAttribute("Goal", start)
	anchor:SetAttribute("Action", "idle")
	anchor:SetAttribute("Status", "")
	anchor:SetAttribute("Load", "")
	anchor:AddTag("Fermier")
	return { anchor = anchor, wait = 1, place = "home", goal = nil }
end

local function refresh(farm: PlotService.Farm, data: any)
	local wanted = data ~= nil and data.owned.courier == true and data.owned.barn == true
	local courier = couriers[farm.index]
	if wanted and not courier then
		courier = appear(farm)
		couriers[farm.index] = courier
	elseif not wanted and courier then
		courier.anchor:Destroy()
		couriers[farm.index] = nil
		courier = nil
	end
	if courier then
		showVehicle(courier, data)
	end
end

function CourierService.init()
	PlotService.onRefresh(refresh)
	Session.onLeave(function(player)
		lastSale[player] = nil
	end)
	Session.onReset(function(player)
		lastSale[player] = nil
	end)
	Session.onAction("courier", function(player, data, above)
		if data.owned.courier and Livraison.setRule(Config, data, above) then
			Session.changed(player)
		end
	end)
	Session.onState(function(player, _data, state)
		state.courierSale = lastSale[player]
	end)
	Session.onTick(0.1, function(elapsed)
		for player, data in Session.all() do
			local farm = PlotService.get(player)
			local courier = farm and couriers[farm.index]
			if farm and courier then
				courier.wait -= elapsed
				if courier.wait <= 0 then
					advance(player, data, farm, courier)
				end
				courier.wait = math.max(courier.wait, -0.2)
			end
		end
	end)
end

return CourierService
