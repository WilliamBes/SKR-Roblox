-- La terre et les plants d'une case, construits une fois en modèles puis copiés.
-- L'origine d'un modèle est au centre de la case, sur le dessus. near : version détaillée, de près.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Plants = {}

local VARIANTS = 3 -- dessins différents, pour que le champ ne se répète pas

local FURROW = Color3.fromRGB(100, 66, 42)
local CLOD = Color3.fromRGB(139, 98, 64)
local PEBBLE = Color3.fromRGB(172, 156, 138)
local DRY = Color3.fromRGB(184, 160, 92)
local SPROUT = Color3.fromRGB(134, 214, 76)
local LEAF = Color3.fromRGB(88, 172, 58)
local LEAF_LIGHT = Color3.fromRGB(128, 196, 70)
local UNRIPE = Color3.fromRGB(178, 208, 84)
local UNRIPE_LIGHT = Color3.fromRGB(206, 224, 112)
local STRAW = Color3.fromRGB(212, 168, 76)
local STRAW_LEAF = Color3.fromRGB(228, 192, 100)
local GRAIN = Color3.fromRGB(226, 160, 40)
local GRAIN_LIGHT = Color3.fromRGB(244, 192, 70)
local AWN = Color3.fromRGB(248, 218, 136)

-- Places des tiges dans une case, en studs depuis son centre
local SPOTS = { { -1.5, -1.4 }, { 0.1, -1.6 }, { 1.5, -1.25 }, { -0.75, 0.05 }, { 0.95, 0.1 }, { -1.5, 1.45 }, { 0.55, 1.5 }, { 1.7, 0.95 } }
local FURROWS = { -1.4, 0, 1.4 }

local templates: { [string]: Model } = {}

