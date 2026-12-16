-- Traite les achats Robux des developer products (ProcessReceipt).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local MeteorService = require(script.Parent.MeteorService)
local PlotService = require(script.Parent.PlotService)

local ShopService = {}

-- Chaque fonction renvoie false si elle n'a rien pu donner
local handlers: { [string]: (Player, any) -> boolean } = {
	Boost = function(player)
		EconomyService.addBoost(player, Config.Boost.duration)
		return true
	end,
	CashPack = function(player, data)
		local perSecond = Config.estimatedIncome(data.upgrades, data.rebirths) * Config.rebirthMultiplier(data.rebirths)
		local amount = math.max(Config.CashPackMinimum, perSecond * 60 * Config.CashPackMinutes)
		EconomyService.grant(player, amount, "IAP", "CashPack")
		return true
	end,
	MeteorShower = function(player)
		return MeteorService.shower(player, Config.MeteorShower.count, Config.MeteorShower.legendaries)
	end,
}

-- Un reçu peut arriver dès la connexion, avant que les données et l'usine soient prêtes : on attend
local function waitForPlot(player: Player): boolean
	local deadline = os.clock() + Config.Receipt.readySeconds
	while player.Parent and not PlotService.get(player) and os.clock() < deadline do
		task.wait(Config.Receipt.pollSeconds)
	end
	return player.Parent ~= nil and PlotService.get(player) ~= nil
end

function ShopService.init(store)
	local byId: { [number]: string } = {}
	for key, product in Config.Products do
		if product.id ~= 0 then
			byId[product.id] = key
		end
	end

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if not player or not waitForPlot(player) then
			-- Le joueur est parti ou n'est pas prêt : Roblox réessaiera plus tard
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local data = store:get(player)
		local key = byId[receipt.ProductId]
		local handler = key and handlers[key]
		if not data or not handler then
			warn("[Shop] Reçu non traité, produit : " .. tostring(receipt.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local saved = Regles.processReceipt(data.purchases, receipt.PurchaseId, os.time(), function()
			local ok, result = pcall(handler, player, data)
			if not ok or not result then
				warn("[Shop] Impossible de donner " .. key .. " : " .. tostring(result))
				return false
			end
			data.robuxSpent = (data.robuxSpent or 0) + (receipt.CurrencySpent or 0)
			return true
		end, function()
			return store:saveNow(player)
		end)
		if not saved then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return ShopService
