-- La terre et les plants d'une case. Une case ne coûte que deux pièces au téléphone : sa terre, teintée selon qu'elle est
-- sèche ou arrosée, et tous ses plants moulés ensemble. Une troisième, lumineuse, entoure les graines rares.
-- Chaque pièce a un nom : client/Cultures ne remplace que celles dont le nom change. Origine au centre de la case, sur le
-- dessus. detail : 0 de loin, 1 de près, 2 de tout près (Config.Field).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Plants = {}

local VARIANTS = 2 -- dessins différents, tournés d'un demi-tour une case sur deux : le champ ne se répète pas

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local WHITE = Color3.new(1, 1, 1)

local PEBBLE = C.pierre
local DRY = Palette.sombre(C.paille, 0.12)
local SPROUT = Palette.clair(C.feuille, 0.2)
local LEAF = C.feuille
local LEAF_LIGHT = Palette.clair(C.feuille, 0.12)
-- Couleurs d'un plant monté en épi : vert, qui jaunit, puis mûr
local GREEN = { stalk = LEAF, leaf = LEAF_LIGHT, dark = C.feuille:Lerp(C.ble, 0.12), light = C.feuille:Lerp(C.ble, 0.3), tip = C.feuille:Lerp(C.ble, 0.35) }
local TURNING = { stalk = C.feuille:Lerp(C.ble, 0.35), leaf = C.feuille:Lerp(C.ble, 0.3), dark = C.feuille:Lerp(C.ble, 0.6), light = C.feuille:Lerp(C.ble, 0.75), tip = C.feuille:Lerp(C.ble, 0.8) }
local RIPE = { stalk = Palette.sombre(C.ble, 0.12), leaf = C.paille, dark = C.ble, light = Palette.clair(C.ble, 0.2), tip = Palette.clair(C.ble, 0.4) }

-- Le maïs : tige, longues feuilles, l'épi dans ses spathes et l'aigrette au sommet
local COB = Color3.fromRGB(250, 190, 40)
local MAIS_GREEN = { stalk = Palette.sombre(C.feuille, 0.08), leaf = LEAF, light = LEAF_LIGHT, husk = LEAF_LIGHT, tassel = SPROUT }
local MAIS_TURNING = { stalk = C.feuille, leaf = LEAF_LIGHT, light = C.feuille:Lerp(C.ble, 0.2), husk = SPROUT, tassel = C.feuille:Lerp(C.ble, 0.6) }
local MAIS_RIPE = { stalk = C.feuille:Lerp(C.ble, 0.3), leaf = C.feuille:Lerp(C.ble, 0.25), light = C.feuille:Lerp(C.ble, 0.45), husk = C.feuille:Lerp(C.paille, 0.5), tassel = C.paille }

-- Places des tiges dans une case, en studs depuis son centre
local SPOTS = { { -1.5, -1.4 }, { 0.1, -1.6 }, { 1.5, -1.25 }, { -0.75, 0.05 }, { 0.95, 0.1 }, { -1.5, 1.45 }, { 0.55, 1.5 }, { 1.7, 0.95 } }
local MAIS_SPOTS = { { -1.35, -1.4 }, { 0.65, -1.4 }, { -0.35, 0 }, { 1.45, 0.05 }, { -1.3, 1.4 }, { 0.75, 1.4 } }
local FURROWS = { -1.4, 0, 1.4 }
local GRAINS = { V(0.34, 0.34, 0.28), V(0.3, 0.34, 0.24), V(0.24, 0.34, 0.22) } -- rangs d'un épi, évasés vers le haut
local MATERIALS: { [string]: Enum.Material } = { terre = Enum.Material.Ground, lisse = Enum.Material.SmoothPlastic, lumiere = Enum.Material.Neon }

-- Une butte de terre le long de X. Elle est blanche : la case la teinte
local function butte(m: any, z: number, near: boolean, random: Random)
	local long = Config.Farm.tile / 2 - 0.25
	local function section(x: number, wide: number, high: number): { Vector3 }
		if near then
			return { V(x, -0.03, z - 0.45 * wide), V(x, 0.18 * high, z - 0.29 * wide), V(x, 0.24 * high, z - 0.18 * wide), V(x, 0.24 * high, z + 0.18 * wide), V(x, 0.18 * high, z + 0.29 * wide), V(x, -0.03, z + 0.45 * wide) }
		end
		return { V(x, -0.03, z - 0.45 * wide), V(x, 0.24 * high, z - 0.23 * wide), V(x, 0.24 * high, z + 0.23 * wide), V(x, -0.03, z + 0.45 * wide) }
	end
	local sections = { section(-long, 0.96, 1), section(long, 0.96, 1) }
	if near then
		local middle = random:NextNumber(-0.8, 0.8)
		sections = { section(-long, 0.78, 0.6), section(-long + 0.16, 1, 1), section(middle, random:NextNumber(0.96, 1.08), random:NextNumber(0.9, 1.2)), section(long - 0.16, 1, 1), section(long, 0.78, 0.6) }
	end
	m.terre:peau(sections, WHITE, { bouts = true, force = 1 })
