-- Le livreur de chaque ferme : il charge au stockage, conduit jusqu'au village, vend, achète des graines, puis
-- revient. Comme pour les autres employés, le serveur ne pose qu'un repère avec le but et la charge : chaque
-- appareil dessine le personnage et son véhicule (voir client/Fermiers).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Livraison = require(ReplicatedStorage.Shared.Livraison)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Bloc = require(script.Parent.Parent.Modeles.Bloc)
local MarketService = require(script.Parent.MarketService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)

local CourierService = {}

-- place : où il est ("home", "load" ou "sell") ; path : points qui restent ; goal : où mène ce trajet
type Courier = { anchor: Part, wait: number, at: { number }, place: string, path: { { number } }, goal: string? }

local couriers: { [number]: Courier } = {}
local lastSale: { [Player]: number } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

local function worker(): any
	return Config.Workers.courier
end

-- Où il s'arrête au village, dans le repère de cette ferme
local function stall(farm: PlotService.Farm): { number }
	local spot = farm.cf:PointToObjectSpace(Vector3.new(Config.Map.courier[1], 0, Config.Map.courier[2]))
	return { spot.X, spot.Z }
end

local function length(from: { number }, path: { { number } }): number
	local total = 0
	for _, spot in path do
		total += math.sqrt((spot[1] - from[1]) ^ 2 + (spot[2] - from[2]) ^ 2)
		from = spot
	end
	return total
end

-- Allure qui donne la durée voulue entre le stockage et le marchand, aller et retour
local function pace(farm: PlotService.Farm): number
	local way = length(Config.Farm.courier.load, Livraison.route(Config, "load", "sell", stall(farm)))
	return 2 * way / (worker().tripSeconds - 2 * worker().gesture)
end

-- Envoie le personnage vers spot, tourné ensuite vers face
local function go(farm: PlotService.Farm, courier: Courier, spot: { number }, face: { number }, speed: number)
	local ground = PlotService.at(farm, spot, 0.3).Position
	local look = PlotService.at(farm, face, 0.3).Position
	courier.wait += length(courier.at, { spot }) / speed
	courier.at = spot
	courier.anchor:SetAttribute("Speed", speed)
	courier.anchor:SetAttribute("Goal", CFrame.lookAt(ground, look))
end

local function showLoad(courier: Courier, crates: { any })
	local names = {}
	for _, crate in crates do
		table.insert(names, crate.item .. "." .. crate.rarity .. "." .. math.floor(crate.n) .. "." .. crate.cap)
	end
	courier.anchor:SetAttribute("Load", table.concat(names, ","))
end

local function leave(farm: PlotService.Farm, courier: Courier, to: string)
	courier.path = Livraison.route(Config, courier.place, to, stall(farm))
	courier.goal = to
end

-- Vers où il regarde une fois arrêté : prêt à repartir, ou face à l'étal
local function facing(farm: PlotService.Farm, place: string): { number }
	local spots = Config.Farm.courier
	if place == "home" then
		return { spots.home[1], spots.road }
	elseif place == "load" then
		return { 0, spots.load[2] }
	end
	local counter = farm.cf:PointToObjectSpace(Vector3.new(Config.Map.merchant[1], 0, Config.Map.merchant[2]))
	return { counter.X, counter.Z }
end

local function advance(player: Player, data: any, farm: PlotService.Farm, courier: Courier)
	local point = table.remove(courier.path, 1)
	if point then
		local face = courier.path[1] or facing(farm, courier.goal :: string)
		go(farm, courier, point, face, pace(farm) * Progression.staffSpeed(Config, data, "barn", "speed"))
		return
	end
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
	local waiting = Livraison.waiting(Config, data, factors)
	courier.anchor:SetAttribute("Status", if waiting == "price" then "price" else "")
	if waiting ~= "go" then
		if courier.place == "home" then
			courier.wait += worker().rest
		else
			leave(farm, courier, "home")
		end
	elseif courier.place == "load" then
		showLoad(courier, Livraison.load(Config, data, factors))
		Session.changed(player)
		leave(farm, courier, "sell")
	else
		leave(farm, courier, "load")
	end
end

local function appear(farm: PlotService.Farm): Courier
	local home = Config.Farm.courier.home
	local start = CFrame.lookAt(PlotService.at(farm, home, 0.3).Position, PlotService.at(farm, facing(farm, "home"), 0.3).Position)
	local anchor = Bloc.ghost(Bloc.part(farm.folder:FindFirstChild("Employes") :: Folder, Vector3.one, start, Color3.new()))
	anchor.Name = "Livreur"
	anchor.Transparency = 1
	anchor:SetAttribute("Owner", (farm.owner :: Player).UserId)
	anchor:SetAttribute("Kind", "courier")
	anchor:SetAttribute("Goal", start)
	anchor:SetAttribute("Action", "idle")
	anchor:SetAttribute("Status", "")
	anchor:SetAttribute("Load", "")
	anchor:AddTag("Fermier")
	return { anchor = anchor, wait = 1, at = home, place = "home", path = {}, goal = nil }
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
	-- Le véhicule qu'il conduit suit celui du joueur
	if courier then
		courier.anchor:SetAttribute("Vehicle", Livraison.vehicle(Config, data))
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