local function piece(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- les touchers traversent le plant jusqu'à la case
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- Forme allongée et arrondie : grain, épi, motte
local function oval(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = piece(parent, size, cf, color, material)
end

-- Feuille longue qui part d'un point et retombe vers l'extérieur
local function blade(parent: Instance, from: CFrame, yaw: number, tilt: number, length: number, color: Color3)
	local low = from * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, tilt)
	piece(parent, Vector3.new(0.17, length * 0.65, 0.05), low * CFrame.new(0, length * 0.32, 0), color)
	local high = low * CFrame.new(0, length * 0.64, 0) * CFrame.Angles(0, 0, tilt * 0.9)
	piece(parent, Vector3.new(0.11, length * 0.4, 0.04), high * CFrame.new(0, length * 0.18, 0), color)
end

-- Épi : grains en chevrons des deux côtés, puis les barbes
local function ear(parent: Instance, cf: CFrame, dark: Color3, light: Color3, awns: boolean)
	for k = 0, 3 do
		local side = if k % 2 == 0 then -1 else 1
		local color = if side < 0 then dark else light
		oval(parent, Vector3.new(0.28, 0.47, 0.3), cf * CFrame.new(side * 0.11, 0.14 + k * 0.18, 0) * CFrame.Angles(0, 0, -side * 0.42), color)
	end
	oval(parent, Vector3.new(0.24, 0.45, 0.24), cf * CFrame.new(0, 0.95, 0), light)
	if awns then
		for _, side in { -1, 1 } do
			local root = cf * CFrame.new(side * 0.08, 0.85, 0) * CFrame.Angles(0, 0, -side * 0.3)
			piece(parent, Vector3.new(0.035, 0.6, 0.035), root * CFrame.new(0, 0.3, 0), AWN)
		end
	end
end

local function soil(model: Instance, width: number, near: boolean, random: Random)
	for _, z in FURROWS do
		local ridge = piece(model, Vector3.new(width - 0.5, 0.5, 0.62), CFrame.new(0, -0.07, z), FURROW, Enum.Material.Ground)
		ridge.Shape = Enum.PartType.Cylinder
	end
	if near then
		for _ = 1, 4 do
			local cf = CFrame.new(random:NextNumber(-2, 2), 0.04, random:NextNumber(-0.9, 0.9)) * CFrame.Angles(random:NextNumber(0, 3), random:NextNumber(0, 3), 0)
			piece(model, Vector3.one * random:NextNumber(0.16, 0.34), cf, CLOD, Enum.Material.Ground)
		end
	end
end

-- Terre pas encore bêchée : cailloux, mottes et brins secs
local function rough(model: Instance, random: Random)
	for _ = 1, 4 do
		local size = random:NextNumber(0.2, 0.5)
		oval(model, Vector3.new(size, size * 0.55, size * 0.8), CFrame.new(random:NextNumber(-2, 2), 0.05, random:NextNumber(-2, 2)) * CFrame.Angles(0, random:NextNumber(0, 6), 0), PEBBLE, Enum.Material.Slate)
	end
	local tuft = CFrame.new(random:NextNumber(-1.5, 1.5), 0, random:NextNumber(-1.5, 1.5))
	for i = 1, 4 do
		blade(model, tuft, i * 1.6, random:NextNumber(0.35, 0.8), random:NextNumber(0.5, 0.8), DRY)
	end
end

local function plant(model: Instance, base: CFrame, stage: number, near: boolean, random: Random)
	local yaw = random:NextNumber(0, 6.28)
	if stage == 1 then
		blade(model, base, yaw, 0.55, 0.6, SPROUT)
		blade(model, base, yaw + math.pi, 0.45, 0.75, LEAF_LIGHT)
		return
	end
	if stage == 2 then
		for i = 0, 2 do
			blade(model, base, yaw + i * 2.1, random:NextNumber(0.15, 0.45), random:NextNumber(1, 1.5), if i == 0 then LEAF_LIGHT else LEAF)
		end
		return
	end
	local ripe = stage == 4
	local height = random:NextNumber(1.55, 2) - (if ripe then 0 else 0.25)
	piece(model, Vector3.new(0.11, height, 0.11), base * CFrame.new(0, height / 2, 0), if ripe then STRAW else LEAF)
	if near then
		blade(model, base * CFrame.new(0, height * 0.25, 0), yaw, 0.6, height * 0.6, if ripe then STRAW_LEAF else LEAF_LIGHT)
		ear(model, base * CFrame.new(0, height - 0.05, 0) * CFrame.Angles(0, yaw, 0), if ripe then GRAIN else UNRIPE, if ripe then GRAIN_LIGHT else UNRIPE_LIGHT, ripe)
	else
		-- De loin : un épi fin et penché, avec sa barbe
		local tip = base * CFrame.new(0, height, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, 0.3)
		oval(model, Vector3.new(0.32, 0.9, 0.32), tip * CFrame.new(0, 0.3, 0), if ripe then GRAIN else UNRIPE)
		piece(model, Vector3.new(0.07, 0.6, 0.07), tip * CFrame.new(0, 0.95, 0), if ripe then AWN else UNRIPE_LIGHT)
	end
end

-- stage : nil terre brute, 0 sillons, 1 à 4 pousse du plant
local function make(stage: number?, rarity: number, near: boolean, variant: number): Model
	local model = Instance.new("Model")
	local random = Random.new(variant * 31 + (stage or 9))
	local width = Config.Farm.tile
	if stage == nil then
		rough(model, random)
	else
		if stage < 4 or not near then
			soil(model, width, near, random)
		end
		if stage > 0 then
			for _, spot in SPOTS do
				local x = spot[1] + random:NextNumber(-0.25, 0.25)
				local z = spot[2] + random:NextNumber(-0.25, 0.25)
				local lean = CFrame.Angles(random:NextNumber(-0.12, 0.12), 0, random:NextNumber(-0.12, 0.12))
				plant(model, CFrame.new(x, 0, z) * lean, stage, near, random)
			end
		end
	end
	-- Graine rare ou légendaire : un liseré lumineux de sa couleur au pied du plant
	if rarity > 1 then
		local color = UI.rgb(Config.Rarities[rarity].color)
		local edge = width / 2 - 0.4
		for _, z in { -edge, edge } do
			piece(model, Vector3.new(width - 0.7, 0.14, 0.2), CFrame.new(0, 0.1, z), color, Enum.Material.Neon)
			piece(model, Vector3.new(0.2, 0.14, width - 0.7), CFrame.new(z, 0.1, 0), color, Enum.Material.Neon)
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

-- Copie du modèle voulu, posée sur la case. seed : numéro de la case.
function Plants.build(parent: Instance, top: CFrame, stage: number?, rarity: number, near: boolean, seed: number): Model
	local variant = seed % VARIANTS
	local key = `{stage or "x"}:{rarity}:{near}:{variant}`
	local template = templates[key]
	if not template then
		template = make(stage, rarity, near, variant)
		templates[key] = template
	end
	local model = template:Clone()
	-- Un demi-tour une case sur deux : les sillons restent alignés
	model:PivotTo(if seed % 2 == 0 then top else top * CFrame.Angles(0, math.pi, 0))
	model.Parent = parent
	return model
end

return Plants
