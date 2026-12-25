-- L'eau des asperseurs. Quand les tuyaux arrosent une parcelle, le serveur écrit jusqu'à quelle heure sur son modèle
-- (attribut « Until ») : ses têtes vont et viennent, chacune lance son jet, et on l'entend de près. Chaque appareil n'anime que
-- les parcelles les plus proches (Config.Irrigation). Et l'eau que le joueur verse de son seau (Config.Pour).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Irrigation = require(ReplicatedStorage.Shared.Irrigation)

local Arrosage = {}

local OPTIONS = Config.Irrigation
local WATER = OPTIONS.water
local HEADS = Irrigation.asperseurs(Config)
local SPEED, PITCH = Irrigation.jet(Config)
-- Le bout de la buse, depuis le pied de la tête, l'eau partant vers -Z (voir server/Modeles/Irrigation)
local BUSE = CFrame.new(0, 0.06, 0) * CFrame.Angles(math.rad(PITCH), 0, 0) * CFrame.new(0, 0, -1.15)
local CHECK = 0.3 -- secondes entre deux choix des parcelles à animer

-- pied : autour de quoi la tête tourne ; pose : la pièce, depuis ce pied tourné comme elle
type Tete = { part: BasePart, pied: CFrame, pose: CFrame, drops: ParticleEmitter }
type Parcelle = { heads: { Tete }, elapsed: number, sound: Sound }

-- Des gouttes étirées dans leur chute, à l'arrêt. face : par où elles partent ; flight : secondes de vol
function Arrosage.gouttes(parent: Instance, face: Enum.NormalId, slowest: number, fastest: number, flight: number, size: { number }): ParticleEmitter
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	drops.EmissionDirection = face
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.Speed = NumberRange.new(slowest, fastest)
	drops.Acceleration = Vector3.new(0, -OPTIONS.gravity, 0)
	drops.Lifetime = NumberRange.new(flight)
	drops.SpreadAngle = Vector2.new(OPTIONS.spray, OPTIONS.spray)
	drops.Size = NumberSequence.new(size[1], size[2])
	drops.Squash = NumberSequence.new(WATER.squash)
	drops.Transparency = NumberSequence.new(WATER.transparency[1], WATER.transparency[2])
	drops.Color = ColorSequence.new(Color3.fromRGB(WATER.color[1], WATER.color[2], WATER.color[3]))
	drops.LightInfluence = 0
	drops.LightEmission = 0.2
	drops.Enabled = false
	drops.Parent = parent
	return drops
end

local function jet(part: BasePart, buse: CFrame, rate: number): ParticleEmitter
	local spot = Instance.new("Attachment")
	spot.Parent = part
	spot.WorldCFrame = buse
	local drops = Arrosage.gouttes(spot, Enum.NormalId.Front, SPEED * WATER.slowest, SPEED, OPTIONS.flight, WATER.size)
	drops.Rate = rate
	return drops
end

-- L'eau du seau tombe d'un coup sur les cases arrosées : leur milieu et leur étendue, envoyés par le serveur
local function verser(ctx: any, phone: boolean)
	local pour = Config.Pour
	local limits = if phone then pour.phone else pour
	local cloud = Instance.new("Part")
	cloud.Name = "EauDuSeau"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.CastShadow = false
	cloud.Transparency = 1
	-- Le temps d'arriver au sol
	local flight = (math.sqrt(pour.speed ^ 2 + 2 * OPTIONS.gravity * pour.height) - pour.speed) / OPTIONS.gravity
	local shower = Arrosage.gouttes(cloud, Enum.NormalId.Bottom, pour.speed * 0.6, pour.speed, flight, pour.size)
	shower.Transparency = NumberSequence.new(pour.transparency[1], pour.transparency[2])
	shower.Color = ColorSequence.new(Color3.fromRGB(pour.color[1], pour.color[2], pour.color[3]))
	cloud.Parent = workspace
	ctx.onEvent("pour", function(center: Vector3, spread: Vector3, count: number)
		local tile = Config.Farm.tile
		cloud.Size = Vector3.new(spread.X + tile * 0.8, 0.4, spread.Z + tile * 0.8)
		cloud.CFrame = CFrame.new(center + Vector3.new(0, pour.height, 0))
		local zoom = 1 + pour.grow * math.max(spread.X, spread.Z) / tile
		shower.Size = NumberSequence.new(pour.size[1] * zoom, pour.size[2] * zoom)
		shower:Emit(math.min(limits.most, count * limits.drops))
	end)
