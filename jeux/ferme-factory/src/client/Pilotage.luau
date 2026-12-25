-- La physique du véhicule du joueur, simulée sur son appareil : suspension sur les deux roues,
-- moteur, freins, adhérence des pneus et inclinaison. Le personnage ne marche plus : ce sont des
-- forces qui le poussent, et la gravité comme les chocs sont ceux de Roblox.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Conduite = require(ReplicatedStorage.Shared.Conduite)
local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)

local Pilotage = {}

local LOST = 0.6 -- écart de cap (radians) au-delà duquel on repart de l'orientation réelle
local MAX_LIFT = 4 -- poussée maximale de la suspension, en multiple de la gravité
local SWEEP = 2 -- rayon (studs) balayé sous un engin qui vole, pour ne pas rater un lampadaire

type Ride = {
	character: Model,
	kind: string,
	humanoid: Humanoid,
	root: BasePart,
	car: any,
	boost: number, -- ce qui pousse son moteur (voir Progression.rideBoost)
	asphalt: boolean, -- roule-t-il sur l'asphalte ? Il y va plus vite
	yaw: number,
	lean: number,
	tilt: number,
	force: VectorForce,
	align: AlignOrientation,
	parts: { Instance },
	ground: RaycastParams,
	wheel: number, -- place du guidon, de -1 à 1, positive à gauche
	turned: number, -- rotation que la caméra n'a pas encore suivie
	pace: number, -- vitesse à laquelle la caméra tourne (rad/s)
	zoom: { number }?, -- recul de la caméra avant de monter : au plus près, au plus loin
}

local ride: Ride? = nil

-- Place du guidon que tient le joueur (de -1 à 1, positive à gauche)
function Pilotage.wheel(): number
	return if ride then ride.wheel else 0
end

-- Les réglages du véhicule : ceux de son moteur, et plus vite sur l'asphalte
local function tune(kind: string, boost: number, asphalt: boolean): any
	local road = if asphalt then Config.Asphalt else 1
	return Conduite.tune(Config.Vehicles[kind], boost * road, Config.TopSpeed * road)
end

local function yawOf(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function mount(character: Model, humanoid: Humanoid, root: BasePart, kind: string, boost: number): Ride
	local car = tune(kind, boost, false)
	humanoid.PlatformStand = true
	local center = Instance.new("Attachment")
	center.Name = "Pilotage"
	center.Parent = root

	local force = Instance.new("VectorForce")
	force.Attachment0 = center
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.zero
	force.Parent = root

	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = center
	align.MaxTorque = 1e6
	align.Responsiveness = car.upright
	align.CFrame = root.CFrame.Rotation
	align.Parent = root

	-- Carrosserie invisible : le véhicule dépasse du personnage et ne doit pas traverser les murs. Elle
	-- reste au-dessus des petites marches, que la suspension franchit.
	local rest = humanoid.HipHeight + root.Size.Y / 2 + (car.lift or 0)
	local body = Instance.new("Part")
	body.Name = "Carrosserie"
	local front, back = car.wheels[1], car.wheels[2]
	body.Size = Vector3.new(if car.body then car.body[1] else 1.6, if car.body then car.body[2] else 1.8, front + back + 1.3)
	body.Transparency = 1
	body.Massless = true
	body.CanQuery = false
	body.CanTouch = false
	body.CanCollide = not car.hover
	body.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.1, 0.1, 100, 1)
	local offset = CFrame.new(0, -rest + car.step + body.Size.Y / 2, (back - front) / 2)
	body.CFrame = root.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = body
	weld.C0 = offset
	weld.Parent = body
	body.Parent = character

	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.FilterDescendantsInstances = { character }
	ground.RespectCanCollide = true

	-- Un grand véhicule se regarde de plus loin
	local player = Players.LocalPlayer
	local zoom = nil
	if car.zoom then
		zoom = { player.CameraMinZoomDistance, player.CameraMaxZoomDistance }
		player.CameraMaxZoomDistance = math.max(player.CameraMaxZoomDistance, car.zoom * 2)
		player.CameraMinZoomDistance = car.zoom
	end

	return {
		zoom = zoom,
		character = character,
		kind = kind,
		humanoid = humanoid,
		root = root,
		car = car,
		boost = boost,
		asphalt = false,
		yaw = yawOf(root.CFrame),
		lean = 0,
		tilt = 0,
		force = force,
		align = align,
		parts = { force, align, center, body },
		ground = ground,
		wheel = 0,
		turned = 0,
		pace = 0,
	}
