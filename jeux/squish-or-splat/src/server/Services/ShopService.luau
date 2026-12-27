-- Achats en Robux. Un achat est donné et sauvegardé avant d'être confirmé à Roblox, jamais deux fois.
-- Un article dont l'id vaut 0 n'existe pas encore : caché en ligne, offert dans Studio pour les tests.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Achats = require(ReplicatedStorage.Shared.Achats)
local Config = require(ReplicatedStorage.Shared.Config)
local Presse = require(ReplicatedStorage.Shared.Presse)
local Quotidien = require(ReplicatedStorage.Shared.Quotidien)
local BonusService = require(script.Parent.BonusService)
local CapsuleService = require(script.Parent.CapsuleService)
local EventService = require(script.Parent.EventService)
local PressService = require(script.Parent.PressService)
local ProgressService = require(script.Parent.ProgressService)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)

local ShopService = {}

local WAIT = 30 -- secondes laissées à la sauvegarde d'un joueur pour arriver

local GIVE: { [string]: (Player, any) -> () } = {
	giant = function(player)
		EventService.order(player.DisplayName)
	end,
	rebirth = function(player, data)
		ProgressService.rebirth(player, data, true)
	end,
	-- Le jouet affiché dans la boutique : ni tirage, ni surprise
	toy = function(player, data)
		local family, rarity = Quotidien.toy(Config, os.time())
		local value = Presse.value(Config, data.upgrades.power, rarity) * Config.DailyToy.value
		PressService.give(player, data, { f = family, r = rarity, v = value }, "shop", true)
	end,
	-- Le jouet perdu revient, et sa crêpe reste dans la collection
	save = function(player, data)
		local lost = data.lost
		if lost.r == 0 then
			-- Reçu arrivé très tard, l'offre a déjà servi : un jouet du même prix ou mieux
			lost = { f = 1, r = Config.DailyToy.rarity, v = Presse.value(Config, data.upgrades.power, Config.DailyToy.rarity) }
		end
		data.lost = { f = 0, r = 0, v = 0 }
		PressService.give(player, data, { f = lost.f, r = lost.r, v = lost.v, s = lost.s }, "shop", true)
	end,
	rolls3 = function(_, data)
		data.capsules.paid += Config.Products.rolls3.rolls
	end,
	rolls10 = function(_, data)
		data.capsules.paid += Config.Products.rolls10.rolls
	end,
	boost = function(_, data)
		data.capsules.boost += Config.Products.boost.rolls
	end,
}

local function receipt(info: any): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local key = nil
	for name, product in Config.Products do
		if product.id ~= 0 and product.id == info.ProductId then
			key = name
		end
	end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	-- Un reçu peut arriver dès la connexion, avant la sauvegarde
	local deadline = os.clock() + WAIT
	while player and player.Parent and not Session.data(player) and os.clock() < deadline do
		task.wait(0.5)
	end
	local data = player and Session.data(player)
	if not key or not player or not data then
		if not key then
			warn("[Achats] produit inconnu : " .. tostring(info.ProductId))
		end
		return later -- Roblox redemandera
	end
	local done = Achats.receipt(data, tostring(info.PurchaseId), function()
		GIVE[key](player, data)
		Session.notify(player, "msg_thanks", nil, "good")
	end, function()
		return Session.saveNow(player)
	end)
	Session.changed(player)
	return if done then Enum.ProductPurchaseDecision.PurchaseGranted else later
end

function ShopService.init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		if not bought then
			return
		end
		for key, pass in Config.Passes do
			if pass.id ~= 0 and pass.id == id then
				BonusService.grant(player, key)
				Session.notify(player, "msg_thanks", nil, "good")
			end
		end
	end)
	MarketplaceService.ProcessReceipt = receipt

	Session.onAction("passToggle", function(player, data, key)
		if type(key) == "string" and BonusService.toggle(player, data, key) then
			CapsuleService.fit(player, data)
			StandService.refresh(player)
		end
	end)

	-- Le serveur ouvre la fenêtre d'achat : un joueur restreint ne peut pas la demander pour un tirage
	Session.onAction("buyRobux", function(player, data, key)
		if type(key) ~= "string" then
			return
		end
		local pass, product = Config.Passes[key], Config.Products[key]
		local item = pass or product
		if not item or (item.random and BonusService.get(player).restricted) then
			return
		end
		if (pass and BonusService.owns(player, key)) or (key == "save" and data.lost.r == 0) then
			return
		end
		if item.id == 0 then
			if RunService:IsStudio() then
				if pass then
					BonusService.grant(player, key)
				else
					GIVE[key](player, data)
				end
				Session.notify(player, "msg_thanks", nil, "good")
			end
		elseif pass then
			MarketplaceService:PromptGamePassPurchase(player, item.id)
		else
			MarketplaceService:PromptProductPurchase(player, item.id)
		end
	end)
end

return ShopService
