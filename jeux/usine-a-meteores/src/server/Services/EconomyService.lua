-- Argent, améliorations, rebirths, revenu passif et envoi de l'état au client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local PassService = require(script.Parent.PassService)
local PlotService = require(script.Parent.PlotService)
local RestrictionService = require(script.Parent.RestrictionService)
local StatsService = require(script.Parent.StatsService)

local EconomyService = {}

local INFINITE_CASH = math.huge
local infiniteCash = RunService:IsStudio() and Config.Studio.infiniteCash

local store -- PlayerData
local remotes: Folder
local dirty: { [Player]: boolean } = {}
local actionHandlers: { [string]: (Player, any, any) -> () } = {}
local stateExtras: { (Player, any, { [string]: any }) -> () } = {}
local multipliers: { (Player, any) -> number } = {}
local progressListeners: { (Player, string, number) -> () } = {}

-- Permet aux autres services d'ajouter un multiplicateur de gains (ex : familiers)
function EconomyService.registerMultiplier(fn: (Player, any) -> number)
	table.insert(multipliers, fn)
end

-- Permet aux autres services d'ajouter des actions client (ex : "claimGift")
function EconomyService.registerAction(name: string, handler: (Player, any, any) -> ())
	actionHandlers[name] = handler
end

-- Permet aux autres services d'ajouter des infos dans l'état envoyé au client
function EconomyService.registerStateExtra(fn: (Player, any, { [string]: any }) -> ())
	table.insert(stateExtras, fn)
end

-- Événements de jeu (ramassage, achat, œuf…) écoutés par les quêtes
function EconomyService.onProgress(fn: (Player, string, number) -> ())
	table.insert(progressListeners, fn)
end

function EconomyService.progress(player: Player, kind: string, value: number)
	for _, fn in progressListeners do
		fn(player, kind, value)
	end
end

-- Envoie une notification : le client la traduit lui-même dans sa langue (clé + valeurs)
function EconomyService.notify(player: Player, key: string, args: { any }?, kind: string?)
	remotes.Notify:FireClient(player, key, args or {}, kind or "info")
end

function EconomyService.data(player: Player)
	return store and store:get(player)
end

function EconomyService.boostRemaining(data): number
	return math.max(0, (data.boostUntil or 0) - os.time())
end

function EconomyService.multiplier(player: Player): number
	local data = EconomyService.data(player)
	if not data then
		return 1
	end
	local mult = Config.rebirthMultiplier(data.rebirths)
	if PassService.active(player, "DoubleCash") then
		mult *= 2
	end
	if EconomyService.boostRemaining(data) > 0 then
		mult *= Config.Boost.multiplier
	end
	for _, fn in multipliers do
		mult *= fn(player, data)
	end
	return mult
end

local function updateLeaderstats(player: Player, data)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	stats.Cash.Value = Format.number(data.cash)
	stats.Rebirths.Value = data.rebirths
end

function EconomyService.pushState(player: Player)
	-- Mode test : chaque changement passe par ici, on remet donc l'argent au maximum
	local data = infiniteCash and EconomyService.data(player)
	if data then
		data.cash = INFINITE_CASH
	end
	dirty[player] = true
end

local function sendState(player: Player)
	local data = EconomyService.data(player)
	if not data then
		return
	end
	local state = {
		cash = data.cash,
		rebirths = data.rebirths,
		upgrades = data.upgrades,
		boostRemaining = EconomyService.boostRemaining(data),
		multiplier = EconomyService.multiplier(player),
		passiveIncome = Config.refineryIncome(data.upgrades.Refinery) * EconomyService.multiplier(player),
		passes = PassService.all(player),
		passesOff = PassService.off(player),
		randomRestricted = RestrictionService.isRestricted(player),
		plotModel = (PlotService.get(player) or {}).model,
	}
	for _, extra in stateExtras do
		extra(player, data, state)
	end
	updateLeaderstats(player, data)
	remotes.State:FireClient(player, state)
end

-- Ajoute de l'argent (montant de base, les multiplicateurs sont appliqués ici). Renvoie le montant réel.
function EconomyService.earn(player: Player, base: number): number
	local data = EconomyService.data(player)
	if not data then
		return 0
	end
	local amount = math.floor(base * EconomyService.multiplier(player))
	data.cash += amount
	data.totalEarned += amount
	StatsService.income(player, amount, data.cash)
	EconomyService.pushState(player)
	return amount
end

-- Ajoute de l'argent sans multiplicateur (récompenses, achats Robux).
-- kind et sku décrivent l'origine du gain dans les statistiques.
function EconomyService.grant(player: Player, amount: number, kind: string, sku: string?)
	local data = EconomyService.data(player)
	if not data then
		return
	end
	data.cash += math.floor(amount)
	data.totalEarned += math.floor(amount)
	StatsService.source(player, math.floor(amount), data.cash, kind, sku)
	EconomyService.pushState(player)