end

function Arrosage.start(ctx: any)
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local limits = if phone then OPTIONS.phone else OPTIONS
	verser(ctx, phone)
	local known: { [Model]: Parcelle } = {}
	local running: { [Model]: Parcelle } = {}

	-- nil tant que ses têtes ne sont pas toutes arrivées du serveur
	local function equip(model: Model): Parcelle?
		local centre = model:GetPivot()
		local parts: { BasePart } = {}
		for i in HEADS do
			local part = model:FindFirstChild("Tete" .. i)
			if not part then
				return nil
			end
			parts[i] = part :: BasePart
		end
		local heads: { Tete } = {}
		for i, head in HEADS do
			local pied = centre * CFrame.new(head.x, OPTIONS.head, head.z)
			local rest = pied * CFrame.Angles(0, math.rad(head.turn), 0)
			heads[i] = { part = parts[i], pied = pied, pose = rest:ToObjectSpace(parts[i].CFrame), drops = jet(parts[i], rest * BUSE, limits.drops) }
		end
		-- Le bruit vient du milieu du côté de l'allée
		local plot = { heads = heads, elapsed = 0, sound = ctx.near("Arroseurs", Config.Ambience.sprinklers, parts[7]) }
		known[model] = plot
		model.Destroying:Connect(function()
			known[model], running[model] = nil, nil
		end)
		return plot
	end

	local function switch(plot: Parcelle, on: boolean)
		for _, head in plot.heads do
			head.drops.Enabled = on
		end
		if on then
			plot.sound:Play()
		else
			plot.sound:Stop()
		end
	end

	-- Les parcelles qu'on arrose en ce moment, les plus proches d'abord
	local function choose()
		local now, eye = workspace:GetServerTimeNow(), workspace.CurrentCamera.CFrame.Position
		local near: { { model: Model, distance: number } } = {}
		for _, model in CollectionService:GetTagged("Arrosage") do
			local finish = model:GetAttribute("Until")
			if finish and finish > now and model:IsA("Model") then
				local distance = (model:GetPivot().Position - eye).Magnitude
				if distance < limits.view then
					table.insert(near, { model = model, distance = distance })
				end
			end
		end
		table.sort(near, function(a, b)
			return a.distance < b.distance
		end)
		local chosen: { [Model]: Parcelle } = {}
		for i = 1, math.min(limits.plots, #near) do
			local model = near[i].model
			local plot = known[model] or equip(model)
			if plot then
				chosen[model] = plot
				if not running[model] then
					switch(plot, true)
				end
			end
		end
		for model, plot in running do
			if not chosen[model] then
				switch(plot, false)
			end
		end
		running = chosen
	end

	local wait = 0
	RunService.RenderStepped:Connect(function(dt)
		wait -= dt
		if wait <= 0 then
			wait = CHECK
			choose()
		end
		local parts: { BasePart }, places: { CFrame } = {}, {}
		for _, plot in running do
			plot.elapsed += dt
			for i, head in plot.heads do
				local angle = Irrigation.angle(Config, HEADS[i], plot.elapsed, i * WATER.phase)
				table.insert(parts, head.part)
				table.insert(places, head.pied * CFrame.Angles(0, math.rad(angle), 0) * head.pose)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Arrosage
