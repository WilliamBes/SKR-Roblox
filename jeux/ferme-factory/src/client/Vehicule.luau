-- Le véhicule côté écran : le bouton pour monter et descendre, puis, pour chaque joueur qui conduit, sa pose
-- (debout sur le gyropode, assis sur le vélo en pédalant), les roues qui tournent et la remorque qui suit.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Conduite = require(ReplicatedStorage.Shared.Conduite)
local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Pilotage = require(script.Parent.Pilotage)
local UI = require(script.Parent.Composants)

local Vehicule = {}

local rad = math.rad

type Trailer = { weld: Weld, rest: CFrame, length: number, angle: number }
type Rider = {
	model: Instance,
	kind: string,
	joints: { [string]: Instance },
	spins: { { weld: Weld, rest: CFrame, rate: number, angle: number } },
	stale: boolean, -- des pièces sont arrivées depuis qu'on a cherché les roues
	distance: number,
	trailer: Trailer?,
	yaw: number,
}

-- Les articulations du personnage (Motor6D ou AnimationConstraint selon l'avatar)
function Vehicule.joints(character: Model): { [string]: Instance }
	local found = {}
	for _, joint in character:GetDescendants() do
		if joint:IsA("Motor6D") or joint:IsA("AnimationConstraint") then
			found[joint.Name] = joint
		end
	end
	return found
end

-- Le joueur porte-t-il une caisse dans les bras ? Sur un véhicule à porte-caisses, elle est dessus
function Vehicule.armsFull(character: Model): boolean
	local crates = character:FindFirstChild("Caisses")
	return crates ~= nil and crates:GetAttribute("Arms") == true
end

-- Ce qui tourne en roulant (voir server/Modeles/Roues)
function Vehicule.spins(model: Instance): { any }
	local found = {}
	for _, group in model:GetDescendants() do
		local rate = group:GetAttribute("Tour")
		local hub = rate and group:FindFirstChild("Moyeu")
		local weld = hub and hub:FindFirstChild("Attache")
		if weld and weld:IsA("Weld") then
			table.insert(found, { weld = weld, rest = weld:GetAttribute("Repos") or weld.C0, rate = rate, angle = 0 })
		end
	end
	return found
end

-- La remorque, et la longueur de l'attelage à son essieu
local function trailerOf(model: Instance): Trailer?
	local group = model:FindFirstChild("Remorque")
	local hub = group and group:IsA("Model") and group.PrimaryPart
	local weld = hub and hub:FindFirstChild("Attache")
	if not group or not weld or not weld:IsA("Weld") then
		return nil
	end
	return { weld = weld, rest = weld:GetAttribute("Repos") or weld.C0, length = group:GetAttribute("Longueur") :: number, angle = 0 }
end

-- Au volant d'un grand véhicule, les invites répondent d'un peu plus loin (le serveur l'accepte aussi)
local function reachOut(extra: number)
	for _, prompt in workspace:GetDescendants() do
		if prompt:IsA("ProximityPrompt") then
			local base = prompt:GetAttribute("Portee") or prompt.MaxActivationDistance
			prompt:SetAttribute("Portee", base)
			prompt.MaxActivationDistance = base + extra
		end
	end
end

-- Pose de chaque véhicule. set(articulation, avant-arrière, côté), en degrés ; arms : les mains sont libres
local POSES: { [string]: (Rider, (string, number, number?) -> (), boolean) -> () } = {}

function POSES.gyro(_rider, set, arms)
	set("Root", 0)
	set("Waist", -4)
	set("Neck", 4)
	for _, side in { { "Left", -1 }, { "Right", 1 } } do
		local name, sign = side[1] :: string, side[2] :: number
		set(name .. "Hip", 7, sign * 3)
		set(name .. "Knee", -14)
		set(name .. "Ankle", 7)
		if arms then
			set(name .. "Shoulder", 30, sign * 5)
			set(name .. "Elbow", 38)
			set(name .. "Wrist", -8)
		end
	end
end

function POSES.bike(rider, set)
	local phase = rider.distance * Config.Bike.pedal * 2 * math.pi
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

POSES.trike = POSES.bike
POSES.airship = POSES.gyro

-- À califourchon, les mains au guidon
function POSES.quad(_rider, set)
	set("Root", 0)
	set("Waist", -10)
	set("Neck", 8)
	for _, side in { { "Left", -1 }, { "Right", 1 } } do
		local name, sign = side[1] :: string, side[2] :: number
		set(name .. "Hip", 64, sign * 16)
		set(name .. "Knee", -78)
		set(name .. "Ankle", 12)
		set(name .. "Shoulder", 54, sign * 6)
		set(name .. "Elbow", 24)
		set(name .. "Wrist", 0)
	end
end

-- Assis au volant
function POSES.tractor(_rider, set)
	set("Root", 0)
	set("Waist", -3)
	set("Neck", 3)
	for _, side in { { "Left", -1 }, { "Right", 1 } } do
		local name, sign = side[1] :: string, side[2] :: number
		set(name .. "Hip", 80, sign * 5)
		set(name .. "Knee", -66)
		set(name .. "Ankle", 4)
		set(name .. "Shoulder", 50, sign * -4)
		set(name .. "Elbow", 34)
		set(name .. "Wrist", 0)
	end
end
POSES.pickup = POSES.tractor
POSES.truck = POSES.tractor

function Vehicule.start(ctx: any)
	Pilotage.start(ctx)
	local extra = 0
	workspace.DescendantAdded:Connect(function(prompt)
		if extra > 0 and prompt:IsA("ProximityPrompt") then
			task.defer(reachOut, extra)
		end
	end)
	local riding = false
	local function toggle()
		ctx.fenetres.close()
		ctx.send("ride")
	end
	local button, rename = ctx.addMain("Vehicule", "gyropode", "name_gyro", "info", toggle)
	local function write()
		if ctx.state then
			local kind = Progression.bestVehicle(Config, ctx.state)
			rename(Config.Vehicles[kind].icon, "name_" .. kind)
		end
	end
	ctx.onLanguage(write)
	ctx.onState(function(state)
		write()
		if (state.vehicle ~= "") ~= riding then
			riding = state.vehicle ~= ""
			UI.recolor(button, if riding then "orange" else "info")
		end
		local car = Config.Vehicles[state.vehicle]
		local reach = if car then car.reach or 0 else 0
		if reach ~= extra then
			extra = reach
			reachOut(reach)
		end
	end)

	local context = Instance.new("InputContext")
	context.Name = "Vehicule"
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
	-- Après les animations : la pose du conducteur remplace la marche
	RunService.PreSimulation:Connect(function(dt)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local model = character and character:FindFirstChild("Vehicule")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not character or not model or not root or not root:IsA("BasePart") then
				riders[player] = nil
				continue
			end
			local rider = riders[player]
			if not rider or rider.model ~= model then
				rider = {
					model = model,
					kind = model:GetAttribute("Kind") :: string,
					joints = Vehicule.joints(character),
					spins = {},
					stale = true,
					distance = 0,
					trailer = nil,
					yaw = select(2, root.CFrame:ToEulerAnglesYXZ()),
				}
				riders[player] = rider
				local new = rider
				model.DescendantAdded:Connect(function()
					new.stale = true
				end)
			end
			-- Le véhicule arrive du serveur en plusieurs morceaux : on cherche ses roues à chaque arrivée
			if rider.stale then
				rider.stale = false
				rider.spins = Vehicule.spins(model)
			end
			if not rider.trailer and model:FindFirstChild("Remorque") then
				rider.trailer = trailerOf(model)
			end
			-- Pas de bruits de pas en roulant : le son de marche du personnage est coupé tant qu'il roule
			local steps = root:FindFirstChild("Running")
			if steps and steps:IsA("Sound") then
				steps.Volume = 0
				steps.Playing = false
			end
			-- Vitesse vers l'avant, négative en reculant
			local speed = root.AssemblyLinearVelocity:Dot(root.CFrame.LookVector)
			rider.distance += speed * dt
			local yaw = select(2, root.CFrame:ToEulerAnglesYXZ())
			local turned = Conduite.angle(yaw - rider.yaw)
			-- La remorque garde son cap quand le tracteur tourne, puis s'aligne en roulant
			local trailer = rider.trailer
			if trailer then
				local pull = speed / trailer.length * math.sin(trailer.angle) * dt
				trailer.angle = math.clamp(trailer.angle - turned - pull, -1, 1)
				trailer.weld.C0 = trailer.rest * CFrame.Angles(0, trailer.angle, 0)
			end
			rider.yaw = yaw
			-- Chaque roue fait juste le chemin de son côté : en virage, celle du dehors tourne plus vite, et sur
			-- place les deux vont en sens inverse
			for _, spin in rider.spins do
				local path = speed * dt + turned * spin.rest.X
				spin.angle = (spin.angle + path * spin.rate) % (2 * math.pi)
				spin.weld.C0 = spin.rest * CFrame.Angles(spin.angle, 0, 0)
			end
			local joints = rider.joints
			POSES[rider.kind](rider, function(name: string, x: number, z: number?)
				local joint = joints[name]
				if joint then
					(joint :: any).Transform = CFrame.Angles(rad(x), 0, rad(z or 0))
				end
			end, not Vehicule.armsFull(character))
		end
	end)
end

return Vehicule
