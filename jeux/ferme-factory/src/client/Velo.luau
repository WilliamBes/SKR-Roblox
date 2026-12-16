-- Le vélo côté écran : le bouton pour monter et descendre, puis, pour chaque joueur à vélo, la pose
-- assise, les jambes qui pédalent et les roues qui tournent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Pilotage = require(script.Parent.Pilotage)
local UI = require(script.Parent.Composants)

local Velo = {}

local rad = math.rad
local WHEEL = 1.15 -- rayon des roues, comme dans server/Modeles/Velo

type Rider = { model: Instance, joints: { [string]: Instance }, spins: { { weld: Weld, rest: CFrame, rate: number } }, distance: number }

-- Les articulations du personnage (Motor6D ou AnimationConstraint selon l'avatar)
function Velo.joints(character: Model): { [string]: Instance }
	local found = {}
	for _, joint in character:GetDescendants() do
		if joint:IsA("Motor6D") or joint:IsA("AnimationConstraint") then
			found[joint.Name] = joint
		end
	end
	return found
end

local function spins(model: Instance): { any }
	local found = {}
	for name, rate in { RoueAvant = 1 / WHEEL, RoueArriere = 1 / WHEEL, Pedalier = Config.Bike.pedal * 2 * math.pi } do
		local group = model:FindFirstChild(name)
		local hub = group and group:FindFirstChild("Moyeu")
		local weld = hub and hub:FindFirstChild("Attache")
		if weld and weld:IsA("Weld") then
			table.insert(found, { weld = weld, rest = weld.C0, rate = rate })
		end
	end
	return found
end

local function pose(rider: Rider)
	local phase = rider.distance * Config.Bike.pedal * 2 * math.pi
	local function set(name: string, x: number, z: number?)
		local joint = rider.joints[name]
		if joint then
			(joint :: any).Transform = CFrame.Angles(rad(x), 0, rad(z or 0))
		end
	end
	set("Root", 0)
	set("Waist", -14)
	set("Neck", 10)
	for _, side in { { "Left", 0, -1 }, { "Right", math.pi, 1 } } do
		local name, offset, sign = side[1] :: string, side[2] :: number, side[3] :: number
		set(name .. "Hip", 62 + 18 * math.sin(phase + offset), sign * 4)
		set(name .. "Knee", -72 - 24 * math.sin(phase + offset + 1.2))
		set(name .. "Ankle", 10)
		set(name .. "Shoulder", 56, sign * 6)
		set(name .. "Elbow", 22)
		set(name .. "Wrist", 0)
	end
end

function Velo.start(ctx: any)
	Pilotage.start(ctx)
	local riding = false
	local function toggle()
		ctx.fenetres.close()
		ctx.send("ride")
	end
	local button = ctx.addButton("Velo", "🚲", "ui_bike", UI.Colors.blue, toggle)
	ctx.onState(function(state)
		if (state.vehicle ~= "") ~= riding then
			riding = state.vehicle ~= ""
			UI.recolor(button, if riding then UI.Colors.orange else UI.Colors.blue)
		end
	end)

	local context = Instance.new("InputContext")
	context.Name = "Velo"
	local action = Instance.new("InputAction")
	action.Name = "monter"
	for _, key in { Enum.KeyCode.B, Enum.KeyCode.DPadUp } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	context.Parent = ReplicatedStorage
	action.Pressed:Connect(toggle)

	-- Le saut fait descendre : Espace, A à la manette ou le bouton de saut du téléphone
	task.spawn(function()
		local jump: Instance? = game:GetService("StarterPlayer")
		for _, name in { "PlayerModule", "InputContexts", "CharacterContext", "JumpAction" } do
			jump = jump and jump:WaitForChild(name, 30) -- les scripts de joueur arrivent parfois tard
		end
		if not jump then
			-- Scripts de joueur sans actions : Espace et A liés ici
			local own = Instance.new("InputAction")
			own.Name = "descendre"
			for _, key in { Enum.KeyCode.Space, Enum.KeyCode.ButtonA } do
				local binding = Instance.new("InputBinding")
				binding.KeyCode = key
				binding.Parent = own
			end
			own.Parent = context
			jump = own
		end
		(jump :: InputAction).Pressed:Connect(function()
			if riding then
				toggle()
			end
		end)
	end)

	local riders: { [Player]: Rider } = {}
	Players.PlayerRemoving:Connect(function(player)
		riders[player] = nil
	end)
	-- Après les animations : la pose à vélo remplace la marche
	RunService.PreSimulation:Connect(function(dt)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local model = character and character:FindFirstChild("Velo")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not character or not model or not root or not root:IsA("BasePart") then
				riders[player] = nil
				continue
			end
			local rider = riders[player]
			if not rider or rider.model ~= model then
				rider = { model = model, joints = Velo.joints(character), spins = spins(model), distance = 0 }
				riders[player] = rider
			end
			-- Pas de bruits de pas à vélo : le son de marche du personnage est coupé tant qu'il roule
			local steps = root:FindFirstChild("Running")
			if steps and steps:IsA("Sound") then
				steps.Volume = 0
				steps.Playing = false
			end
			local velocity = root.AssemblyLinearVelocity
			local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
			local forward = if velocity:Dot(root.CFrame.LookVector) < -0.5 then -1 else 1
			rider.distance += forward * speed * dt
			for _, spin in rider.spins do
				spin.weld.C0 = spin.rest * CFrame.Angles(rider.distance * spin.rate % (2 * math.pi), 0, 0)
			end
			pose(rider)
		end
	end)
end

return Velo
