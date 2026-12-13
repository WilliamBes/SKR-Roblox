-- Petits décors d'une ferme : herbe, fleurs, bottes de paille, tonneaux, brouette, bordure de champ.
-- Tout se traverse et rien ne porte d'ombre, sauf les gros objets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Decor = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local BLADES = { Palette.sombre(C.herbe, 0.1), Palette.sombre(C.herbe, 0.02), Palette.sombre(C.feuille, 0.08) }
local PATCHES = { Palette.sombre(C.herbe, 0.04), Palette.clair(C.herbe, 0.09), Palette.clair(C.herbe, 0.04) }
local PETALS = { C.creme, C.jaune, C.rose, C.violet }
local PEBBLES = { C.pierre, Palette.clair(C.pierre, 0.2), Palette.clair(C.chemin, 0.15) }
local CUT_WOOD = Palette.clair(C.boisClair, 0.25)

-- Pièce sans collision ni ombre
local function thin(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	return Bloc.ghost(Bloc.part(parent, size, cf, color, material))
end

-- Brin pointu à plat : pointe à quatre pans aplatie (une forme pour toutes les tailles). cf : au centre.
function Decor.blade(parent: Instance, width: number, height: number, thickness: number, cf: CFrame, color: Color3): BasePart
	local part = Bloc.ghost(Bloc.taper(parent, height, width, 0, cf, color, nil, 4))
	-- Les quatre pans n'occupent que 0,71 fois la taille
	part.Size = Vector3.new(width * 1.41, height, thickness * 1.41)
	return part
end

-- Touffe d'herbe
function Decor.tuft(parent: Instance, position: Vector3, random: Random)
	local color = BLADES[random:NextInteger(1, #BLADES)]
	local yaw = random:NextNumber(0, 6.28)
	for i = 0, 2 do
		local height = random:NextNumber(0.6, 1.25)
		local cf = CFrame.new(position) * CFrame.Angles(0, yaw + i * 2.1, 0) * CFrame.Angles(0, 0, random:NextNumber(0.15, 0.55))
		Decor.blade(parent, 0.28, height, 0.12, cf * CFrame.new(0, height / 2, 0), color)
	end
end

-- Quelques fleurs cubiques serrées de la même couleur
function Decor.flowers(parent: Instance, position: Vector3, random: Random)
	local color = PETALS[random:NextInteger(1, #PETALS)]
	local heart = if color == C.jaune then C.orange else C.jaune
	for _ = 1, random:NextInteger(3, 5) do
		local height = random:NextNumber(0.45, 0.85)
		local at = CFrame.new(position + Vector3.new(random:NextNumber(-1.2, 1.2), 0, random:NextNumber(-1.2, 1.2)))
		thin(parent, Vector3.new(0.1, height, 0.1), at * CFrame.new(0, height / 2, 0), C.feuille)
		local tilt = CFrame.Angles(random:NextNumber(-0.25, 0.25), random:NextNumber(0, 1.5), random:NextNumber(-0.25, 0.25))
		local head = at * CFrame.new(0, height, 0) * tilt
		Bloc.ghost(Bloc.box(parent, Vector3.new(0.46, 0.18, 0.46), head, color))
		Bloc.ghost(Bloc.box(parent, Vector3.new(0.2, 0.16, 0.2), head * CFrame.new(0, 0.13, 0), heart))
	end
end

function Decor.pebble(parent: Instance, position: Vector3, random: Random)
	local size = random:NextNumber(0.35, 0.85)
	local cf = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6), 0) * CFrame.new(0, size * 0.12, 0)
	local color = PEBBLES[random:NextInteger(1, #PEBBLES)]
	local shape = Vector3.new(size, size * 0.55, size * 0.75)
	Bloc.ghost(Bloc.facets(parent, "caillou", shape, cf, color, random:NextInteger(0, 4), Enum.Material.Slate))
end

-- Tache plus claire ou plus sombre dans l'herbe, à 9 ou 11 côtés ; lift évite que deux taches scintillent
function Decor.lawnPatch(parent: Instance, position: Vector3, diameter: number, lift: number, random: Random)
	local color = PATCHES[random:NextInteger(1, #PATCHES)]
	local cf = CFrame.new(position + Vector3.new(0, lift, 0)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	Bloc.ghost(Bloc.taper(parent, 0.02, diameter, 1, cf, color, nil, if random:NextNumber() < 0.5 then 9 else 11))
end

-- Botte de paille ficelée. cf : au sol, au centre
function Decor.hayBale(parent: Instance, cf: CFrame)
	Bloc.box(parent, Vector3.new(3.4, 1.9, 2.1), cf * CFrame.new(0, 0.95, 0), C.paille, nil, { arete = 0.25 })
	for _, x in { -0.9, 0.9 } do
		thin(parent, Vector3.new(0.18, 1.96, 2.16), cf * CFrame.new(x, 0.95, 0), C.boisSombre)
	end
	-- Brins qui dépassent aux deux bouts, et pailles claires sur le dessus
	for _, side in { -1, 1 } do
		for _, i in { -1, 1 } do
			local at = cf * CFrame.new(side * 1.85, 0.95 + i * 0.35, i * 0.45)
			Decor.blade(parent, 0.2, 0.7, 0.14, at * CFrame.Angles(i * 0.3, 0, -side * math.rad(90)), C.jaune)
		end
	end
	for i = -1, 1 do
		local straw = cf * CFrame.new(i * 0.2, 1.91, i * 0.55) * CFrame.Angles(0, i * 0.08, 0)
		thin(parent, Vector3.new(2.8 - math.abs(i) * 0.5, 0.06, 0.12), straw, C.jaune)
	end
end

-- Tonneau bombé à dix pans, cerclé de fer
function Decor.barrel(parent: Instance, cf: CFrame)
	Bloc.taper(parent, 1.2, 1.95, 1.15, cf * CFrame.new(0, 0.6, 0), C.bois, WOOD, 10)
	Bloc.taper(parent, 1.2, 1.95, 0.85, cf * CFrame.new(0, 1.8, 0), C.bois:Lerp(C.boisClair, 0.5), WOOD, 10)
	for _, band in { { 0.35, 1.88 }, { 1.2, 2.04 }, { 2.05, 1.88 } } do
		Bloc.ghost(Bloc.taper(parent, 0.18, band[2], 1, cf * CFrame.new(0, band[1], 0), C.fer, METAL, 10)).Reflectance = 0.08
	end
	Bloc.ghost(Bloc.taper(parent, 0.08, 1.45, 1, cf * CFrame.new(0, 2.43, 0), C.boisSombre, WOOD, 10))
end

-- Brouette pleine de paille, roue vers -Z
function Decor.wheelbarrow(parent: Instance, cf: CFrame)
	Bloc.part(parent, Vector3.new(2.2, 0.2, 2.8), cf * CFrame.new(0, 1.15, 0), C.rouge)
	for _, side in { -1, 1 } do
		thin(parent, Vector3.new(0.18, 0.9, 2.9), cf * CFrame.new(side * 1.15, 1.6, 0) * CFrame.Angles(0, 0, -side * 0.22), C.rouge)
		thin(parent, Vector3.new(2.3, 0.9, 0.18), cf * CFrame.new(0, 1.6, side * 1.45) * CFrame.Angles(side * 0.22, 0, 0), C.rougeSombre)
		thin(parent, Vector3.new(0.18, 0.18, 2.6), cf * CFrame.new(side * 0.8, 1.25, 2.4) * CFrame.Angles(0.1, 0, 0), C.bois, WOOD)
		thin(parent, Vector3.new(0.26, 0.26, 0.6), cf * CFrame.new(side * 0.8, 1.14, 3.5) * CFrame.Angles(0.1, 0, 0), C.fer)
		thin(parent, Vector3.new(0.2, 1.1, 0.2), cf * CFrame.new(side * 0.8, 0.55, 1.1), C.fer, METAL)
		thin(parent, Vector3.new(0.16, 0.16, 1.4), cf * CFrame.new(side * 0.34, 0.9, -1.6) * CFrame.Angles(-0.3, 0, 0), C.fer, METAL)
	end
	local wheel = cf * CFrame.new(0, 0.65, -2.1) * CFrame.Angles(0, 0, math.rad(90))
	Bloc.ghost(Bloc.cylinder(parent, 0.45, 1.3, wheel, C.fer))
	Bloc.ghost(Bloc.cylinder(parent, 0.55, 0.55, wheel, C.jaune, METAL))
	for i = 1, 3 do
		local at = cf * CFrame.new((i - 2) * 0.45, 1.65 + (i % 2) * 0.25, (i - 2) * 0.6) * CFrame.Angles(0, i, 0)
		Bloc.ghost(Bloc.facets(parent, "caillou", Vector3.new(1.6, 1, 1.4), at, C.paille, i))
	end
end

-- Citrouille à pans avec sa queue
function Decor.pumpkin(parent: Instance, cf: CFrame, size: number)
	Bloc.ghost(Bloc.taper(parent, size * 0.36, size, 1.3, cf * CFrame.new(0, size * 0.18, 0), C.orange, nil, 8))
	Bloc.ghost(Bloc.taper(parent, size * 0.38, size, 0.65, cf * CFrame.new(0, size * 0.55, 0), Palette.clair(C.orange, 0.12), nil, 8))
	local stem = cf * CFrame.new(0, size * 0.86, 0) * CFrame.Angles(0, 0, 0.3)
	Bloc.ghost(Bloc.taper(parent, size * 0.3, size * 0.2, 0.6, stem, C.boisSombre, WOOD, 6))
	local leaf = cf * CFrame.new(size * 0.24, size * 0.76, 0) * CFrame.Angles(0, 0.4, -0.2)
	thin(parent, Vector3.new(size * 0.4, size * 0.07, size * 0.28), leaf, C.feuille)
end

-- Boîte aux lettres sur son poteau, ouverture vers -Z
function Decor.mailbox(parent: Instance, cf: CFrame)
	Bloc.box(parent, Vector3.new(0.45, 2.8, 0.45), cf * CFrame.new(0, 1.4, 0), C.boisSombre, WOOD)
	Bloc.part(parent, Vector3.new(1.2, 0.8, 1.9), cf * CFrame.new(0, 3.2, 0), C.rouge)
	Bloc.ghost(Bloc.cylinder(parent, 1.9, 1.2, cf * CFrame.new(0, 3.6, 0) * CFrame.Angles(math.rad(90), 0, 0), C.rouge))
	thin(parent, Vector3.new(0.95, 0.95, 0.08), cf * CFrame.new(0, 3.35, -0.98), C.creme)
	thin(parent, Vector3.new(0.2, 0.2, 0.14), cf * CFrame.new(0, 3.5, -1.05), C.jaune, METAL)
	thin(parent, Vector3.new(0.12, 1.1, 0.14), cf * CFrame.new(0.68, 3.8, 0.3), C.fer, METAL)
	thin(parent, Vector3.new(0.12, 0.45, 0.6), cf * CFrame.new(0.68, 4.2, 0.6), C.jaune)
end

-- Cadre de planches autour d'une parcelle, piquets d'angle pointus. cf : au sol, au centre.
function Decor.fieldBorder(parent: Instance, cf: CFrame, width: number)
	local half = width / 2 + 0.3
	for turn = 0, 3 do
		local side = cf * CFrame.Angles(0, turn * math.pi / 2, 0)
		thin(parent, Vector3.new(half * 2, 0.55, 0.45), side * CFrame.new(0, 0.3, half), C.bois, WOOD)
		thin(parent, Vector3.new(half * 2, 0.14, 0.56), side * CFrame.new(0, 0.62, half), C.boisClair, WOOD)
		-- Poteau d'angle à pointe, piquet au milieu de chaque côté
		Bloc.ghost(Bloc.box(parent, Vector3.new(0.75, 1.6, 0.75), side * CFrame.new(half, 0.8, half), C.boisClair, WOOD, { arete = 0.1 }))
		Bloc.ghost(Bloc.taper(parent, 0.45, 1.06, 0, side * CFrame.new(half, 1.82, half), C.bois, WOOD, 4))
		Bloc.ghost(Bloc.box(parent, Vector3.new(0.4, 1.2, 0.6), side * CFrame.new(0, 0.6, half), C.boisClair, WOOD))
		for _, i in { -1, 1 } do
			thin(parent, Vector3.new(0.18, 0.18, 0.08), side * CFrame.new(i * half / 2, 0.3, half + 0.24), C.fer, METAL)
		end
	end
end

-- Souche avec ses cernes et ses racines. position : au sol
function Decor.stump(parent: Instance, position: Vector3, random: Random)
	local base = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	Bloc.ghost(Bloc.cylinder(parent, 1.3, 2.2, base * CFrame.new(0, 0.65, 0), C.tronc, WOOD))
	for i, diameter in { 1.8, 0.9 } do
		local ring = base * CFrame.new(0, 1.3 + i * 0.015, 0)
		Bloc.ghost(Bloc.cylinder(parent, 0.04, diameter, ring, if i == 1 then CUT_WOOD else C.boisClair, WOOD))
	end
	for i = 0, 3 do
		local root = base * CFrame.Angles(0, i * 1.6, 0) * CFrame.new(0, 0.22, -1.4) * CFrame.Angles(math.rad(-96), 0, 0)
		Decor.blade(parent, 0.65, 1.3, 0.45, root, C.tronc)
	end
end

-- Tronc couché, moussu
function Decor.log(parent: Instance, position: Vector3, random: Random)
	local cf = CFrame.new(position + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	Bloc.ghost(Bloc.cylinder(parent, 5, 1.3, cf * CFrame.Angles(0, 0, math.rad(90)), C.tronc, WOOD))
	for _, side in { -1, 1 } do
		local cut = cf * CFrame.new(side * 2.52, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		Bloc.ghost(Bloc.cylinder(parent, 0.04, 1.1, cut, CUT_WOOD, WOOD))
	end
	thin(parent, Vector3.new(0.35, 1.2, 0.35), cf * CFrame.new(1, 0.8, 0) * CFrame.Angles(0, 0, -0.5), C.tronc, WOOD)
	for i = -1, 1 do
		local moss = cf * CFrame.new(i * 1.5 - 0.4, 0.58, i * 0.15)
		Bloc.ghost(Bloc.facets(parent, "caillou", Vector3.new(1.4, 0.4, 0.9), moss, C.feuille, i + 1))
	end
end

return Decor
