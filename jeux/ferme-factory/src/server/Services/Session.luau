-- Cœur du serveur : sauvegardes, envoi de l'état au client et réception de ses demandes.
-- Les autres services s'y branchent (onJoin, onLeave, onAction, onTick) avant Session.start().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Donnees = require(ReplicatedStorage.Shared.Donnees)
local Garage = require(ReplicatedStorage.Shared.Garage)
local T = require(ReplicatedStorage.Shared.T)
local PlayerData = require(ServerScriptService.Commun.PlayerData)

local STATE_INTERVAL = 0.15 -- l'état part au plus quelques fois par seconde
local HIDDEN = { plots = true, codes = true, purchases = true } -- champs dont l'écran n'a pas besoin

local Session = {}

local store
local remotes: Folder
local actions: { [string]: (Player, any, ...any) -> () } = {}
local prepareHandlers: { (Player, any) -> () } = {}
local joinHandlers: { (Player, any) -> () } = {}
local leaveHandlers: { (Player, any) -> () } = {}
local resetHandlers: { (Player, any) -> () } = {}
local tickHandlers: { { every: number, wait: number, fn: (number) -> () } } = {}
local stateHandlers: { (Player, any, any) -> () } = {}
local preparing: { [Player]: boolean } = {} -- sauvegarde lue, sa ferme se prépare
local loaded: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {}
local calls: { [Player]: { second: number, count: number } } = {}
local hints: { [Player]: { [string]: number } } = {}
local admins: { [Player]: number } = {} -- mode admin allumé : argent d'avant, rendu à l'extinction
local cheated: { [Player]: boolean } = {} -- a utilisé l'argent illimité depuis son arrivée
local resetAsked: { [Player]: number } = {} -- heure de la première demande de remise à zéro (voir resetProgress)

local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end

remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local stateRemote = remote("State")
local eventRemote = remote("Event")
local actionRemote = remote("Action")

-- Sauvegarde d'un joueur prêt à jouer, nil avant la fin de son arrivée
function Session.data(player: Player): any
	return loaded[player]
end

-- Joueurs prêts, avec leur sauvegarde
function Session.all(): { [Player]: any }
	return loaded
end

-- Le personnage du joueur est-il à moins de reach studs de ce point ?
function Session.near(player: Player, position: Vector3, reach: number): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	-- Au volant d'un grand véhicule, on agit d'un peu plus loin
	local data = loaded[player]
	local car = data and Config.Vehicles[data.vehicle]
	return (root.Position - position).Magnitude <= reach + (if car then car.reach or 0 else 0)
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

-- Conseil quand une demande est refusée. Le même n'est pas répété à chaque geste.
function Session.hint(player: Player, key: string, args: { any }?)
	local seen = hints[player]
	if not seen then
		seen = {}
		hints[player] = seen
	end
	local now = os.clock()
	if now - (seen[key] or -math.huge) < Config.HintDelay then
		return
	end
	seen[key] = now
	Session.notify(player, key, args, "bad")
end

function Session.onAction(name: string, handler: (Player, any, ...any) -> ())
	assert(not actions[name], "action déjà prise : " .. name)
	actions[name] = handler
end

-- fn(joueur, sauvegarde) avant l'arrivée d'un joueur, et peut faire attendre : sa ferme se construit derrière son écran de
-- chargement. Session.data ne rend sa sauvegarde qu'après
function Session.onPrepare(handler: (Player, any) -> ())
	table.insert(prepareHandlers, handler)
end

function Session.onJoin(handler: (Player, any) -> ())
	table.insert(joinHandlers, handler)
end

function Session.onLeave(handler: (Player, any) -> ())
	table.insert(leaveHandlers, handler)
end