end

function EconomyService.buyUpgrade(player: Player, key: string, amount: any)
	-- La quantité vient du client : seules les valeurs prévues sont acceptées
	if not table.find(Config.BuyAmounts, amount) then
		return
	end
	local data = EconomyService.data(player)
	local upgrade = Config.Upgrades[key]
	if not data or not upgrade then
		return
	end
	local level = data.upgrades[key] or 0
	if level >= upgrade.max then
		return
	end
	local count, cost = Config.upgradeBulk(key, level, data.cash, amount, data.rebirths)
	if count == 0 or data.cash < cost then
		return
	end
	data.cash -= cost
	data.upgrades[key] = level + count
	EconomyService.progress(player, "upgrade", count)
	StatsService.sink(player, cost, data.cash, "Shop", key)
	local plot = PlotService.get(player)
	if plot then
		PlotService.updateVisuals(plot, data)
	end
	EconomyService.pushState(player)
end

function EconomyService.rebirth(player: Player)
	local data = EconomyService.data(player)
	if not data then
		return
	end
	local cost = Config.rebirthCost(data.rebirths)
	if data.cash < cost then
		return
	end
	local worldBefore = Config.worldIndex(data.rebirths)
	data.rebirths += 1
	local worldAfter = Config.worldIndex(data.rebirths)
	StatsService.sink(player, data.cash, 0, "Gameplay", "Rebirth")
	StatsService.event(player, "Rebirth", data.rebirths, Config.Worlds[worldAfter].key)
	data.cash = 0
	for key in data.upgrades do
		data.upgrades[key] = 0
	end
	local plot = PlotService.get(player)
	if plot then
		PlotService.updateVisuals(plot, data)
		-- Les météores achetés restent, à la valeur d'après le rebirth
		for _, meteor in plot.meteors:GetChildren() do
			if meteor:GetAttribute("Purchased") then
				local rarity = Config.rarity(meteor:GetAttribute("Rarity"))
				meteor:SetAttribute("Value", Config.meteorValue(data.upgrades.MeteorValue) * rarity.multiplier)
			else
				meteor:Destroy()
			end
		end
	end
	remotes.Announce:FireAllClients("msg_rebirth", { player.DisplayName, data.rebirths }, "rebirth")
	if worldAfter ~= worldBefore then
		remotes.WorldUnlocked:FireClient(player, Config.Worlds[worldAfter].key)
	end
	EconomyService.pushState(player)
end

function EconomyService.addBoost(player: Player, seconds: number)
	local data = EconomyService.data(player)
	if not data then
		return
	end
	data.boostUntil = math.max(data.boostUntil or 0, os.time()) + seconds
	EconomyService.pushState(player)
end

function EconomyService.setupPlayer(player: Player, data)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = stats
	stats.Parent = player
	updateLeaderstats(player, data)
	EconomyService.pushState(player)
end

function EconomyService.init(playerData, remoteFolder: Folder)
	store = playerData
	remotes = remoteFolder

	-- Actions envoyées par le client (avec limite anti-spam)
	local lastActions: { [Player]: { number } } = {}
	remotes.Action.OnServerEvent:Connect(function(player, action, arg, amount)
		local now = os.clock()
		local history = lastActions[player] or {}
		lastActions[player] = history
		while history[1] and now - history[1] > 1 do
			table.remove(history, 1)
		end
		if #history >= Config.ActionLimit.maxPerSecond then
			return
		end
		table.insert(history, now)

		if action == "upgrade" and typeof(arg) == "string" then
			EconomyService.buyUpgrade(player, arg, amount)
		elseif action == "rebirth" then
			EconomyService.rebirth(player)
		elseif typeof(action) == "string" and actionHandlers[action] then
			actionHandlers[action](player, arg, amount)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastActions[player] = nil
		dirty[player] = nil
	end)

	PassService.Changed:Connect(function(player)
		EconomyService.pushState(player)
	end)
	RestrictionService.Changed:Connect(function(player)
		EconomyService.pushState(player)
	end)

	-- Revenu passif de la raffinerie, chaque seconde
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local data = EconomyService.data(player)
				if data then
					local income = Config.refineryIncome(data.upgrades.Refinery)
					if income > 0 then
						EconomyService.earn(player, income)
					end
					-- Renvoie aussi l'état quand le boost se termine
					if data.boostUntil > 0 and EconomyService.boostRemaining(data) == 0 then
						data.boostUntil = 0
						EconomyService.pushState(player)
					end
				end
			end
		end
	end)

	-- Envoi groupé de l'état (au plus 5 fois par seconde par joueur)
	task.spawn(function()
		while true do
			task.wait(0.2)
			local toSend = dirty
			dirty = {}
			for player in toSend do
				if player.Parent then
					sendState(player)
				end
			end
		end
	end)
end

return EconomyService
