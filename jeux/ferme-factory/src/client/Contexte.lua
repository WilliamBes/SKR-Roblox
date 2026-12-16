-- Ce que tous les modules d'interface partagent : l'écran, les textes, l'état reçu du serveur
-- et l'envoi des demandes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local T = require(ReplicatedStorage.Shared.T)

local Contexte = {}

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

	function ctx.tr(key: string, args: { any }?): string
		return T:get(player.LocaleId, key, args)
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