-- fn(joueur, sauvegarde) quand sa progression est remise à zéro : à appeler pour oublier ce que le service gardait
-- de lui (la sauvegarde est déjà neuve ; un service qui construit des choses pour le joueur les refait ici)
function Session.onReset(handler: (Player, any) -> ())
	table.insert(resetHandlers, handler)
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
	if admins[player] then
		data.money = Config.AdminMoney -- remis au maximum après chaque dépense
	end
	local state = {}
	state.admin = admins[player] ~= nil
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
	return RunService:IsStudio()
		and (test.full or test.money > 0 or test.sales > 0 or test.xp > 0 or test.friends > 0 or test.away > 0 or #test.owned > 0 or #test.vehicles > 0 or #test.passes > 0 or next(test.upgrades) ~= nil)
end

-- Allume ou éteint l'argent illimité et la levée des niveaux d'XP. Dès le premier allumage, plus rien n'est sauvegardé pour ce
-- joueur : ce qu'il achète avec cet argent ne doit pas finir dans sa vraie sauvegarde.
local function toggleAdmin(player: Player, data: any)
	store:skipSave(player)
	cheated[player] = true
	if admins[player] then
		data.money = admins[player]
		admins[player] = nil
		data.admin = nil
	else
		admins[player] = data.money
		data.admin = true -- lu par Progression ; jamais sauvegardé (skipSave ci-dessus)
	end
	Session.changed(player)
end

-- La partie de ce joueur est-elle vraie, et sauvegardée ? Faux en mode test, ou dès que l'argent illimité a servi :
-- ni badge ni classement pour elle.
function Session.saved(player: Player): boolean
	return loaded[player] ~= nil and not cheated[player] and not testMode()
end

-- Donne au joueur ce que le mode test prévoit
local function applyTest(data: any)
	local test = Config.Studio
	if test.full then
		Donnees.complete(Config, data)
	end
	data.money = math.max(data.money, test.money)
	data.sales = math.max(data.sales, test.sales)
	for building, xp in data.xp do
		data.xp[building] = math.max(xp, test.xp)
	end
	for _, key in test.owned do
		data.owned[key] = true
	end
	for building, ranks in test.upgrades :: { [string]: { [string]: number } } do
		data.upgrades[building] = data.upgrades[building] or {}
		for key, rank in ranks do
			data.upgrades[building][key] = rank
		end
	end
	for _, kind in test.vehicles :: { string } do
		data.vehicles[kind] = true
		Garage.assign(Config, data, "player", kind)
	end
	if test.away > 0 then
		data.lastSeen = os.time() - test.away
	end
end

local function join(player: Player, data: any)
	if loaded[player] or preparing[player] or player.Parent == nil then
		return
	end
	preparing[player] = true
	Donnees.migrate(Config, data)
	if testMode() then
		applyTest(data)
	end
	for _, handler in prepareHandlers do
		local ok, err = pcall(handler, player, data)
		if not ok then
			warn("[Session] préparation de " .. player.Name .. " : " .. tostring(err))
		end
	end
	preparing[player] = nil
	if player.Parent == nil then
		return -- reparti entre-temps
	end
	loaded[player] = data
	for _, handler in joinHandlers do
		local ok, err = pcall(handler, player, data)
		if not ok then
			warn("[Session] arrivée de " .. player.Name .. " : " .. tostring(err))
		end
	end
	data.lastSeen = os.time()
	Session.changed(player)
	-- Tout ce qui l'entoure est là : son écran de chargement peut se lever (voir ReplicatedFirst)
	player:SetAttribute("Pret", true)
end

-- Remet la progression du joueur à zéro, sur place : sa table de sauvegarde reste la même (c'est celle qui sera
-- écrite), seuls ses réglages (son, langue, conduite) sont gardés.
local function resetProgress(player: Player, data: any)
	resetAsked[player] = nil
	local fresh = Donnees.restart(Config, data)
	for key in data do
		data[key] = nil
	end
	for key, value in fresh do
		data[key] = value
	end
	data.lastSeen = os.time()
	Donnees.migrate(Config, data)
	if testMode() then
		applyTest(data)
	end
	admins[player] = nil
	for _, handler in resetHandlers do
		local ok, err = pcall(handler, player, data)
		if not ok then
			warn("[Session] remise à zéro de " .. player.Name .. " : " .. tostring(err))
		end
	end
	Session.changed(player)
	Session.notify(player, "msg_reset", nil, "good")
	-- Un personnage neuf : sans véhicule, sans caisses, de retour sur la ferme
	task.spawn(player.LoadCharacter, player)
	-- Écrit tout de suite : un départ juste après ne doit pas rendre l'ancienne progression
	task.spawn(function()
		store:saveNow(player)
	end)
end

function Session.start()
	remotes.Parent = ReplicatedStorage
	-- Deux demandes de suite, la seconde dans le délai : la remise à zéro ne part jamais d'un seul message
	Session.onAction("resetAsk", function(player)
		resetAsked[player] = os.clock()
	end)
	Session.onAction("resetConfirm", function(player, data)
		local asked = resetAsked[player]
		resetAsked[player] = nil
		if asked and os.clock() - asked <= Config.Reset.window then
			resetProgress(player, data)
		end
	end)
	-- Hors de Studio, la demande « admin » n'existe pas : un joueur ne peut pas l'obtenir
	if RunService:IsStudio() then
		Session.onAction("admin", toggleAdmin)
	end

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
			for _, handler in leaveHandlers do
				pcall(handler, player, data)
			end
		end
		loaded[player] = nil
		dirty[player] = nil
		calls[player] = nil
		hints[player] = nil
		admins[player] = nil
		cheated[player] = nil
		resetAsked[player] = nil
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

	-- La date de dernière visite sert à la production hors ligne
	Session.onTick(15, function()
		for _, data in loaded do
			data.lastSeen = os.time()
		end
	end)
end

-- Sauvegarde immédiate (après un achat Robux). Renvoie false si elle a échoué.
function Session.saveNow(player: Player): boolean
	return store:saveNow(player)
end

return Session