end

local function sillons(m: any, near: boolean, random: Random)
	for _, z in FURROWS do
		butte(m, z, near, random)
	end
	if near then
		for i = 1, 4 do
			local cf = CF(random:NextNumber(-2, 2), 0.06, random:NextNumber(-0.9, 0.9)) * CFrame.Angles(random:NextNumber(0, 3), random:NextNumber(0, 3), 0)
			m.terre:boule(Vector3.one * random:NextNumber(0.2, 0.4), cf, WHITE, "rocher", { finesse = 0, graine = i })
		end
	end
end

-- Terre pas encore bêchée : cailloux et touffe sèche
local function friche(m: any, random: Random)
	for i = 1, 4 do
		local size = random:NextNumber(0.25, 0.55)
		local cf = CF(random:NextNumber(-2, 2), 0.05, random:NextNumber(-2, 2)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
		m.lisse:boule(V(size, size * 0.55, size * 0.8), cf, PEBBLE, "rocher", { finesse = 0, graine = i })
	end
	local tuft = CF(random:NextNumber(-1.5, 1.5), 0, random:NextNumber(-1.5, 1.5))
	for i = 0, 4 do
		m.lisse:feuille(random:NextNumber(0.55, 0.85), 0.2, random:NextNumber(0.1, 0.4), tuft * CFrame.Angles(0, i * 1.3, 0) * CF(0.05, 0, 0), DRY)
	end
end

-- Épi, cf à son pied. De loin, deux rangs de grains au lieu de trois ; de tout près, ils ont leurs arêtes cassées
local function epi(m: any, cf: CFrame, detail: number, tones: any)
	if detail == 0 then
		m.lisse:tour({ { 0.17, 0 }, { 0.25, 0.42, tones.light }, { 0.16, 0.44, tones.light }, { 0.21, 0.86, tones.tip }, { 0, 1.24 } }, cf, tones.dark, { pans = 4, ouvert = true })
		return
	end
	local edge = if detail == 2 then 0.04 else 0
	for i, size in GRAINS do
		m.lisse:pave(size, cf * CF(0, 0.17 + (i - 1) * 0.3, 0) * CFrame.Angles(0, (i - 1) * 0.4, 0), tones.dark:Lerp(tones.light, (i - 1) / 2), { haut = { 1.3, 1.3 }, arete = edge })
	end
	m.lisse:tronc(0.36, 0.24, 0, cf * CF(0, 1.1, 0), tones.tip, 4, { ouvert = true })
end

local function plant(m: any, base: CFrame, stage: number, detail: number, random: Random)
	local yaw = random:NextNumber(0, 6.28)
	local far = detail == 0
	local function leaf(turn: number, height: number, lean: number, length: number, width: number, color: Color3)
		m.lisse:feuille(length, width, lean, base * CF(0, height, 0) * CFrame.Angles(0, yaw + turn, 0), color, { simple = far, courbe = 0.6 })
	end
	if stage == 1 then
		leaf(0, 0, 0.1, 0.95, 0.15, LEAF_LIGHT)
		leaf(2.4, 0, 0.35, 0.75, 0.14, SPROUT)
		leaf(4.3, 0, 0.3, 0.65, 0.13, SPROUT)
	elseif stage == 2 then
		for i = 0, if far then 2 else 3 do
			leaf(i * 2.1, 0, random:NextNumber(0.06, 0.32), if i == 0 then 1.6 else random:NextNumber(1.05, 1.35), 0.21, if i == 0 then LEAF_LIGHT else LEAF)
		end
	else
		local tones = if stage == 5 then RIPE elseif stage == 4 then TURNING else GREEN
		local height = random:NextNumber(1.55, 2) - (if stage == 5 then 0 elseif stage == 4 then 0.1 else 0.25)
		m.lisse:cylindre(height, 0.16, base * CF(0, height / 2, 0), tones.stalk, if far then 3 else 4, { ouvert = true })
		if not far then
			leaf(0, height * 0.22, 0.5, 1.15, 0.24, tones.leaf)
			leaf(2.6, height * 0.42, 0.55, 0.95, 0.22, tones.leaf)
		end
		epi(m, base * CF(0, height - 0.05, 0) * CFrame.Angles(0, yaw, 0), detail, tones)
	end
end

-- L'épi de maïs, cf à son pied : ses spathes, vertes et fermées, s'ouvrent sur les grains quand il est mûr
local function epiMais(m: any, cf: CFrame, detail: number, tones: any, ripe: boolean)
	local far = detail == 0
	if ripe then
		local pans = if far then 4 elseif detail == 2 then 8 else 6
		m.lisse:tour({ { 0.13, 0.1 }, { 0.19, 0.36, COB }, { 0.17, 0.78, Palette.clair(COB, 0.2) }, { 0, 1.06 } }, cf, Palette.sombre(COB, 0.12), { pans = pans, ouvert = true })
		if detail == 2 then
			-- Les rangs de grains
			for i = 0, 2 do
				m.lisse:tour({ { 0.17, 0 }, { 0.215, 0.05 }, { 0.17, 0.1 } }, cf * CF(0, 0.42 + i * 0.16, 0), Palette.clair(COB, 0.1), { pans = 8, ouvert = true })
			end
		end
	end
	m.lisse:tour({ { 0.09, 0 }, { 0.22, 0.26 }, { if ripe then 0.24 else 0.19, 0.5 }, { if ripe then 0.27 else 0, if ripe then 0.56 else 1 } }, cf, tones.husk, { pans = if far then 4 else 5, ouvert = true })
	if not far then
		-- Ses soies, ou les spathes qui s'écartent
		for i = 0, 2 do
			m.lisse:feuille(if ripe then 0.62 else 0.34, if ripe then 0.2 else 0.07, if ripe then 0.55 else 0.3, cf * CFrame.Angles(0, i * 2.1, 0) * CF(if ripe then 0.16 else 0, if ripe then 0.36 else 0.94, 0), if ripe then tones.husk else DRY, { courbe = 0.7, simple = detail == 1 })
		end
	end
end

local function mais(m: any, base: CFrame, stage: number, detail: number, random: Random)
	local yaw = random:NextNumber(0, 6.28)
	local far = detail == 0
	local tones = if stage == 5 then MAIS_RIPE elseif stage == 4 then MAIS_TURNING else MAIS_GREEN
	local function leaf(turn: number, height: number, lean: number, length: number, width: number, color: Color3)
		m.lisse:feuille(length, width, lean, base * CF(0, height, 0) * CFrame.Angles(0, yaw + turn, 0), color, { simple = far, courbe = 1 })
	end
	if stage == 1 then
		leaf(0, 0, 0.25, 0.9, 0.22, LEAF_LIGHT)
		leaf(math.pi, 0, 0.35, 0.8, 0.2, SPROUT)
	elseif stage == 2 then
		for i = 0, if far then 2 else 3 do
			leaf(i * math.pi + i * 0.35, i * 0.14, 0.45 - i * 0.1, 1.75 - i * 0.15, 0.32, if i % 2 == 0 then LEAF else LEAF_LIGHT)
		end
	else
		local height = random:NextNumber(2.9, 3.4) - (if stage == 5 then 0 elseif stage == 4 then 0.15 else 0.6)
		m.lisse:cylindre(height, 0.22, base * CF(0, height / 2, 0), tones.stalk, if far then 3 else 5, { ouvert = true })
		-- Les feuilles montent de part et d'autre, de plus en plus courtes
		local count = if far then 3 elseif detail == 1 then 5 else 6
		for i = 0, count - 1 do
			local up = i / (count - 1)
			leaf(i * math.pi + i * 0.25, height * (0.14 + up * 0.68), 0.55 - up * 0.2, 1.65 - up * 0.65, 0.34 - up * 0.08, if i % 2 == 0 then tones.leaf else tones.light)
		end
		if stage > 3 then
			epiMais(m, base * CFrame.Angles(0, yaw + 1.4, 0) * CF(0.1, height * 0.44, 0) * CFrame.Angles(0, 0, -0.38), detail, tones, stage == 5)
		end
		-- L'aigrette
		for i = 0, if far then 1 else 4 do
			leaf(i * (if far then 3.1 else 1.26), height - 0.05, if i == 0 then 0.05 else 0.4, if i == 0 then 0.8 else 0.6, 0.1, tones.tassel)
		end
	end
end

-- Un tirage par plant : de loin comme de près, chacun reste à sa place
local function plants(m: any, spots: { { number } }, pousse: (any, CFrame, number, number, Random) -> (), stage: number, detail: number, variant: number)
	for i, spot in spots do
		local random = Random.new(variant * 100 + i)
		local x, z = spot[1] + random:NextNumber(-0.25, 0.25), spot[2] + random:NextNumber(-0.25, 0.25)
		pousse(m, CF(x, 0, z) * CFrame.Angles(random:NextNumber(-0.12, 0.12), 0, random:NextNumber(-0.12, 0.12)), stage, detail, random)
	end
end

-- Graine rare ou légendaire : un liseré lumineux au pied des plants, que la case teinte de sa couleur
local function lisere(m: any)
	local width = Config.Farm.tile
	local edge = width / 2 - 0.4
	for _, z in { -edge, edge } do
		m.lumiere:pave(V(width - 0.7, 0.14, 0.2), CF(0, 0.1, z), WHITE, { uni = true })
		m.lumiere:pave(V(0.2, 0.14, width - 0.7), CF(z, 0.1, 0), WHITE, { uni = true })
	end
end

----------------------------------------------------------------------------------------------------

-- Toutes les pièces : comment mouler chacune, d'après son nom
local MOULDS: { [string]: (any) -> () } = {
	lisere = lisere,
	sillons0 = function(m)
		sillons(m, false, Random.new(0))
	end,
}
for variant = 0, VARIANTS - 1 do
	MOULDS["friche" .. variant] = function(m)
		friche(m, Random.new(variant * 31 + 9))
	end
	MOULDS["sillons1" .. variant] = function(m)
		sillons(m, true, Random.new(variant * 31))
	end
	for stage = 1, 5 do
		for detail = 0, if stage > 2 then 2 else 1 do
			MOULDS[`plants{stage}{detail}{variant}`] = function(m)
				plants(m, SPOTS, plant, stage, detail, variant)
			end
			MOULDS[`mais{stage}{detail}{variant}`] = function(m)
				plants(m, MAIS_SPOTS, mais, stage, detail, variant)
			end
		end
	end
end

-- Noms des pièces d'une case, préparés d'avance : les choisir ne coûte rien. [variant][stage][detail], après la culture pour
-- les plants
local GROUND: { { [number]: string } } = {}
local CROPS: { [string]: { { { [number]: string } } } } = { wheat = {}, corn = {} }
local PREFIX = { wheat = "plants", corn = "mais" }
local ROUGH: { string } = {}
for variant = 0, VARIANTS - 1 do
	for crop, prefix in PREFIX do
		local names = {}
		for stage = 1, 5 do
			local near = `{prefix}{stage}1{variant}`
			names[stage] = { [0] = `{prefix}{stage}0{variant}`, [1] = near, [2] = if stage > 2 then `{prefix}{stage}2{variant}` else near }
		end
		CROPS[crop][variant + 1] = names
	end
	ROUGH[variant + 1] = "friche" .. variant
	GROUND[variant + 1] = { [0] = "sillons0", [1] = "sillons1" .. variant, [2] = "sillons1" .. variant }
end

-- La terre et les plants d'une case. stage : -1 terre brute (nue de loin), 0 sillons, 1 à 5 pousse. seed : son numéro ; crop : sa
-- culture, rien pour du blé
function Plants.noms(stage: number, detail: number, seed: number, crop: string?): (string?, string?)
	local variant = seed // 2 % VARIANTS + 1
	if stage < 0 then
		return if detail > 0 then ROUGH[variant] else nil, nil
	end
	return GROUND[variant][detail], if stage > 0 then CROPS[crop or "wheat"][variant][stage][detail] else nil
end

local templates: { [string]: { BasePart } } = {}

-- Pièces de ce nom, moulées une seule fois puis copiées
local function copy(name: string): { BasePart }
	local ready = templates[name]
	if not ready then
		ready = {}
		local whole = true
		for _, morceau in Formes.moule("culture:" .. name, MOULDS[name]) do
			local part = morceau.part
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false -- les touchers traversent le plant jusqu'à la case
			part.CanTouch = false
			part.CastShadow = false
			part.Material = MATERIALS[morceau.matiere]
			if morceau.matiere == "lumiere" then
				part:AddTag("Eclat") -- moins vif la nuit (voir client/Lumieres)
			end
			if part:IsA("MeshPart") then
				part.Color = WHITE -- les couleurs sont dans la forme
			else
				whole = false
			end
			part.CFrame = morceau.centre
			part.PivotOffset = morceau.centre:Inverse()
			table.insert(ready, part)
		end
		if not whole or #ready == 0 then
			return ready -- la forme est en route : à redemander la prochaine fois
		end
		templates[name] = ready
	end
	local parts = {}
	for i, part in ready do
		parts[i] = part:Clone()
	end
	return parts
end

-- Fabrique toutes ces formes : à appeler au démarrage, avant Formes.fermer()
function Plants.prechauffer()
	for name in MOULDS do
		copy(name)
	end
end

function Plants.teinter(parts: { BasePart }, color: Color3)
	for _, part in parts do
		part.Color = color
	end
end

-- Pose les pièces de ce nom sur une case, top au centre de son dessus
function Plants.poser(parent: Instance, name: string, top: CFrame): { BasePart }
	local parts = copy(name)
	for _, part in parts do
		part:PivotTo(top)
		part.Parent = parent
	end
	return parts
end

return Plants