end

local function unmount(mounted: Ride)
	for _, part in mounted.parts do
		part:Destroy()
	end
	if mounted.zoom then
		local player, far = Players.LocalPlayer, mounted.zoom[2]
		player.CameraMinZoomDistance = mounted.zoom[1]
		-- Ramène la caméra près du joueur, puis le laisse reculer comme avant
		player.CameraMaxZoomDistance = math.min(far, 14)
		task.delay(0.3, function()
			player.CameraMaxZoomDistance = far
		end)
	end
	local root, humanoid = mounted.root, mounted.humanoid
	if root.Parent and humanoid.Parent and humanoid.Health > 0 then
		-- Redresse le personnage avant de lui rendre ses jambes
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yawOf(root.CFrame), 0)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

-- wish : direction voulue dans le monde ou, si manual, les commandes elles-mêmes (X : guidon, -Z : pédales)
local function drive(mounted: Ride, wish: Vector3, manual: boolean, dt: number)
	local car, root = mounted.car, mounted.root
	local actual = yawOf(root.CFrame)
	if math.abs(Conduite.angle(actual - mounted.yaw)) > LOST then
		mounted.yaw = actual
	end
	local forward = CFrame.Angles(0, mounted.yaw, 0).LookVector
	local right = forward:Cross(Vector3.yAxis)
	local velocity = root.AssemblyLinearVelocity
	local speed = velocity:Dot(forward)

	-- Le sol sous chaque roue : sa hauteur, la pente, et si c'est de l'asphalte
	local rest = mounted.humanoid.HipHeight + root.Size.Y / 2 + (car.lift or 0)
	local heights = {}
	local asphalt = false
	if car.hover then
		-- Un engin qui vole suit le plus haut de ce qui est dessous et, selon son élan, de ce qui arrive devant
		for _, reach in { -car.wheels[2], 0, car.wheels[1], car.wheels[1] + math.max(0, speed) * car.ahead / 2, car.wheels[1] + math.max(0, speed) * car.ahead } do
			local from = root.Position + forward * reach + Vector3.new(0, car.climb, 0)
			local hit = workspace:Spherecast(from, SWEEP, Vector3.new(0, -2 * car.climb - rest, 0), mounted.ground)
			if hit then
				heights[1] = math.max(heights[1] or hit.Position.Y, hit.Position.Y)
				asphalt = asphalt or (reach == 0 and hit.Instance:GetAttribute("Asphalte") == true)
			end
		end
	else
		for i, reach in { car.wheels[1], -car.wheels[2] } do
			local from = root.Position + forward * reach + Vector3.new(0, car.step - rest, 0)
			local hit = workspace:Raycast(from, Vector3.new(0, -(car.step + car.travel), 0), mounted.ground)
			heights[i] = hit and hit.Position.Y
			asphalt = asphalt or (hit ~= nil and hit.Instance:GetAttribute("Asphalte") == true)
		end
	end
	local front, back = heights[1], heights[2]
	local floor = if front and back then (front + back) / 2 else front or back
	local pitch = if front and back then math.atan2(front - back, car.wheels[1] + car.wheels[2]) else 0
	local grounded = floor ~= nil and root.Position.Y - floor - rest < car.travel
	-- En l'air, il garde l'allure du sol qu'il a quitté
	if floor and asphalt ~= mounted.asphalt then
		mounted.asphalt = asphalt
		car = tune(mounted.kind, mounted.boost, asphalt)
		mounted.car = car
	end

	local accel, turn
	if manual then
		accel, turn, mounted.wheel = Conduite.steer(car, speed, -wish.Z, -wish.X)
	else
		local push = math.min(1, wish.Magnitude)
		local angle = if push > 0 then Conduite.angle(math.atan2(-wish.X, -wish.Z) - mounted.yaw) else 0
		accel, turn, mounted.wheel = Conduite.step(car, speed, angle, push)
	end
	local lean = 0
	if grounded then
		mounted.yaw += turn * dt
		mounted.turned = Conduite.angle(mounted.turned + turn * dt)
		lean = Conduite.lean(car, speed, turn, workspace.Gravity)
		-- Ressort et amortisseur ; les pneus annulent la glissade de côté
		local float = if car.hover then math.sin(os.clock() * 1.3) * car.hover else 0
		local height = root.Position.Y - (floor :: number) - rest - float
		local spring = workspace.Gravity - car.suspension * car.suspension * height - 2 * car.suspension * velocity.Y
		local lift = math.clamp(spring, 0, workspace.Gravity * MAX_LIFT)
		local side = -velocity:Dot(right) * car.grip
		mounted.force.Force = (forward * accel + right * side + Vector3.yAxis * lift) * root.AssemblyMass
	else
		mounted.force.Force = Vector3.zero
	end
	mounted.lean += (lean - mounted.lean) * math.min(1, dt * 8)
	-- Le gyropode penche vers l'avant pour avancer, et vers l'arrière pour freiner
	local tilt = if car.tilt then math.clamp(speed / car.speed * 0.6 + accel / car.accel * 0.4, -1, 1) * car.tilt else 0
	mounted.tilt += (tilt - mounted.tilt) * math.min(1, dt * 6)
	mounted.align.CFrame = CFrame.Angles(0, mounted.yaw, 0) * CFrame.Angles(pitch - mounted.tilt, 0, 0) * CFrame.Angles(0, 0, mounted.lean)
