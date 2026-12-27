-- Cœur du serveur : sauvegardes, envoi de l'état au client et réception de ses demandes.
-- Les autres services s'y branchent (onJoin, onLeave, onAction, onTick, onState) avant Session.start().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Donnees = require(ReplicatedStorage.Shared.Donnees)
local T = require(ReplicatedStorage.Shared.T)
local PlayerData = require(ServerScriptService.Commun.PlayerData)

local STATE_INTERVAL = 0.12 -- l'état part au plus quelques fois par seconde
local PRESENCE_TIMEOUT = 45 -- secondes d'attente d'un joueur qui charge encore
local HIDDEN = { purchases = true, purchaseOrder = true, lastSeen = true } -- champs dont l'écran n'a pas besoin

local Session = {}

local store
local actions: { [string]: (Player, any, ...any) -> () } = {}
local joinHandlers: { (Player, any) -> () } = {}
local leaveHandlers: { (Player, any) -> () } = {}
local tickHandlers: { { every: number, wait: number, fn: (number) -> () } } = {}
local stateHandlers: { (Player, any, any) -> () } = {}
local loaded: { [Player]: any } = {}
local joining: { [Player]: boolean } = {}
local dirty: { [Player]: boolean } = {}
local calls: { [Player]: { second: number, count: number } } = {}

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end
local stateRemote = remote("State")
local eventRemote = remote("Event")
local actionRemote = remote("Action")

-- Sauvegarde d'un joueur prêt à jouer, nil avant la fin de son arrivée
function Session.data(player: Player): any
	return loaded[player]
end

function Session.all(): { [Player]: any }
	return loaded
end

function Session.position(player: Player): Vector3?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Le personnage du joueur est-il à moins de reach studs de ce point ?
function Session.near(player: Player, point: Vector3, reach: number): boolean
	local position = Session.position(player)
	return position ~= nil and (position - point).Magnitude <= reach
end

-- À appeler après toute modification : le client recevra le nouvel état
function Session.changed(player: Player)
	dirty[player] = true
end

function Session.send(player: Player, kind: string, ...: any)
	eventRemote:FireClient(player, kind, ...)
end

function Session.broadcast(kind: string, ...: any)
	eventRemote:FireAllClients(kind, ...)
end

-- Message court à l'écran du joueur. key vient de Lang, tone : "good", "bad" ou nil.
function Session.notify(player: Player, key: string, args: { any }?, tone: string?)
	Session.send(player, "notify", key, args, tone)
end

function Session.onAction(name: string, handler: (Player, any, ...any) -> ())
	assert(not actions[name], "action déjà prise : " .. name)
	actions[name] = handler
end

function Session.onJoin(handler: (Player, any) -> ())
	table.insert(joinHandlers, handler)
end

function Session.onLeave(handler: (Player, any) -> ())
	table.insert(leaveHandlers, handler)
end

-- fn(dt) toutes les `every` secondes
function Session.onTick(every: number, fn: (number) -> ())
	table.insert(tickHandlers, { every = every, wait = 0, fn = fn })
end

-- fn(player, data, state) complète l'état envoyé au client avec des valeurs calculées
function Session.onState(fn: (Player, any, any) -> ())
	table.insert(stateHandlers, fn)
end

local function allowed(player: Player): boolean
	local second = math.floor(os.clock())
	local entry = calls[player]
	if not entry or entry.second ~= second then
		entry = { second = second, count = 0 }
		calls[player] = entry
	end
	entry.count += 1
	return entry.count <= Config.ActionLimit
end

local function sendState(player: Player, data: any)
	local state = {}
	for key, value in data do
		if not HIDDEN[key] then
			state[key] = value
		end
	end
	for _, fn in stateHandlers do
		fn(player, data, state)
	end
	stateRemote:FireClient(player, state)
end

local function testMode(): boolean
	local test = Config.Studio
	return RunService:IsStudio() and (test.noSave or test.money > 0 or test.rebirths > 0 or #test.passes > 0 or test.skipTutorial)
end

-- Attend la fin du chargement de l'appareil (une publicité peut passer avant le jeu)
local function waitPresence(player: Player)
	local deadline = os.clock() + PRESENCE_TIMEOUT
	while player.Parent and (player :: any).Presence ~= (Enum :: any).PlayerPresence.Connected and os.clock() < deadline do
		task.wait(0.2)
	end
end

local function join(player: Player, data: any)
	if loaded[player] or joining[player] or player.Parent == nil then
		return
	end
	joining[player] = true
	waitPresence(player)
	joining[player] = nil
	if player.Parent == nil then
		return
	end
	if testMode() then
		data.money = math.max(data.money, Config.Studio.money)
		data.rebirths = math.max(data.rebirths, Config.Studio.rebirths)
		if Config.Studio.skipTutorial then
			data.tutorial = 0
		end
	end
	Donnees.upgrade(data)
	loaded[player] = data
	for _, handler in joinHandlers do
		local ok, err = pcall(handler, player, data)
		if not ok then
			warn("[Session] arrivée de " .. player.Name .. " : " .. tostring(err))
		end
	end
	data.lastSeen = os.time()
	Session.changed(player)
	if not player.Character then
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
end

function Session.start()
	remotes.Parent = ReplicatedStorage
	actionRemote.OnServerEvent:Connect(function(player: Player, name: unknown, ...: any)
		if type(name) ~= "string" or not allowed(player) then
			return
		end
		local data = loaded[player]
		if not data then
			return
		end
		if name == "ready" then
			Session.changed(player)
			return
		end
		local handler = actions[name]
		if handler then
			handler(player, data, ...)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		local data = loaded[player]
		if data then
			data.lastSeen = os.time()
			for _, handler in leaveHandlers do
				local ok, err = pcall(handler, player, data)
				if not ok then
					warn("[Session] départ de " .. player.Name .. " : " .. tostring(err))
				end
			end
		end
		loaded[player] = nil
		dirty[player] = nil
		calls[player] = nil
	end)

	store = PlayerData.new(Config.DataStoreName, Donnees.new(Config), {
		noSave = testMode(),
		kickMessage = function(player: Player)
			return T:get(player.LocaleId, "kick_data")
		end,
	})
	store.Loaded:Connect(join)
	for _, player in Players:GetPlayers() do
		local data = store:get(player)
		if data then
			task.spawn(join, player, data)
		end
	end

	local sinceState = 0
	RunService.Heartbeat:Connect(function(dt)
		for _, tick in tickHandlers do
			tick.wait += dt
			if tick.wait >= tick.every then
				local elapsed = tick.wait
				tick.wait = 0
				task.spawn(tick.fn, elapsed)
			end
		end
		sinceState += dt
		if sinceState >= STATE_INTERVAL then
			sinceState = 0
			for player in dirty do
				dirty[player] = nil
				local data = loaded[player]
				if data then
					sendState(player, data)
				end
			end
		end
	end)
	-- La date de dernière visite sert aux gains hors ligne
	Session.onTick(15, function()
		for _, data in loaded do
			data.lastSeen = os.time()
		end
	end)
end

-- Sauvegarde immédiate (après un achat Robux ou un échange). Renvoie false si elle a échoué.
function Session.saveNow(player: Player): boolean
	return store:saveNow(player)
end

return Session
