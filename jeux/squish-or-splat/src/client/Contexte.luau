-- Ce que tous les modules d'interface partagent : l'écran, les textes, l'état reçu du serveur
-- et l'envoi des demandes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local T = require(ReplicatedStorage.Shared.T)

local Contexte = {}

local SMALL = 1000 -- largeur d'écran sous laquelle la liste des joueurs de Roblox est cachée

function Contexte.new()
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Interface"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- Au-dessus des commandes tactiles : une fenêtre ouverte couvre le bouton de saut
	gui.DisplayOrder = 10
	gui.Parent = player:WaitForChild("PlayerGui")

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
	}

	function ctx.smallScreen(): boolean
		return camera.ViewportSize.X < SMALL
	end

	-- Réglages du joueur : ceux de sa sauvegarde à l'arrivée, puis il les change lui-même
	local settings = table.clone(Config.Settings)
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
			settings[key] = value
		end
		if T:resolve(ctx.locale()) ~= before then
			relabel()
		end
		for _, fn in settingsListeners do
			task.spawn(fn, settings)
		end
	end

	-- draft : pas encore choisi (curseur qu'on fait glisser), le serveur n'a pas à le savoir
	function ctx.setSetting(key: string, value: any, draft: boolean?)
		apply({ [key] = value })
		if not draft then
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

	-- À appeler une fois tous les modules branchés
	function ctx.listen()
		local stateRemote = remotes:WaitForChild("State") :: RemoteEvent
		local eventRemote = remotes:WaitForChild("Event") :: RemoteEvent
		stateRemote.OnClientEvent:Connect(function(state)
			ctx.state = state
			if not settingsLoaded and state.settings then
				settingsLoaded = true
				ctx.settingsReady = true
				apply(state.settings)
			end
			for _, fn in stateListeners do
				task.spawn(fn, state)
			end
		end)
		eventRemote.OnClientEvent:Connect(function(kind: string, ...: any)
			local listeners = eventListeners[kind]
			if listeners then
				for _, fn in listeners do
					task.spawn(fn, ...)
				end
			end
		end)
		ctx.send("ready")
	end

	return ctx
end

return Contexte