end

function Pilotage.start(ctx: any)
	local player = Players.LocalPlayer
	local moveAction: InputAction? = nil -- scripts de joueur à base d'InputAction
	local controls: any = nil -- anciens scripts de joueur
	task.spawn(function()
		local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
		if module then
			controls = (require(module :: ModuleScript) :: any):GetControls()
		end
	end)

	-- Le joystick ou les touches, avant de tenir compte de la caméra : X à droite, -Z devant
	local function stick(): Vector3
		if not moveAction then
			local scripts = game:GetService("StarterPlayer"):FindFirstChild("PlayerModule")
			moveAction = scripts and scripts:FindFirstChild("MoveAction", true) :: InputAction?
		end
		if moveAction then
			local state = moveAction:GetState() :: Vector2
			return Vector3.new(state.X, 0, -state.Y)
		end
		return if controls then controls:GetMoveVector() else Vector3.zero
	end

	-- La direction voulue dans le monde : le joystick ou les touches, vus depuis la caméra
	local function wanted(manual: boolean): Vector3
		-- Essais dans Studio : un attribut du joueur remplace le joystick
		local forced = RunService:IsStudio() and player:GetAttribute("EssaiDirection")
		if typeof(forced) == "Vector3" then
			return forced
		end
		if manual then
			return stick()
		end
		local _, yaw = workspace.CurrentCamera.CFrame:ToEulerAnglesYXZ()
		return CFrame.Angles(0, yaw, 0):VectorToWorldSpace(stick())
	end

	RunService.PreSimulation:Connect(function(dt)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local model = character and character:FindFirstChild("Vehicule")
		local kind = model and model:GetAttribute("Kind") :: string?
		local riding = kind ~= nil and humanoid ~= nil and humanoid.Health > 0 and root ~= nil and root:IsA("BasePart")
		if ride and (not riding or ride.character ~= character or ride.kind ~= kind) then
			unmount(ride)
			ride = nil
		end
		if not riding then
			return
		end
		local boost = Progression.rideBoost(Config, ctx.state)
		local now = ride or mount(character :: Model, humanoid :: Humanoid, root :: BasePart, kind :: string, boost)
		ride = now
		-- Un boost de serveur commence ou finit en pleine route
		if now.boost ~= boost then
			now.boost, now.car = boost, tune(now.kind, boost, now.asphalt)
		end
		local manual = ctx.settings.steering == "vehicle"
		drive(now, wanted(manual), manual, math.min(dt, 1 / 20))
	end)
	-- Conduite au guidon : la caméra tourne avec le véhicule. Juste avant celle de Roblox, qui repart de là.
	RunService:BindToRenderStep("CameraVehicule", Enum.RenderPriority.Camera.Value - 1, function(dt)
		if not ride then
			return
		end
		local camera = workspace.CurrentCamera
		if ctx.settings.steering ~= "vehicle" or camera.CameraType ~= Enum.CameraType.Custom then
			ride.turned, ride.pace = 0, 0
			return
		end
		-- Elle suit en douceur, avec un temps de retard : un petit coup de guidon la bouge à peine
		local turned, pace = Conduite.follow(ride.turned, ride.pace, Config.VehicleCamera, math.min(dt, 1 / 20))
		ride.turned -= turned
		ride.pace = pace
		if math.abs(turned) > 1e-5 then
			local focus = camera.Focus.Position
			camera.CFrame = CFrame.new(focus) * CFrame.Angles(0, turned, 0) * CFrame.new(-focus) * camera.CFrame
		end
	end)
end

return Pilotage
