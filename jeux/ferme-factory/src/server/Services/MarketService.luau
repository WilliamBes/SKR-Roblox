-- Le marchand du village : des prix communs à tout le serveur qui bougent chaque minute,
-- la vente des caisses et les sacs de graines.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boutique = require(ReplicatedStorage.Shared.Boutique)
local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local CarryService = require(script.Parent.CarryService)
local FieldService = require(script.Parent.FieldService)
local Session = require(script.Parent.Session)

local MarketService = {}

-- Prix actuels en multiple du prix de marché, et leur histoire pour le tableau du village
local factors: { [string]: number } = {}
local history: { [string]: { number } } = {}
local random = Random.new()

local function chance(): number
	return random:NextNumber()
end

local function step()
	for _, item in Config.ItemOrder do
		factors[item] = Marche.step(factors[item], chance(), Config.Market)
		Marche.push(history[item], factors[item], Config.Market.history)
	end
end

-- La sauvegarde du joueur s'il se tient devant le marchand
local function customer(player: Player, spot: BasePart): any
	if not Session.near(player, spot.Position, Config.PromptReach) then
		return nil
	end
	return Session.data(player)
end

function MarketService.init()
	for _, item in Config.ItemOrder do
		factors[item] = 1
		history[item] = { 1 }
	end
	-- La courbe est déjà remplie à l'ouverture du serveur
	for _ = 2, Config.Market.history do
		step()
	end

	local village = workspace:FindFirstChild("Monde") :: Instance
	local merchant = village:FindFirstChild("Marchand", true) :: Instance
	local counter = merchant:FindFirstChild("Comptoir") :: BasePart
	local zone = merchant:FindFirstChild("ZoneVente", true) :: BasePart

	local sell = counter:FindFirstChild("Vendre") :: ProximityPrompt
	sell.Triggered:Connect(function(player)
		local data = customer(player, counter)
		if not data then
			return
		end
		local amount = Boutique.sell(Config, data, factors)
		if amount <= 0 then
			Session.hint(player, "hint_nothingToSell")
			return
		end
		CarryService.show(player)
		FieldService.refreshOutput(player)
		Session.notify(player, "msg_sold", { Marche.money(amount) }, "good")
		Session.changed(player)
	end)

	local shop = zone:FindFirstChild("Graines") :: ProximityPrompt
	shop.Triggered:Connect(function(player)
		local data = customer(player, zone)
		if not data then
			return
		end
		local given = Boutique.rescue(Config, data)
		if given > 0 then
			Session.notify(player, "msg_rescue", { given }, "good")
			Session.changed(player)
		end
		Session.send(player, "seedShop")
	end)

	Session.onAction("buyBag", function(player, data, count)
		if type(count) ~= "number" then
			return
		end
		if not Session.near(player, zone.Position, Config.PromptReach) then
			Session.hint(player, "hint_merchantFar")
			return
		end
		local seeds, reason = Boutique.buyBag(Config, data, count, chance)
		if not seeds then
			if reason ~= "bag" then
				Session.hint(player, if reason == "room" then "hint_noRoom" else "hint_noMoney")
			end
			return
		end
		Session.send(player, "bag", seeds)
		Session.changed(player)
	end)

	Session.onState(function(_, _, state)
		state.market = { factors = factors, history = history }
	end)
	Session.onTick(Config.Market.interval, function()
		step()
		for player in Session.all() do
			Session.changed(player)
		end
	end)
end

return MarketService
