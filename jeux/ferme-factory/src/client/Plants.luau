-- La terre et les plants d'une case, construits une fois en modèles puis copiés.
-- L'origine d'un modèle est au centre de la case, sur le dessus. near : version détaillée, de près.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local UI = require(script.Parent.Composants)

local Plants = {}

local VARIANTS = 3 -- dessins différents, pour que le champ ne se répète pas

local C = Palette.couleurs
-- La matière Ground assombrit : la terre est éclaircie pour retrouver la couleur de la palette
local function earth(color: Color3): Color3
	return Color3.new(math.min(1, color.R * 1.7), math.min(1, color.G * 1.7), math.min(1, color.B * 1.7))
end
local FURROW = earth(Palette.clair(C.terre, 0.04))
local CLOD = earth(Palette.clair(C.terre, 0.12))
local PEBBLE = C.pierre
local DRY = Palette.sombre(C.paille, 0.12)
local SPROUT = Palette.clair(C.feuille, 0.2)
local LEAF = C.feuille
local LEAF_LIGHT = Palette.clair(C.feuille, 0.12)
local UNRIPE = C.feuille:Lerp(C.ble, 0.4)
local UNRIPE_LIGHT = C.feuille:Lerp(C.ble, 0.6)
local STRAW = Palette.sombre(C.ble, 0.12)
local STRAW_LEAF = C.paille
local GRAIN = C.ble
local GRAIN_LIGHT = Palette.clair(C.ble, 0.2)
local AWN = Palette.clair(C.ble, 0.4)

-- Tailles fixes : une forme est fabriquée par taille (voir Plants.prechauffer)
local POINT = { 0.15, 1 } -- feuille : pointue dans sa largeur
local SHARP = { 0.2, 0.2 } -- bout d'un épi
local FLARE = { 1.3, 1.3 } -- rang de grains, évasé vers le haut
local SHORT = Vector3.new(0.2, 0.6, 0.06) -- pousses
local MEDIUM = Vector3.new(0.24, 0.8, 0.06)
local LONG = Vector3.new(0.26, 1.1, 0.06)
local TALL = Vector3.new(0.28, 1.4, 0.06)
-- Les trois rangs de grains d'un épi, de bas en haut
local GRAINS = { Vector3.new(0.34, 0.34, 0.28), Vector3.new(0.3, 0.34, 0.24), Vector3.new(0.24, 0.34, 0.22) }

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

-- Pièce à arête cassée ; top : largeurs du haut par rapport au bas
local function shaped(parent: Instance, size: Vector3, cf: CFrame, color: Color3, top: { number }?, material: Enum.Material?, edge: number?): BasePart
	local part = Formes.boite(size, { arete = edge or 0.02, haut = top })
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- Caillou ou motte à facettes
local function rock(parent: Instance, size: Vector3, cf: CFrame, color: Color3, seed: number, material: Enum.Material)
	local part = Formes.facettes("caillou", seed)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.Parent = parent
end

-- Feuille pointue qui part d'un point et s'écarte vers l'extérieur
local function blade(parent: Instance, from: CFrame, yaw: number, tilt: number, size: Vector3, color: Color3)
	local low = from * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, tilt)
	shaped(parent, size, low * CFrame.new(0, size.Y / 2, 0), color, POINT)
end

-- Épi : trois rangs de grains carrés, de plus en plus clairs, et sa pointe
local function ear(parent: Instance, cf: CFrame, dark: Color3, light: Color3, tip: Color3)
	for i, size in GRAINS do
		shaped(parent, size, cf * CFrame.new(0, 0.16 + (i - 1) * 0.3, 0) * CFrame.Angles(0, (i - 1) * 0.4, 0), dark:Lerp(light, (i - 1) / 2), FLARE, nil, 0.04)
	end
	shaped(parent, Vector3.new(0.22, 0.32, 0.18), cf * CFrame.new(0, 1.07, 0), tip, SHARP)
