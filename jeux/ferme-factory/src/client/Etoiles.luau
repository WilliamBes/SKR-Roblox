-- Un bâtiment construit, ou qu'on vient d'améliorer : un nuage de poussière à son pied et une gerbe d'étoiles, dès que rien
-- ne le cache (l'arbre d'améliorations est souvent encore ouvert à ce moment-là).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Etoiles = {}

local SET = Config.Sparkle
local DUST = "rbxasset://textures/particles/smoke_main.dds"
local STAR = "rbxasset://textures/particles/sparkles_main.dds"
local FEW = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 0.5 else 1
local AROUND = { 11, 9, 8 } -- pour un bâtiment de taille 1 : largeur et profondeur du nuage, hauteur d'où partent les étoiles

local function sequence(...: { number }): NumberSequence
	local points = {}
	for i, point in { ... } do
		points[i] = NumberSequenceKeypoint.new(point[1], point[2])
	end
	return NumberSequence.new(points)
end

-- at : au sol, au milieu ; scale : la taille du bâtiment ; force : de 0 à 1
local function burst(at: CFrame, scale: number, force: number)
	local part = Instance.new("Part")
	part.Name = "Etoiles"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(AROUND[1] * scale, 1, AROUND[2] * scale)
	part.CFrame = at * CFrame.new(0, 0.8, 0)
	local top = part:Clone()
	top.Size = Vector3.new(AROUND[1] * 0.7 * scale, 1, AROUND[2] * 0.7 * scale)
	top.CFrame = at * CFrame.new(0, AROUND[3] * scale * 0.55, 0)

	-- La poussière roule vers le dehors, tout autour
	local dust = UI.make("ParticleEmitter", {
		Texture = DUST,
		Color = ColorSequence.new(Color3.fromRGB(236, 214, 180), Color3.fromRGB(214, 190, 156)),
		Size = sequence({ 0, 2.4 * scale }, { 0.4, 4.4 * scale }, { 1, 5.6 * scale }),
		Transparency = sequence({ 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 }),
		Lifetime = NumberRange.new(0.8, 1.5),
		Speed = NumberRange.new(5 * scale, 10 * scale),
		Drag = 3,
		Acceleration = Vector3.new(0, 2.5, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		LightInfluence = 1,
		Enabled = false,
		Parent = part,
	})
	local sparks: { ParticleEmitter } = {}
	for i, color in SET.colors do
		sparks[i] = UI.make("ParticleEmitter", {
			Texture = STAR,
			Color = ColorSequence.new(UI.rgb(color)),
			Size = sequence({ 0, 0.4 }, { 0.15, 1.5 }, { 0.7, 1.1 }, { 1, 0 }),
			Lifetime = NumberRange.new(0.9, 1.8),
			Speed = NumberRange.new(9 * scale, 17 * scale),
			Drag = 1.6,
			Acceleration = Vector3.new(0, -9, 0),
			SpreadAngle = Vector2.new(46, 46),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-120, 120),
			LightEmission = 0.55,
			LightInfluence = 0,
			Enabled = false,
			Parent = top,
		})
	end
	part.Parent = workspace
	top.Parent = workspace
	task.wait() -- les grains ne partent qu'une fois la pièce dans le monde
	dust:Emit(math.ceil(SET.dust * force * FEW))
	for i = 0, 2 do
		for _, spark in sparks do
			spark:Emit(math.ceil(SET.stars * force * FEW / 9))
		end
		if i < 2 then
			task.wait(0.14)
		end
	end
	task.delay(3, function()
		part:Destroy()
		top:Destroy()
	end)
end

function Etoiles.start(ctx: any)
	local waiting: { [string]: number } = {} -- bâtiment → force
	local pending = false

	local function play(key: string, force: number)
		local building = Config.Farm.buildings[key]
		local farm: CFrame? = ctx.state and ctx.state.farm
		if building and farm then
			if key == "field" then
				return -- le champ s'agrandit par ses parcelles : le sol est partout
			end
			burst(farm * CFrame.new(building.at[1], 0, building.at[2]), building.scale, force)
			return
		end
		-- Le personnage : à ses pieds
		local character = ctx.player.Character
		local root = character and character.PrimaryPart
		if key == "player" and root then
			burst(CFrame.new(root.Position - Vector3.new(0, 3, 0)), 0.45, force * 0.6)
		end
	end
	local function add(key: string, force: number)
		waiting[key] = math.max(waiting[key] or 0, force)
		if pending then
			return
		end
		pending = true
		task.spawn(function()
			repeat
				task.wait(0.15)
			until not ctx.fenetres.any()
			pending = false
			local list = waiting
			waiting = {}
			for name, strength in list do
				task.spawn(play, name, strength)
			end
		end)
	end
	ctx.onEvent("levelUp", function(building: string)
		add(building, 1)
	end)
	ctx.onEvent("upgraded", function(building: string)
		add(building, SET.small)
	end)
	ctx.onEvent("bought", function(key: string)
		add(key, 1)
	end)
end

return Etoiles
