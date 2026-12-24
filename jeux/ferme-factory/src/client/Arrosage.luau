-- L'eau des asperseurs. Quand les tuyaux arrosent une parcelle, le serveur écrit jusqu'à quelle heure sur son modèle
-- (attribut « Until ») : ses têtes vont et viennent, chacune lance son jet, et on l'entend de près. Chaque appareil n'anime que
-- les parcelles les plus proches (Config.Irrigation).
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

local function jet(part: BasePart, buse: CFrame, rate: number): ParticleEmitter
	local spot = Instance.new("Attachment")
	spot.Parent = part
	spot.WorldCFrame = buse
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	drops.EmissionDirection = Enum.NormalId.Front
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.Speed = NumberRange.new(SPEED * WATER.slowest, SPEED)
	drops.Acceleration = Vector3.new(0, -OPTIONS.gravity, 0)
	drops.Lifetime = NumberRange.new(OPTIONS.flight)
	drops.SpreadAngle = Vector2.new(OPTIONS.spray, OPTIONS.spray)
	drops.Size = NumberSequence.new(WATER.size[1], WATER.size[2])
	drops.Squash = NumberSequence.new(WATER.squash)
	drops.Transparency = NumberSequence.new(WATER.transparency[1], WATER.transparency[2])
	drops.Color = ColorSequence.new(Color3.fromRGB(WATER.color[1], WATER.color[2], WATER.color[3]))
	drops.LightInfluence = 0
	drops.LightEmission = 0.2
	drops.Rate = rate
	drops.Enabled = false
	drops.Parent = spot
	return drops
end

function Arrosage.start(ctx: any)
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local limits = if phone then OPTIONS.phone else OPTIONS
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
