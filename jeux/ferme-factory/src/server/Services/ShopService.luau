-- Achats en Robux : passes possédés, et produits payés (ProcessReceipt) : boosts, boosts de serveur et packs. Un produit est
-- donné et sauvegardé avant d'être confirmé à Roblox, jamais deux fois. Un article dont l'id vaut 0 n'existe pas encore : il
-- est ignoré, sauf dans Studio, où il s'essaie gratuitement.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Achats = require(ReplicatedStorage.Shared.Achats)
local Config = require(ReplicatedStorage.Shared.Config)
local BienfaitService = require(script.Parent.BienfaitService)
local Session = require(script.Parent.Session)
local TitleService = require(script.Parent.TitleService)

local ShopService = {}

local WAIT = 30 -- secondes laissées à la sauvegarde d'un joueur pour arriver
local TRIES = 3 -- demandes à Roblox pour savoir si un pass est possédé

local passes: { [Player]: { [string]: boolean } } = {}

local function owns(player: Player, key: string): boolean
	if RunService:IsStudio() and table.find(Config.Studio.passes, key) then
		return true
	end
	local id = Config.Passes[key].id
	if id == 0 then
		return false
	end
	for try = 1, TRIES do
		local ok, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if ok then
			return result
		end
		task.wait(try * 2)
	end
	return false
end

local function load(player: Player, data: any)
	local list: { [string]: boolean } = {}
	passes[player] = list
	Achats.setPasses(data, list)
	for key in Config.Passes do
		task.spawn(function()
			if owns(player, key) and passes[player] == list then
				list[key] = true
				Session.changed(player)
			end
		end)
	end
end

-- Donne un produit payé, puis le sauvegarde. Renvoie vrai quand Roblox peut le considérer comme livré.
local function deliver(player: Player, data: any, key: string, id: string): boolean
	local new = data.purchases[id] == nil
	local done = Achats.receipt(Config, data, key, id, os.time(), function()
		return Session.saveNow(player)
	end)
	if new then
		local product = Config.Products[key]
		-- L'annonce d'un boost de serveur remercie déjà
		if product.boosts or product.passes then
			Session.notify(player, "msg_thanks", nil, "good")
		end
		TitleService.show(player, data)
		Session.changed(player)
		if product.server then
			BienfaitService.launch(player, data, product.server)
		end
	end
	return done
end

local function receipt(info: any): Enum.ProductPurchaseDecision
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
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox redemandera
	end
	return if deliver(player, data, key, info.PurchaseId) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

function ShopService.init()
	Session.onJoin(load)
	Session.onLeave(function(player)
		passes[player] = nil
	end)
	Session.onState(function(player, _data, state)
		state.passes = passes[player] or {}
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		local list = passes[player]
		if not bought or not list then
			return
		end
		for key, pass in Config.Passes do
			if pass.id ~= 0 and pass.id == id then
				list[key] = true
				Session.notify(player, "msg_thanks", nil, "good")
				Session.changed(player)
			end
		end
	end)
	MarketplaceService.ProcessReceipt = receipt
	-- Dans Studio, un produit pas encore créé sur Roblox s'essaie sans payer
	if RunService:IsStudio() then
		Session.onAction("testBuy", function(player, data, key)
			if type(key) == "string" and Config.Products[key] and Config.Products[key].id == 0 then
				deliver(player, data, key, "essai" .. os.clock())
			end
		end)
	end
end

return ShopService
