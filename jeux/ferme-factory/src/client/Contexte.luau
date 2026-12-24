-- Ce que tous les modules d'interface partagent : l'écran, les textes, l'état reçu du serveur
-- et l'envoi des demandes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Reglages = require(ReplicatedStorage.Shared.Reglages)
local T = require(ReplicatedStorage.Shared.T)

local Contexte = {}

function Contexte.new()
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	-- Le serveur prépare d'abord ses services : un long délai évite un avertissement inutile
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 600)

	local gui = Instance.new("ScreenGui")
	gui.Name = "Interface"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- Au-dessus des commandes tactiles : une fenêtre ouverte couvre le bouton de saut
	gui.DisplayOrder = 10
	local screens = player:WaitForChild("PlayerGui")
	gui.Enabled = screens:FindFirstChild("Chargement") == nil -- l'écran de chargement la montrera en se levant
	gui.Parent = screens

	-- Agrandit ou réduit tout selon la taille de l'écran (téléphone, tablette, ordinateur)
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function rescale()
		local size = camera.ViewportSize
		scale.Scale = math.clamp(math.min(size.X / 1100, size.Y / 650), 0.55, 1.2)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	local stateListeners: { (any) -> () } = {}
	local eventListeners: { [string]: { (...any) -> () } } = {}

	local ctx = {
		player = player,
		gui = gui,
		scale = scale,
		state = nil :: any,
		stateAt = 0, -- quand il est arrivé (os.clock) : les durées diminuent entre deux
	}

	-- Réglages du joueur : ceux de sa sauvegarde à l'arrivée, puis il les change lui-même
	local settings = Reglages.new(Config)
	local settingsLoaded = false
	local settingsListeners: { (any) -> () } = {}
	local languageListeners: { [() -> ()]: boolean } = {}
	local written: { [string]: string } = {} -- texte affiché → sa clé, pour le réécrire dans une autre langue
	ctx.settings = settings
	ctx.settingsReady = false

	-- La langue du jeu : celle choisie par le joueur, sinon celle de son compte
	function ctx.locale(): string
		return if settings.language ~= "" then settings.language else player.LocaleId
	end

	function ctx.tr(key: string, args: { any }?): string
		local text = T:get(ctx.locale(), key, args)
		if not args then
			written[text] = key
		end
		return text
	end

	-- fn() quand la langue change, pour un texte écrit hors de l'écran ou composé. Renvoie de quoi l'oublier.
	function ctx.onLanguage(fn: () -> ()): () -> ()
		languageListeners[fn] = true
		return function()
			languageListeners[fn] = nil
		end
	end

	local function relabel()
		local keys = table.clone(written)
		for _, label in gui:GetDescendants() do
			if label:IsA("TextLabel") and keys[label.Text] then
				label.Text = ctx.tr(keys[label.Text])
			end
		end
		for fn in languageListeners do
			task.spawn(fn)
		end
		if ctx.state then
			for _, fn in stateListeners do
				task.spawn(fn, ctx.state)
			end
		end
	end

	-- fn(réglages) tout de suite, puis à chaque changement
	function ctx.onSettings(fn: (any) -> ())
		table.insert(settingsListeners, fn)
		fn(settings)
	end

	local function apply(changes: any)
		local before = T:resolve(ctx.locale())
		for key, value in changes do
			Reglages.set(Config, settings, key, value)
		end
		if T:resolve(ctx.locale()) ~= before then
			relabel()
		end
		for _, fn in settingsListeners do
			task.spawn(fn, settings)
		end
	end

	-- La nuit, de 0, en plein jour, à 1 : la part des lampes allumées (voir client/Ciel). fn(nuit) tout de suite, puis à chaque
	-- changement
	local nightListeners: { (number) -> () } = {}
	ctx.night = 0
	function ctx.onNight(fn: (number) -> ())
		table.insert(nightListeners, fn)
		fn(ctx.night)
	end
	function ctx.setNight(level: number)
		ctx.night = level
		for _, fn in nightListeners do
			task.spawn(fn, level)
		end
	end

	-- live : pendant un glissement, appliqué ici sans prévenir le serveur
	function ctx.setSetting(key: string, value: any, live: boolean?)
		apply({ [key] = value })
		if not live then
			ctx.send("setting", key, value)
		end
	end

	-- Demande au serveur, qui vérifie tout avant d'agir
	function ctx.send(action: string, ...: any)
		local actionRemote = remotes:WaitForChild("Action") :: RemoteEvent
		actionRemote:FireServer(action, ...)
	end

	-- fn(état) à chaque nouvel état, et tout de suite s'il est déjà là
	function ctx.onState(fn: (any) -> ())
		table.insert(stateListeners, fn)
		if ctx.state then
			fn(ctx.state)
		end
	end

	function ctx.onEvent(kind: string, fn: (...any) -> ())
		eventListeners[kind] = eventListeners[kind] or {}
		table.insert(eventListeners[kind], fn)
	end

	-- Rien ne s'annonce derrière l'écran de chargement : ce que le serveur envoie avant attend qu'il se lève
	local held: { any } = {}
	local function announce(kind: string, ...: any)
		local listeners = eventListeners[kind]
		if listeners then
			for _, fn in listeners do
				task.spawn(fn, ...)
			end
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		while gui.Enabled and #held > 0 do
			local event = table.remove(held, 1)
			announce(table.unpack(event, 1, event.n))
		end
	end)

	-- À appeler une fois l'interface construite
	function ctx.listen()
		local stateRemote = remotes:WaitForChild("State") :: RemoteEvent
		local eventRemote = remotes:WaitForChild("Event") :: RemoteEvent
		stateRemote.OnClientEvent:Connect(function(state)
			ctx.state, ctx.stateAt = state, os.clock()
			if not settingsLoaded and state.settings then
				settingsLoaded = true
				ctx.settingsReady = true
				apply(state.settings)
			end
			for _, fn in stateListeners do
				task.spawn(fn, state)
			end
			gui:SetAttribute("Prete", true)
		end)
		eventRemote.OnClientEvent:Connect(function(kind: string, ...: any)
			if gui.Enabled then
				announce(kind, ...)
			else
				table.insert(held, table.pack(kind, ...))
			end
		end)
		ctx.send("ready")
	end

	return ctx
end

return Contexte
