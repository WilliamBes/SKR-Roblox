-- Le marchand du village : des prix communs à tout le serveur qui bougent chaque minute,
-- la vente des caisses et les sacs de graines.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boutique = require(ReplicatedStorage.Shared.Boutique)
local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local CarryService = require(script.Parent.CarryService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)
local WorldService = require(script.Parent.WorldService)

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

-- Prix du moment, en multiples du prix de marché
function MarketService.factors(): { [string]: number }
	return factors
end

-- La sauvegarde du joueur s'il se tient devant l'étal
local function customer(player: Player, spot: BasePart): any
	if not Session.near(player, spot.Position, Config.PromptReach) then
		return nil
	end
	return Session.data(player)
end

local seedCounter: BasePart? = nil -- le comptoir du grainetier, une fois la place debout

local function open(place: Folder)
	local counter = (place:FindFirstChild("Marchand") :: Instance):FindFirstChild("Comptoir") :: BasePart
	local sell = counter:FindFirstChild("Vendre") :: ProximityPrompt
	sell.Triggered:Connect(function(player)
		local data = customer(player, counter)
		if not data then
			return
		end
		local before = data.money
		local amount = Boutique.sell(Config, data, factors)
		if amount <= 0 then
			Session.hint(player, "hint_nothingToSell")
			return
		end
		StatsService.sale(player, data, before, "Sale")
		CarryService.show(player)
		Session.notify(player, "msg_sold", { Marche.money(amount) }, "good")
		Session.changed(player)
	end)

	local seeds = (place:FindFirstChild("Grainetier") :: Instance):FindFirstChild("Comptoir") :: BasePart
	seedCounter = seeds
	local shop = seeds:FindFirstChild("Graines") :: ProximityPrompt
	shop.Triggered:Connect(function(player)
		local data = customer(player, seeds)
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

	WorldService.quand("place", open)

	Session.onAction("buyBag", function(player, data, count, crop)
		if type(count) ~= "number" or type(crop) ~= "string" then
			return
		end
		if not seedCounter or not Session.near(player, seedCounter.Position, Config.PromptReach) then
			Session.hint(player, "hint_merchantFar")
			return
		end
		local before = data.money
		local seeds, reason = Boutique.buyBag(Config, data, count, crop, chance)
		if not seeds then
			if reason == "room" or reason == "money" then
				Session.hint(player, if reason == "room" then "hint_noRoom" else "hint_noMoney")
			end
			return
		end
		StatsService.shop(player, data, before, "Seeds")
		-- Un gros achat n'envoie que le total de chaque rareté
		local totals = { 0, 0, 0 }
		for _, rarity in seeds do
			totals[rarity] += 1
		end
		Session.send(player, "bag", crop, totals, if count <= Config.SeedPurchase.reveal then seeds else nil)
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