end

local function soil(model: Instance, width: number, near: boolean, random: Random)
	for _, z in FURROWS do
		shaped(model, Vector3.new(width - 0.5, 0.36, 0.9), CFrame.new(0, 0.06, z), FURROW, { 0.96, 0.5 }, Enum.Material.Ground, 0.06)
	end
	if near then
		for i = 1, 4 do
			local cf = CFrame.new(random:NextNumber(-2, 2), 0.06, random:NextNumber(-0.9, 0.9)) * CFrame.Angles(random:NextNumber(0, 3), random:NextNumber(0, 3), 0)
			rock(model, Vector3.one * random:NextNumber(0.2, 0.4), cf, CLOD, i, Enum.Material.Ground)
		end
	end
end

-- Terre pas encore bêchée : cailloux et touffe sèche
local function rough(model: Instance, random: Random)
	for i = 1, 4 do
		local size = random:NextNumber(0.25, 0.55)
		rock(model, Vector3.new(size, size * 0.55, size * 0.8), CFrame.new(random:NextNumber(-2, 2), 0.05, random:NextNumber(-2, 2)) * CFrame.Angles(0, random:NextNumber(0, 6), 0), PEBBLE, i, Enum.Material.Slate)
	end
	local tuft = CFrame.new(random:NextNumber(-1.5, 1.5), 0, random:NextNumber(-1.5, 1.5))
	blade(model, tuft, 0, 0, MEDIUM, DRY)
	blade(model, tuft * CFrame.new(-0.16, 0, 0), 0, 0.4, SHORT, DRY)
	blade(model, tuft * CFrame.new(0.16, 0, 0), 0, -0.4, SHORT, DRY)
end

local function plant(model: Instance, base: CFrame, stage: number, near: boolean, random: Random)
	local yaw = random:NextNumber(0, 6.28)
	if stage == 1 then
		blade(model, base, yaw, 0.55, SHORT, SPROUT)
		blade(model, base, yaw + math.pi, 0.45, MEDIUM, LEAF_LIGHT)
		return
	end
	if stage == 2 then
		for i = 0, 2 do
			blade(model, base, yaw + i * 2.1, random:NextNumber(0.15, 0.45), if i == 0 then TALL else LONG, if i == 0 then LEAF_LIGHT else LEAF)
		end
		return
	end
	local ripe = stage == 4
	local height = random:NextNumber(1.55, 2) - (if ripe then 0 else 0.25)
	piece(model, Vector3.new(0.13, height, 0.13), base * CFrame.new(0, height / 2, 0), if ripe then STRAW else LEAF)
	local dark = if ripe then GRAIN else UNRIPE
	local tip = if ripe then AWN else UNRIPE_LIGHT
	if near then
		blade(model, base * CFrame.new(0, height * 0.25, 0), yaw, 0.6, LONG, if ripe then STRAW_LEAF else LEAF_LIGHT)
		ear(model, base * CFrame.new(0, height - 0.05, 0) * CFrame.Angles(0, yaw, 0), dark, if ripe then GRAIN_LIGHT else UNRIPE_LIGHT, tip)
	else
		-- De loin : un épi d'un seul bloc, penché, avec sa pointe
		local top = base * CFrame.new(0, height, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, 0.2)
		shaped(model, Vector3.new(0.34, 0.86, 0.28), top * CFrame.new(0, 0.34, 0), dark, FLARE, nil, 0.04)
		shaped(model, Vector3.new(0.2, 0.44, 0.16), top * CFrame.new(0, 0.98, 0), tip, SHARP)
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

-- Fabrique les formes de tous les stades : à appeler au démarrage, avant Formes.fermer()
function Plants.prechauffer()
	make(nil, 1, true, 0):Destroy()
	for stage = 0, 4 do
		make(stage, 1, true, 0):Destroy()
		make(stage, 1, false, 0):Destroy()
	end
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
