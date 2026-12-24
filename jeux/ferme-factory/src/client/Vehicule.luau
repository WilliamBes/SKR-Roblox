-- Le véhicule côté écran : le bouton pour monter et descendre, puis, pour chaque joueur qui conduit, sa position de conduite
-- (voir Conducteur), les roues qui tournent et braquent, la remorque qui suit, le phare et le bruit du moteur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Conduite = require(ReplicatedStorage.Shared.Conduite)
local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Conducteur = require(script.Parent.Conducteur)
local Lumieres = require(script.Parent.Lumieres)
local Moteurs = require(script.Parent.Moteurs)
local Pilotage = require(script.Parent.Pilotage)
local UI = require(script.Parent.Composants)

local Vehicule = {}

local STEERING = 9 -- vivacité du guidon et des roues qui braquent
local SLOW = 1.5 -- studs/s : plus lent, on ne devine plus le braquage d'un autre joueur
local STILL = 1e-4 -- studs ou radians par image : à l'arrêt, la physique tremble d'un rien
local FOLD = 0.52 -- radians : plus pliée, la remorque toucherait les roues du tracteur

-- Une pièce qui bouge en roulant (voir server/Modeles/Roues) : roll, radians par stud parcouru ; steer, part du braquage
type Mobile = { weld: Weld, rest: CFrame, roll: number, steer: number, angle: number }
type Trailer = { weld: Weld, rest: CFrame, length: number, angle: number }
export type Train = { mobiles: { Mobile }, pedals: Mobile?, trailer: Trailer?, steer: number, shown: number }
type Rider = {
	model: Model,
	kind: string,
	rig: any, -- le personnage mesuré (voir Conducteur)
	train: Train,
	stale: boolean, -- des pièces sont arrivées depuis qu'on a cherché les roues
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

-- Ce qui bouge sur un véhicule en roulant : roues, pédalier, hélice, guidon ou volant, et remorque
function Vehicule.train(model: Instance): Train
	local train: Train = { mobiles = {}, pedals = nil, trailer = nil, steer = 0, shown = 0 }
	for _, group in model:GetDescendants() do
		local hub = if group:IsA("Model") then group.PrimaryPart else nil
		local weld = hub and hub:FindFirstChild("Attache")
		if not weld or not weld:IsA("Weld") then
			continue
		end
		local rest = weld:GetAttribute("Repos") or weld.C0
		local length = group:GetAttribute("Longueur")
		if length then
			train.trailer = { weld = weld, rest = rest, length = length, angle = 0 }
		end
		local roll, steer = group:GetAttribute("Tour") or 0, group:GetAttribute("Direction") or 0
		if roll ~= 0 or steer ~= 0 then
			local mobile = { weld = weld, rest = rest, roll = roll, steer = steer, angle = 0 }
			table.insert(train.mobiles, mobile)
			if group.Name == "Pedalier" then
				train.pedals = mobile
			end
		end
	end
	return train
end

-- Fait rouler un véhicule. step : studs parcourus, négatif en reculant ; turned : radians tournés, positif à gauche ; steer :
-- angle voulu des roues avant
function Vehicule.roll(train: Train, step: number, turned: number, steer: number, dt: number)
	-- La remorque garde son cap quand le tracteur tourne, puis s'aligne en roulant
	local trailer = train.trailer
	if trailer and (step ~= 0 or turned ~= 0) then
		-- En marche arrière aussi : on la suppose bien guidée, plutôt que pliée contre le tracteur
		local pull = math.abs(step) / trailer.length * math.sin(trailer.angle)
		trailer.angle = math.clamp(trailer.angle - turned - pull, -FOLD, FOLD)
		trailer.weld.C0 = trailer.rest * CFrame.Angles(0, trailer.angle, 0)
	end
	train.steer += (steer - train.steer) * math.min(1, dt * STEERING)
	if math.abs(step) < STILL and math.abs(turned) < STILL and math.abs(train.steer - train.shown) < 1e-3 then
		return
	end
	train.shown = train.steer
	-- Chaque roue fait juste le chemin de son côté : en virage, celle du dehors tourne plus vite, et sur place les deux vont
	-- en sens inverse
	for _, mobile in train.mobiles do
		local path = step + turned * mobile.rest.X
		mobile.angle = (mobile.angle + path * mobile.roll) % (2 * math.pi)
		-- Le haut d'une roue qui avance va vers l'avant
		mobile.weld.C0 = mobile.rest * CFrame.Angles(0, train.steer * mobile.steer, 0) * CFrame.Angles(-mobile.angle, 0, 0)
	end
end

-- Le sol sous le conducteur, vu de la pièce qui porte le véhicule
function Vehicule.ground(model: Model): CFrame?
	local seat = model.PrimaryPart
	local weld = seat and seat:FindFirstChild("Attache")
	return if seat and weld and weld:IsA("Weld") then weld.C0 * seat.PivotOffset else nil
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
			local kind = Garage.driven(Config, ctx.state, "player")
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
			if not character or not model or not model:IsA("Model") or not root or not root:IsA("BasePart") then
				riders[player] = nil
				continue
			end
			local rider = riders[player]
			if not rider or rider.model ~= model then
				rider = {
					model = model,
					kind = model:GetAttribute("Kind") :: string,
					rig = nil,
					train = Vehicule.train(model),
					stale = false,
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
				rider.train = Vehicule.train(model)
			end
			-- Pas de bruits de pas en roulant : le son de marche du personnage est coupé tant qu'il roule
			local steps = root:FindFirstChild("Running")
			if steps and steps:IsA("Sound") then
				steps.Volume = 0
				steps.Playing = false
			end
			-- Vitesse vers l'avant, négative en reculant
			local speed = root.AssemblyLinearVelocity:Dot(root.CFrame.LookVector)
			local yaw = select(2, root.CFrame:ToEulerAnglesYXZ())
			local turned = Conduite.angle(yaw - rider.yaw)
			rider.yaw = yaw
			-- Le joueur de cet appareil : ce que ses commandes demandent ; les autres : ce que leur trajet montre
			local car, train = Config.Vehicles[rider.kind], rider.train
			local steer = train.steer
			if player == Players.LocalPlayer then
				steer = Conduite.lock(car, speed, Pilotage.wheel())
			elseif math.abs(speed) > SLOW then
				steer = Conduite.guess(car, turned / (speed * dt))
			end
			Vehicule.roll(train, speed * dt, turned, steer, dt)

			-- Un personnage dont l'apparence vient d'arriver a changé de pièces : on le mesure à nouveau
			local rig = rider.rig
			if not rig or rig.joints.Root.Parent == nil then
				rig = Conducteur.personnage(character, Vehicule.joints(character))
				rider.rig = rig
			end
			if model.PrimaryPart then
				Lumieres.phare(model.PrimaryPart, rider.kind)
				Moteurs.tourner(ctx, model.PrimaryPart, rider.kind, speed, dt)
			end
			local ground = Vehicule.ground(model)
			if rig and ground then
				Conducteur.appliquer(rig, Conducteur.pose(rig.corps, rider.kind, ground, train.steer, if train.pedals then train.pedals.angle else 0, not Vehicule.armsFull(character)))
			end
		end
	end)
end

return Vehicule
