-- Le réservoir et son forage. La capacité change la réserve : une cuve, deux, trois, un château d'eau de bois, un d'acier,
-- puis le grand château d'eau de pierre. Le forage change la machine qui puise : puits à treuil, éolienne de bois, éolienne
-- d'acier, pompe à balancier, derrick. Toutes les réserves reçoivent l'eau au même endroit (ARRIVEE) et la rendent au
-- même endroit (SORTIE), pour que n'importe quelle machine et n'importe quel tuyau s'y raccordent.
-- base : au sol, au centre du réservoir, la façade vers -Z. +X regarde l'allée.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Reservoir = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT
local DEBOUT = CFrame.identity

local Z = 2.5 -- l'axe de la réserve et de ses tuyaux
local ARRIVEE = V(-9, 0.95, Z) -- la bride où la machine de forage livre l'eau, l'axe le long de X
local SORTIE = V(8.8, 1.35, Z) -- celle d'où part le réseau
local FORAGE = CF(-14.4, 0, Z) -- le milieu de la machine

local TUYAU = C.bleuClair
local BRIDE = clair(C.acier, 0.1)
local TOUT = { "bois", "pierre", "metal", "terre", "toit", "mur" }
local DEMI = { "pierre", "metal", "terre", "toit", "mur" } -- garde les veines du bois

Reservoir.SORTIE = SORTIE

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

----------------------------------------------------------------------------------------------------
-- Plomberie

-- Deux brides boulonnées l'une contre l'autre. axe : couche le disque (COUCHE le long de X, DEVANT de Z, DEBOUT de Y)
local function bride(m: any, at: Vector3, axe: CFrame, diameter: number)
	for i, s in { -1, 1 } do
		m.lisse:cylindre(0.17, diameter * 1.62, CF(at) * axe * CF(0, s * 0.11, 0), if i == 1 then BRIDE else sombre(BRIDE, 0.08), 10, { uni = true })
	end
	for i = 0, 4 do
		m.lisse:cylindre(0.56, 0.2, CF(at) * axe * tourne(0, i * 72, 0) * CF(diameter * 0.66, 0, 0), C.fer, 5, { uni = true })
	end
end

-- Tuyau coudé ; joints : numéros des points où poser un collier
local function tuyau(m: any, points: { Vector3 }, diameter: number, color: Color3?)
	m.lisse:tube(points, diameter, color or TUYAU, { rayon = diameter * 0.95, segments = 3, pans = 8, uni = true })
end

-- Vanne à volant rouge sur un tuyau couché le long de X
local function vanne(m: any, at: Vector3, diameter: number, wheel: number?, color: Color3?)
	m.lisse:cylindre(diameter * 1.5, diameter * 1.42, CF(at) * COUCHE, color or C.turquoise, 9, { uni = true })
	m.lisse:tour({ { diameter * 0.62, 0 }, { diameter * 0.52, diameter * 0.95 }, { diameter * 0.7, diameter * 0.95 }, { diameter * 0.7, diameter * 1.15 }, { 0, diameter * 1.15 } }, CF(at), color or C.turquoise, { pans = 8, uni = true })
	m.lisse:cylindre(diameter * 0.9, 0.2, CF(at) * CF(0, diameter * 1.5, 0), C.acier, 5, { uni = true })
	Annexes.volant(m.lisse, CF(at) * CF(0, diameter * 1.95, 0), wheel or 0.8, C.rouge)
end

-- Manomètre rond, sur un petit col. cf : au pied du col, le cadran vers -Z
local function manometre(m: any, cf: CFrame, size: number)
	m.lisse:cylindre(size * 0.9, size * 0.24, cf * CF(0, size * 0.4, 0), C.jaune, 6, { uni = true })
	local dial = cf * CF(0, size * 1.25, 0)
	m.lisse:cylindre(size * 0.36, size * 1.3, dial * DEVANT, C.jaune, 12, { uni = true })
	m.lisse:cylindre(size * 0.4, size * 1.06, dial * DEVANT, C.creme, 12, { uni = true })
	for i = -2, 2 do
		m.lisse:pave(V(0.06, 0.16, 0.05) * size, dial * CF(0, 0, -size * 0.21) * tourne(0, 0, i * 48) * CF(0, size * 0.4, 0), C.encre, { uni = true })
	end
	m.lisse:pave(V(0.09, 0.5, 0.06) * size, dial * CF(0, 0, -size * 0.23) * tourne(0, 0, -38) * CF(0, size * 0.16, 0), C.rouge, { uni = true })
end

-- Goutte d'eau en relief. cf : son milieu, face vers -Z
local function goutte(m: any, cf: CFrame, size: number, color: Color3?)
	local points = { P(0, 1), P(-0.3, 0.46), P(-0.56, 0.02), P(-0.62, -0.36), P(-0.42, -0.74), P(0, -0.9), P(0.42, -0.74), P(0.62, -0.36), P(0.56, 0.02), P(0.3, 0.46) }
	for i, point in points do
		points[i] = point * size * 0.5
	end
	m.lisse:contour(points, 0.14, cf, color or C.bleu, { arete = 0.05, uni = true })
	m.lisse:losange(V(size * 0.13, size * 0.3, 0.12), cf * CF(size * 0.15, -size * 0.14, -0.07) * tourne(0, 0, -16), C.creme, { uni = true })
end

-- Plaque de bois à la goutte d'eau
local function plaque(m: any, cf: CFrame, size: number)
	m.lisse:pave(V(size * 1.34, size * 1.34, 0.2), cf, C.boisSombre, { arete = 0.06, uni = true })
	m.lisse:pave(V(size * 1.14, size * 1.14, 0.1), cf * CF(0, 0, -0.12), C.creme, { uni = true })
	goutte(m, cf * CF(0, 0, -0.2), size)
end

-- Jauge à flotteur : une règle graduée et son repère rouge. cf : au pied de la règle, sur la cuve ; level : 0 à 1
local function jauge(m: any, cf: CFrame, height: number, level: number)
	m.lisse:pave(V(0.62, height, 0.14), cf * CF(0, height / 2, -0.1), C.creme, { arete = 0.05, uni = true })
	local n = math.round(height / 0.7)
	for i = 0, n do
		m.lisse:pave(V(if i % 2 == 0 then 0.42 else 0.26, 0.08, 0.05), cf * CF(0.06, 0.2 + i * (height - 0.4) / n, -0.19), C.encre, { uni = true })
	end
	m.lisse:contour({ P(-0.42, 0.2), P(-0.42, -0.2), P(0.1, 0) }, 0.14, cf * CF(-0.24, height * level, -0.24), C.rouge, { uni = true })
	m.lisse:tube({ cf * V(-0.6, 0, -0.1), cf * V(-0.6, height + 0.2, -0.1), cf * V(0, height + 0.5, 0.1) }, 0.07, C.fer, { pans = 3, uni = true })
end

-- Dalle de pierre à pans sous une réserve
local function dalle(m: any, radius: number, sides: number)
	m.lisse:tour({ { radius, 0 }, { radius - 0.1, 0.42 }, { radius - 0.35, 0.5 }, { 0, 0.5 } }, CF(0, 0, Z), clair(C.pierre, 0.05), { pans = sides, force = 0.6 })
end

----------------------------------------------------------------------------------------------------
-- La cuve : tonneau de bois bleu cerclé, dans son berceau

local objets: { [string]: (any) -> () } = {}

local CUVE = { rayon = 2.75, haut = 7 } -- hauteur du sol au couvercle

function objets.cuve(m)
	local r = CUVE.rayon
	-- Berceau : deux semelles, quatre poteaux et leurs traverses
	for _, x in { -1.5, 1.5 } do
		m.lisse:pave(V(0.8, 0.6, 5.4), CF(x, 0.3, 0), C.boisSombre, { arete = 0.08, uni = true })
	end
	for i = -2, 2 do
		m.lisse:pave(V(5.2, 0.24, 0.92), CF(0, 0.72, i * 1), choix({ C.bois, C.boisClair, clair(C.bois, 0.08) }, i + 2), { uni = true })
	end
	-- Fût bombé et ses douves
	local shape = { { r - 0.3, 0.84 }, { r - 0.04, 2.2 }, { r + 0.05, 3.7 }, { r - 0.04, 5.2 }, { r - 0.3, 6.5 } }
	m.lisse:tour(shape, CFrame.identity, C.bleu, { pans = 16, ouvert = true, force = 0.45 })
	for i = 0, 15 do
		local turn = tourne(0, i * 22.5, 0)
		for k = 1, 4 do
			local a, b = shape[k], shape[k + 1]
			m.lisse:tube({ turn * V(0, a[2], -a[1] - 0.005), turn * V(0, b[2], -b[1] - 0.005) }, 0.09, sombre(C.bleu, 0.3), { pans = 3, uni = true, ouvert = true })
		end
	end
	for i, y in { 1.2, 2.7, 4.7, 6.2 } do
		m.lisse:anneau(r - (if i == 1 or i == 4 then 0.19 else -0.01), 0.24, CF(0, y, 0), BRIDE, 16, 4, { uni = true })
		m.lisse:pave(V(0.5, 0.4, 0.34), tourne(0, 118 + i * 24, 0) * CF(0, y, -r - 0.02), C.fer, { arete = 0.06, uni = true })
	end
	-- Couvercle en planches, trappe et bouchon jaune
	m.lisse:tour({ { r - 0.14, 6.45 }, { r - 0.14, 6.75 }, { 0, 6.95 } }, CFrame.identity, C.bleuClair, { pans = 16, uni = true })
	for _, x in { -0.9, 0.9 } do
		m.lisse:pave(V(0.26, 0.18, 4.5), CF(x, 6.93, 0), C.boisClair, { uni = true })
	end
	m.lisse:cylindre(0.34, 1.25, CF(0, 7.06, 0), BRIDE, 10, { uni = true })
	m.lisse:tour({ { 0.44, 7.2 }, { 0.5, 7.45 }, { 0.3, 7.6 }, { 0, 7.62 } }, CFrame.identity, C.jaune, { pans = 8, uni = true })
	-- Plaque à la goutte, tube de niveau
	plaque(m, CF(0, 4.35, -r - 0.12), 1.35)
	local level = tourne(0, 52, 0) * CF(0, 0, -r - 0.16)
	m.lisse:cylindre(3.4, 0.26, level * CF(0, 3.7, 0), C.creme, 6, { uni = true })
	m.lisse:cylindre(2.3, 0.28, level * CF(0, 3.18, 0), C.eau, 6, { uni = true })
	for _, y in { 1.95, 5.45 } do
		m.lisse:pave(V(0.42, 0.34, 0.5), level * CF(0, y, 0.1), C.jaune, { arete = 0.06, uni = true })
	end
	-- Robinet à volant, au-dessus d'un baquet
	m.lisse:cylindre(0.2, 1, CF(0, 1.9, -r - 0.02) * DEVANT, BRIDE, 8, { uni = true })
	m.lisse:tube({ V(0, 1.9, -r), V(0, 1.9, -r - 0.95), V(0, 1.35, -r - 1.05) }, 0.42, C.jaune, { rayon = 0.4, segments = 2, pans = 7, uni = true })
	Annexes.volant(m.lisse, CF(0, 2.45, -r - 0.5), 0.42, C.rouge)
	m.lisse:cylindre(0.4, 0.14, CF(0, 2.2, -r - 0.5), C.acier, 5, { uni = true })
end

-- Baquet sous le robinet, pour remplir les seaux
local function baquet(m: any, cf: CFrame)
	m.lisse:tour({ { 0.85, 0 }, { 1.05, 1 }, { 0.92, 1 }, { 0.88, 0.8, C.eau }, { 0, 0.8 } }, cf, C.boisClair, { pans = 10, force = 0.4 })
	for _, y in { 0.28, 0.76 } do
		m.lisse:anneau(0.92 + y * 0.18, 0.12, cf * CF(0, y, 0), C.fer, 10, 3, { uni = true })
	end
end

-- Sous une seule cuve : la dalle, et la sortie d'eau au bas de son flanc
function objets.socle1(m)
	dalle(m, 4.3, 12)
	tuyau(m, { V(CUVE.rayon - 0.4, SORTIE.Y, Z), SORTIE }, 0.8)
	bride(m, V(CUVE.rayon + 0.5, SORTIE.Y, Z), COUCHE, 0.8)
	vanne(m, V(5.6, SORTIE.Y, Z), 0.8, 0.72)
	bride(m, SORTIE, COUCHE, 0.8)
	m.lisse:pave(V(0.5, 1, 1.3), CF(7.4, 0.5, Z), C.pierre, { arete = 0.1 })
	baquet(m, CF(0, 0.5, Z - CUVE.rayon - 1.05))
end

-- Sous deux cuves : la dalle, et le collecteur devant elles
function objets.socle2(m)
	m.lisse:pave(V(13.2, 0.5, 7.4), CF(0, 0.25, Z), clair(C.pierre, 0.05), { arete = 0.14, force = 0.6 })
	local z = Z - 3.1
	for _, x in { -3.1, 3.1 } do
		m.lisse:tube({ V(x, SORTIE.Y, Z - 2.4), V(x, SORTIE.Y, z) }, 0.6, TUYAU, { pans = 8, uni = true })
	end
	tuyau(m, { V(-3.1, SORTIE.Y, z), V(6.9, SORTIE.Y, z), V(6.9, SORTIE.Y, Z), SORTIE }, 0.8)
	m.lisse:boule(V(1, 1, 1), CF(-3.1, SORTIE.Y, z), TUYAU, "boule", { finesse = 0 })
	bride(m, V(-1.5, SORTIE.Y, z), COUCHE, 0.8)
	vanne(m, V(0, SORTIE.Y, z), 0.8, 0.72)
	bride(m, V(1.5, SORTIE.Y, z), COUCHE, 0.8)
	bride(m, SORTIE, COUCHE, 0.8)
	manometre(m, CF(5.3, SORTIE.Y + 0.3, z), 0.75)
	-- L'eau du forage passe derrière, et tombe dans les deux cuves
	local back = Z + 3.35
	tuyau(m, { ARRIVEE, V(-6.9, ARRIVEE.Y, Z), V(-6.9, ARRIVEE.Y, back), V(-6.9, 8.4, back), V(3.1, 8.4, back), V(3.1, 8.4, Z), V(3.1, 7.5, Z) }, 0.7)
	tuyau(m, { V(-3.1, 8.4, back), V(-3.1, 8.4, Z), V(-3.1, 7.5, Z) }, 0.6)
	bride(m, V(-6.9, 4, back), DEBOUT, 0.7)
	for _, x in { -6.9, 0 } do
		m.lisse:pave(V(0.4, if x == 0 then 8 else 7.4, 0.4), CF(x + (if x == 0 then 0 else 0.75), 4, back + 0.1), C.boisSombre, { uni = true })
	end
	m.lisse:pave(V(1.2, 0.3, 0.3), CF(-6.5, 7.6, back + 0.1), C.boisSombre, { uni = true })
end

-- Trois cuves : la troisième en haut, sur une estrade de charpente
function objets.socle3(m)
	m.lisse:pave(V(13.2, 0.5, 7.4), CF(0, 0.25, Z), clair(C.pierre, 0.05), { arete = 0.14, force = 0.6 })
	local z = Z - 3.1
	for _, x in { -3.1, 3.1 } do
		m.lisse:tube({ V(x, SORTIE.Y, Z - 2.4), V(x, SORTIE.Y, z) }, 0.6, TUYAU, { pans = 8, uni = true })
	end
	tuyau(m, { V(-3.1, SORTIE.Y, z), V(6.9, SORTIE.Y, z), V(6.9, SORTIE.Y, Z), SORTIE }, 0.8)
	m.lisse:boule(V(1, 1, 1), CF(-3.1, SORTIE.Y, z), TUYAU, "boule", { finesse = 0 })
	bride(m, V(-1.5, SORTIE.Y, z), COUCHE, 0.8)
	vanne(m, V(1.5, SORTIE.Y, z), 0.8, 0.72)
	bride(m, SORTIE, COUCHE, 0.8)
	manometre(m, CF(5.3, SORTIE.Y + 0.3, z), 0.75)
	-- Charpente : poteaux aux quatre coins, sablières, plancher et garde-corps
	local deck = 8.2
	for _, x in { -6.1, 6.1 } do
		for _, dz in { -3.2, 3.2 } do
			m.bois:pave(V(0.6, deck, 0.6), CF(x, deck / 2, Z + dz), C.boisSombre, { axe = 2, arete = 0.08, force = 0.4 })
			m.bois:tube({ V(x, deck - 2.4, Z + dz), V(x - math.sign(x) * 2.2, deck - 0.3, Z + dz) }, 0.36, C.boisSombre, { pans = 4, uni = true })
		end
		m.bois:tube({ V(x, 0.8, Z - 3.1), V(x, deck - 0.6, Z + 3.1) }, 0.34, C.bois, { pans = 4, uni = true })
	end
	for _, dz in { -3.2, 0, 3.2 } do
		m.bois:pave(V(13, 0.6, 0.55), CF(0, deck - 0.1, Z + dz), C.boisSombre, { axe = 1, arete = 0.08, uni = true })
	end
	for i = 0, 9 do
		m.bois:pave(V(1.24, 0.26, 7.6), CF(-5.85 + i * 1.3, deck + 0.32, Z), choix({ C.bois, C.boisClair, clair(C.bois, 0.08) }, i), { uni = true })
	end
	for _, s in { -1, 1 } do
		Batir.gardeCorps({ bois = m.bois, lisse = m.lisse }, V(-6.4, deck + 0.45, Z + s * 3.6), V(if s < 0 then 3.8 else 6.4, deck + 0.45, Z + s * 3.6), 1.7, C.boisClair)
		Batir.gardeCorps({ bois = m.bois, lisse = m.lisse }, V(s * 6.4, deck + 0.45, Z - 3.6), V(s * 6.4, deck + 0.45, Z + 3.6), 1.7, C.boisClair)
	end
	Annexes.echelle(m.bois, V(5.1, 0.1, Z - 5.4), V(5.1, deck + 1.9, Z - 3.75), 1.7, V(0, 0, -1), C.bois, 0.24)
	-- La cuve du haut nourrit celles du bas ; le forage la remplit
	for _, s in { -1, 1 } do
		tuyau(m, { V(s * 2.4, deck + 1.5, Z), V(s * 4.6, deck + 1.5, Z), V(s * 4.6, 7.3, Z) }, 0.55)
	end
	local back = Z + 3.35
	tuyau(m, { ARRIVEE, V(-7.2, ARRIVEE.Y, Z), V(-7.2, 16.9, Z), V(0, 16.9, Z), V(0, 16.1, Z) }, 0.7)
	bride(m, V(-7.2, 6, Z), DEBOUT, 0.7)
	bride(m, V(-7.2, 12, Z), DEBOUT, 0.7)
	m.lisse:pave(V(1.3, 0.3, 0.5), CF(-6.7, 5, Z), C.fer, { uni = true })
	for i = 0, 1 do
		Annexes.sac(m, CF(-5.2 + i * 1.6, 0.5, back + 0.9) * tourne(0, i * 40, 0), V(1.3, 1.4, 1.1), C.paille:Lerp(C.creme, 0.4), nil)
	end
end

-- L'eau du forage dans la première cuve
function objets.arrivee(m)
	tuyau(m, { ARRIVEE, V(-4.6, ARRIVEE.Y, Z), V(-4.6, 8.3, Z), V(0, 8.3, Z), V(0, 7.4, Z) }, 0.7)
	bride(m, V(-4.6, 4, Z), DEBOUT, 0.7)
	m.lisse:pave(V(2, 0.26, 0.4), CF(-3.7, 5.6, Z), C.fer, { uni = true })
	m.lisse:pave(V(1, 0.6, 1), CF(-6.4, 0.3, Z), C.pierre, { arete = 0.1 })
end

----------------------------------------------------------------------------------------------------
-- Les châteaux d'eau

-- L'arrivée du forage et la sortie du réseau rejoignent la colonne au pied du château
local function pied(m: any, radius: number)
	tuyau(m, { ARRIVEE, V(0, ARRIVEE.Y, Z) }, 0.8)
	bride(m, V(-radius - 0.7, ARRIVEE.Y, Z), COUCHE, 0.8)
	tuyau(m, { V(0, SORTIE.Y, Z), SORTIE }, 1.1)
	bride(m, V(radius + 0.7, SORTIE.Y, Z), COUCHE, 1.1)
	bride(m, SORTIE, COUCHE, 1.1)
end

-- De bois : quatre pieds croisillonnés, cuve à douves, toit de bardeaux et bec de remplissage
function objets.chateau4(m)
	local at = CF(0, 0, Z)
	local legs, r, high = 11.6, 5.3, 7.8
	dalle(m, 6.6, 12)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			m.lisse:pave(V(1.8, 1.2, 1.8), at * CF(x * 4.1, 0.9, z * 4.1), C.pierre, { arete = 0.14, haut = { 0.84, 0.84 } })
			m.bois:tube({ at * V(x * 4.1, 1.3, z * 4.1), at * V(x * 3.3, legs, z * 3.3) }, 1.1, C.boisSombre, { pans = 4, uni = true })
		end
	end
	for turn = 0, 3 do
		local side = at * tourne(0, turn * 90, 0)
		for i, y in { 4.4, 8 } do
			local half = 4.1 - 0.8 * (y - 1.3) / (legs - 1.3)
			m.bois:pave(V(half * 2 + 0.5, 0.5, 0.42), side * CF(0, y, -half), C.bois, { axe = 1, arete = 0.07, uni = true })
			for _, s in { -1, 1 } do
				local low = if i == 1 then 4.6 else 8.2
				local up = if i == 1 then 7.8 else legs - 0.2
				m.bois:tube({ side * V(s * (half - 0.2), low, -half - s * 0.12), side * V(-s * (half - 0.5), up, -half + 0.25 - s * 0.12) }, 0.32, C.boisClair, { pans = 4, uni = true })
			end
		end
	end
	-- Colonne d'eau et son caisson de vannes
	m.lisse:cylindre(legs, 1.2, at * CF(0, legs / 2, 0), TUYAU, 9, { uni = true })
	m.lisse:tour({ { 1.7, 0.5 }, { 1.55, 2.3 }, { 1.2, 2.6 }, { 0, 2.6 } }, at, C.turquoise, { pans = 8, uni = true })
	for _, y in { 5.6, 9.4 } do
		bride(m, at * V(0, y, 0), DEBOUT, 1.2)
	end
	pied(m, 4)
	-- Plancher sur ses corbeaux
	m.bois:tour({ { r + 1, legs }, { r + 1.1, legs + 0.45 }, { 0, legs + 0.5 } }, at, C.boisClair, { pans = 12, uni = true })
	m.bois:tour({ { r + 1, 0 }, { 0, 0.02 } }, at * CF(0, legs + 0.02, 0) * tourne(180, 0, 0), C.boisSombre, { pans = 12, uni = true, ouvert = true })
	for i = -1, 1 do
		for _, way in { 0, 90 } do
			m.bois:pave(V(12.6, 0.6, 0.6), at * tourne(0, way, 0) * CF(0, legs - 0.28 - way * 0.004, i * 3.3), C.boisSombre, { axe = 1, arete = 0.08, uni = true })
		end
	end
	-- Cuve de douves cerclée
	local foot = legs + 0.5
	m.bois:tour({ { r, foot }, { r, foot + high } }, at, C.boisClair, { pans = 18, ouvert = true, force = 0.4 })
	for i = 0, 17 do
		m.bois:pave(V(0.16, high, 0.1), at * tourne(0, i * 20, 0) * CF(0, foot + high / 2, -r - 0.01), C.bois, { uni = true })
	end
	for i, y in { 0.5, 1.6, 3, 4.8, 7 } do
		m.lisse:anneau(r + 0.05, 0.24, at * CF(0, foot + y, 0), if i == 5 then C.jaune else BRIDE, 18, 4, { uni = true })
		m.lisse:pave(V(0.7, 0.42, 0.34), at * tourne(0, 70 + i * 34, 0) * CF(0, foot + y, -r - 0.12), C.fer, { arete = 0.06, uni = true })
	end
	Batir.fleche(m, r + 0.75, 4, 12, at * CF(0, foot + high, 0), C.rouge)
	-- Façade : plaque et jauge
	plaque(m, at * CF(0, foot + 4.1, -r - 0.14), 2.6)
	jauge(m, at * tourne(0, 42, 0) * CF(0, foot + 1.4, -r * math.cos(math.pi / 18) - 0.02), 5.4, 0.62)
	-- Bec de remplissage à contrepoids, levé devant
	local spout = at * CF(0, foot + 1, -r - 0.1)
	bride(m, spout * V(0, 0, -0.1), DEVANT, 0.9)
	tuyau(m, { spout * V(0, 0, 0), spout * V(0, 0, -1.4), spout * V(0, -3.8, -3.1) }, 0.85, C.fer)
	m.lisse:cylindre(1.3, 1.15, CFrame.lookAt(spout * V(0, -3.8, -3.1), spout * V(0, 0, -1.4)) * DEVANT, C.jaune, 8, { uni = true })
	m.lisse:tube({ spout * V(0.55, -2.9, -2.7), spout * V(1.95, 3, 0.3) }, 0.1, C.fer, { pans = 3, uni = true })
	Annexes.echelle(m.bois, at * V(5.7, 0.4, 3.4), at * V(5.7, foot + high + 0.3, 3.4), 1.5, V(1, 0, 0), C.bois, 0.24)
end

-- D'acier : six pieds et leurs tirants, cuve bleue à fond bombé, coursive et échelle à crinoline
function objets.chateau5(m)
	local at = CF(0, 0, Z)
	local top, r = 14.6, 5.9
	dalle(m, 7, 12)
	local leg = clair(C.acier, 0.12)
	local function spot(i: number, y: number): Vector3
		local radius = 5.5 - 0.7 * y / top
		return at * tourne(0, i * 60 + 30, 0) * V(0, y, -radius)
	end
	for i = 0, 5 do
		m.lisse:tour({ { 1, 0.4 }, { 0.8, 1.2 }, { 0, 1.2 } }, CF(spot(i, 0)), C.pierre, { pans = 8 })
		m.lisse:tube({ spot(i, 1), spot(i, top + 2) }, 0.62, leg, { pans = 6, uni = true })
		for k, y in { 5.2, 10 } do
			m.lisse:tube({ spot(i, y), spot(i + 1, y) }, 0.34, leg, { pans = 5, uni = true })
			local low = if k == 1 then 1.4 else 5.4
			m.lisse:tube({ spot(i, low), spot(i + 1, y - 0.2) }, 0.14, C.fer, { pans = 3, uni = true })
			m.lisse:tube({ spot(i + 1, low), spot(i, y - 0.2) }, 0.14, C.fer, { pans = 3, uni = true })
		end
		m.lisse:tube({ spot(i, 10.2), spot(i + 1, top) }, 0.14, C.fer, { pans = 3, uni = true })
		m.lisse:tube({ spot(i + 1, 10.2), spot(i, top) }, 0.14, C.fer, { pans = 3, uni = true })
	end
	m.lisse:cylindre(top, 1.5, at * CF(0, top / 2, 0), TUYAU, 10, { uni = true })
	m.lisse:tour({ { 1.9, 0.5 }, { 1.75, 2.6 }, { 1.4, 3 }, { 0, 3 } }, at, C.turquoise, { pans = 8, uni = true })
	Annexes.volant(m.lisse, at * CF(0, 2, -1.95) * DEVANT, 0.8, C.rouge)
	bride(m, at * V(0, 5.2, 0), DEBOUT, 1.5)
	bride(m, at * V(0, 10, 0), DEBOUT, 1.5)
	pied(m, 4.4)
	-- Cuve rivetée
	local wall = top + 2.4
	local high = 7.2
	m.lisse:tour({
		{ 0.8, top - 0.9, sombre(C.bleu, 0.16) },
		{ 3, top - 0.2, sombre(C.bleu, 0.08) },
		{ 4.9, top + 1, C.bleu },
		{ r, wall, C.bleu },
		{ r, wall + high * 0.34, C.creme },
		{ r, wall + high * 0.7, C.bleu },
		{ r, wall + high },
	}, at, C.bleu, { pans = 18, ouvert = true, uni = true })
	for _, y in { 0.05, high * 0.34, high * 0.7, high } do
		m.lisse:anneau(r + 0.03, 0.22, at * CF(0, wall + y, 0), sombre(C.bleu, 0.2), 18, 4, { uni = true })
	end
	for i = 0, 17 do
		local side = at * tourne(0, i * 20 + 10, 0) * CF(0, 0, -r * math.cos(math.pi / 18))
		for _, y in { 0.75, 1.7, high * 0.78, high * 0.92 } do
			m.lisse:losange(V(0.2, 0.2, 0.2), side * CF(0, wall + y, 0), BRIDE, { uni = true })
		end
		-- Vagues peintes sur le bandeau
		m.lisse:contour({ P(-1, 0), P(1, 0), P(1, 0.5), P(0.5, 1), P(0, 0.5), P(-0.5, 0.2), P(-1, 0.5) }, 0.06, side * CF(0, wall + high * 0.34 + 0.1, -0.01), C.bleuClair, { uni = true })
	end
	m.lisse:tour({ { r + 0.45, wall + high, sombre(C.bleu, 0.25) }, { r + 0.45, wall + high + 0.3, C.bleuClair }, { r * 0.62, wall + high + 1.9, C.bleu }, { r * 0.6, wall + high + 1.95, C.bleuClair }, { 0.9, wall + high + 3.3, C.creme }, { 0.9, wall + high + 3.9, C.creme }, { 0, wall + high + 4.3 } }, at, C.bleu, { pans = 18, uni = true, ouvert = true })
	m.lisse:tour({ { r + 0.45, 0 }, { 0, 0.02 } }, at * CF(0, wall + high - 0.01, 0) * tourne(180, 0, 0), sombre(C.bleu, 0.45), { pans = 18, uni = true, ouvert = true })
	m.lumiere:boule(V(0.9, 0.9, 0.9), at * CF(0, wall + high + 4.6, 0), C.lampe, "boule", { finesse = 0 })
	-- Coursive et son garde-corps
	local walk = wall - 0.1
	m.lisse:tour({ { r, walk }, { r + 1.7, walk }, { r + 1.7, walk + 0.24 }, { r, walk + 0.24 } }, at, C.fer, { pans = 18, boucle = true, uni = true })
	for i = 0, 17 do
		local post = at * tourne(0, i * 20, 0) * V(0, walk, -r - 1.6)
		m.lisse:tube({ post, post + V(0, 1.9, 0) }, 0.16, C.jaune, { pans = 4, uni = true })
	end
	for _, y in { 1, 1.9 } do
		m.lisse:anneau(r + 1.6, 0.17, at * CF(0, walk + y, 0), C.jaune, 18, 4, { uni = true })
	end
	plaque(m, at * CF(0, wall + high * 0.52, -r - 0.12), 2.7)
	jauge(m, at * tourne(0, 50, 0) * CF(0, wall + 0.4, -r * math.cos(math.pi / 18) - 0.02), 6, 0.72)
	Annexes.crinoline(m.lisse, at * V(6.6, 0.4, 3.4), walk + 1.6, V(1, 0, 0), C.fer)
end

-- De pierre : une tour ronde à contreforts, la grande cuve à balcon doré, son toit à lanternon
function objets.chateau6(m)
	local at = CF(0, 0, Z)
	local gold = C.jaune
	local top, r = 16, 7.3
	local sides = 12
	-- Tour : assises de deux teintes, cordons et chaînes d'angle
	m.lisse:tour({ { 7, 0 }, { 6.8, 0.8 }, { 6.3, 0.9 }, { 6.3, 1.4 }, { 5.7, 1.5 } }, at, clair(C.pierre, 0.04), { pans = sides, ouvert = true, force = 0.6 })
	m.lisse:tour({ { 5.5, 1.4, sombre(C.pierre, 0.06) }, { 5.3, 3.4, C.pierre }, { 4.8, 11, clair(C.pierre, 0.16) }, { 4.6, top - 2.4, C.pierre }, { 4.9, top - 1.4, clair(C.pierre, 0.2) }, { 6, top, clair(C.pierre, 0.3) }, { 6, top + 0.1 } }, at, C.pierre, { pans = sides, ouvert = true, force = 0.4 })
	for _, y in { 5.4, 10.8 } do
		m.lisse:anneau(5.32 - y * 0.05, 0.5, at * CF(0, y, 0), clair(C.pierre, 0.3), sides, 4, { uni = true })
	end
	local STONES = { clair(C.pierre, 0.2), sombre(C.pierre, 0.1), C.pierre:Lerp(C.creme, 0.4) }
	for i = 0, sides - 1 do
		local corner = at * tourne(0, i * 30 + 15, 0)
		for k = 0, 9 do
			local y = 2 + k * 1.16
			local out = 5.46 - 0.075 * y
			m.lisse:pave(V(if k % 2 == 0 then 1.15 else 0.75, 0.92, 0.5), corner * CF(0, y, -out + 0.1), choix(STONES, i + k), { arete = 0.08, uni = true })
		end
		-- Consoles sous la cuve
		m.lisse:contour({ P(0, 0), P(1.7, 1.9), P(1.7, 2.5), P(0, 2.5) }, 0.62, corner * CF(0, top - 2.6, -4.7) * tourne(0, 90, 0), clair(C.pierre, 0.3), { uni = true })
	end
	-- Porte, perron et fenêtres hautes
	local front = at * CF(0, 0, -5.3 * math.cos(math.pi / sides))
	m.lisse:pave(V(4.4, 0.5, 2.4), front * CF(0, 0.25, -1.3), clair(C.pierre, 0.1), { arete = 0.1, uni = true })
	m.lisse:pave(V(3.6, 1, 1.4), front * CF(0, 0.5, -0.8), clair(C.pierre, 0.16), { arete = 0.1, uni = true })
	Batir.porte(m, front * CF(0, 1, -0.1), 2.5, 3.9, { couleur = C.bleu, cintre = true, vitre = true })
	for _, s in { -1, 1 } do
		Batir.lanterne(m, front * CF(s * 2.1, 4.6, 0.12), 0.9)
	end
	for i = 0, 5 do
		local face = at * tourne(0, i * 60, 0)
		Batir.fenetre(m, face * CF(0, 8.4, -5.02 * math.cos(math.pi / sides)), 1.3, 2.6, { cintre = true })
		if i % 2 == 1 then
			Batir.fenetre(m, face * CF(0, 4, -5.32 * math.cos(math.pi / sides)), 1.3, 1.9, { cintre = true })
		end
	end
	goutte(m, front * CF(0, 12.6, 0.5), 2.2, C.bleuClair)
	-- L'eau entre d'un côté et ressort de l'autre, par deux grosses brides scellées dans la pierre
	tuyau(m, { ARRIVEE, V(-5, ARRIVEE.Y, Z) }, 0.8)
	tuyau(m, { V(5, SORTIE.Y, Z), SORTIE }, 1.1)
	bride(m, SORTIE, COUCHE, 1.1)
	for _, s in { -1, 1 } do
		m.lisse:pave(V(1.2, 2.3, 2.3), CF(s * 6.4, 1.15, Z), clair(C.pierre, 0.2), { arete = 0.14, uni = true })
	end
	vanne(m, V(7.8, SORTIE.Y, Z), 1.1, 0.95)
	-- Balcon doré
	m.lisse:tour({ { 6, top - 0.1 }, { r + 1.5, top - 0.1 }, { r + 1.6, top + 0.35 }, { 6, top + 0.4 } }, at, C.boisClair, { pans = 18, boucle = true, uni = true })
	for i = 0, 35 do
		local post = at * tourne(0, i * 10, 0) * V(0, top + 0.35, -r - 1.4)
		m.lisse:tube({ post, post + V(0, 1.8, 0) }, if i % 3 == 0 then 0.24 else 0.13, gold, { pans = 4, uni = true })
	end
	m.lisse:anneau(r + 1.4, 0.24, at * CF(0, top + 2.15, 0), gold, 18, 4, { uni = true })
	-- La grande cuve : panneaux bleus entre des montants dorés, bandeau de vagues
	local foot, high = top + 0.4, 8.6
	m.lisse:tour({ { r - 0.3, foot, C.bleu }, { r, foot + 0.5, C.bleu }, { r, foot + 5.4, C.creme }, { r, foot + 7.4, C.bleu }, { r, foot + high } }, at, C.bleu, { pans = 18, ouvert = true, force = 0.35 })
	for _, y in { 0.5, 5.4, 7.4, high } do
		m.lisse:anneau(r + 0.05, 0.34, at * CF(0, foot + y, 0), gold, 18, 4, { uni = true })
	end
	for i = 0, 17 do
		m.lisse:pave(V(0.42, high - 0.6, 0.3), at * tourne(0, i * 20, 0) * CF(0, foot + high / 2 + 0.2, -r - 0.05), sombre(C.bleu, 0.14), { arete = 0.05, uni = true })
		local side = at * tourne(0, i * 20 + 10, 0) * CF(0, 0, -r * math.cos(math.pi / 18))
		m.lisse:contour({ P(-1.1, 0), P(1.1, 0), P(1.1, 0.7), P(0.6, 1.4), P(0, 0.8), P(-0.5, 0.3), P(-1.1, 0.7) }, 0.08, side * CF(0, foot + 5.5, -0.01), C.bleuClair, { uni = true })
	end
	-- Emblème doré
	local crest = at * CF(0, foot + 3.4, -r - 0.1)
	m.lisse:cylindre(0.5, 4.3, crest * DEVANT, gold, 16, { uni = true })
	m.lisse:cylindre(0.56, 3.6, crest * DEVANT, C.creme, 16, { uni = true })
	goutte(m, crest * CF(0, 0.05, -0.34), 2.9)
	jauge(m, at * tourne(0, 50, 0) * CF(0, foot + 0.6, -r - 0.05), 6.6, 0.8)
	-- Toit à côtes dorées, lanternon et flèche
	local eave = foot + high
	m.lisse:tour({ { r + 0.7, eave, sombre(C.bleu, 0.25) }, { r + 0.7, eave + 0.4, C.bleuClair }, { r * 0.86, eave + 2.1, C.bleu }, { r * 0.58, eave + 3.5, C.bleuClair }, { 2, eave + 4.5, C.bleu }, { 1.9, eave + 4.6 } }, at, C.bleu, { pans = 18, uni = true, ouvert = true })
	m.lisse:tour({ { r + 0.7, 0 }, { 0, 0.02 } }, at * CF(0, eave - 0.01, 0) * tourne(180, 0, 0), sombre(C.bleu, 0.45), { pans = 18, uni = true, ouvert = true })
	for i = 0, 8 do
		local turn = at * tourne(0, i * 40, 0)
		m.lisse:tube({ turn * V(0, eave + 0.45, -r - 0.7), turn * V(0, eave + 2.16, -r * 0.86), turn * V(0, eave + 3.56, -r * 0.58), turn * V(0, eave + 4.6, -2) }, 0.26, gold, { pans = 4, uni = true })
	end
	m.lisse:tour({ { 2.2, eave + 4.4 }, { 2.2, eave + 4.8 }, { 1.7, eave + 4.9 } }, at, gold, { pans = 9, uni = true, ouvert = true })
	m.lumiere:cylindre(1.9, 2.5, at * CF(0, eave + 5.7, 0), C.lampe, 9, { uni = true })
	for i = 0, 8 do
		m.lisse:pave(V(0.26, 2, 0.26), at * tourne(0, i * 40, 0) * CF(0, eave + 5.7, -1.35), gold, { uni = true })
	end
	m.lisse:tour({ { 2, eave + 6.6, sombre(C.bleu, 0.25) }, { 2, eave + 6.8, C.bleuClair }, { 0.9, eave + 7.8, C.bleu }, { 0.2, eave + 8.9 }, { 0.16, eave + 9.6 }, { 0, eave + 9.6 } }, at, C.bleu, { pans = 9, uni = true })
	m.lisse:boule(V(0.9, 0.9, 0.9), at * CF(0, eave + 9.8, 0), gold, "boule", { finesse = 0 })
	goutte(m, at * CF(0, eave + 11, 0), 1.7, gold)
end

----------------------------------------------------------------------------------------------------
-- Les machines du forage. Repère : au milieu de la machine ; toutes livrent l'eau à la même bride, vers +X

local LIVRE = V(ARRIVEE.X - FORAGE.X, ARRIVEE.Y, 0)

-- Bout du tuyau de livraison et sa bride
local function livraison(m: any, from: Vector3)
	tuyau(m, { from, V(from.X + 0.9, LIVRE.Y, 0), LIVRE }, 0.8)
	bride(m, LIVRE, COUCHE, 0.8)
end

-- Pied de puits en pierre, l'eau au fond. radius : du rebord
local function margelle(m: any, radius: number, height: number)
	m.lisse:tour({ { radius, 0, sombre(C.pierre, 0.08) }, { radius - 0.04, height * 0.36, C.pierre }, { radius - 0.08, height * 0.7, clair(C.pierre, 0.12) }, { radius - 0.1, height }, { radius - 0.5, height, sombre(C.pierre, 0.3) }, { radius - 0.5, height - 0.8, C.eau }, { 0, height - 0.8 } }, CFrame.identity, C.pierre, { pans = 12, force = 0.4 })
	for k = 0, 2 do
		for i = 0, 5 do
			m.lisse:pave(V(0.86, height * 0.26, 0.24), tourne(0, i * 60 + k * 30 + 15, 0) * CF(0, height * (0.18 + k * 0.34), -radius * 0.966 + 0.02), choix({ clair(C.pierre, 0.22), sombre(C.pierre, 0.14), C.pierre:Lerp(C.creme, 0.35) }, i + k), { arete = 0.06, uni = true })
		end
	end
	for i = 0, 7 do
		m.lisse:pave(V(radius * 0.76, 0.34, 0.8), tourne(0, i * 45, 0) * CF(0, height + 0.12, -radius + 0.3), choix({ clair(C.pierre, 0.14), clair(C.pierre, 0.05) }, i), { arete = 0.09, uni = true })
	end
end

-- 1. Puits à treuil, sous son petit toit
function objets.puits(m)
	margelle(m, 2.1, 2.3)
	for _, x in { -1.95, 1.95 } do
		m.bois:pave(V(0.46, 6.8, 0.46), CF(x, 3.4, 0), C.boisSombre, { axe = 2, arete = 0.08, force = 0.4 })
		for _, s in { -1, 1 } do
			m.bois:tube({ V(x, 4.4, 0), V(x, 6.1, s * 1.3) }, 0.26, C.boisSombre, { pans = 4, uni = true })
		end
	end
	m.bois:pave(V(4.8, 0.36, 0.36), CF(0, 5.5, 0), C.bois, { uni = true })
	Batir.toit(m, 5.4, { { 0, 1.7 }, { 2.4, 0 } }, CF(0, 5.4, 0), C.toitClair, { rangs = 3, large = 1.2, rive = 0.4, rives = C.boisClair })
	-- Pompe de fonte à côté, qui envoie l'eau vers la réserve
	m.lisse:pave(V(1.7, 0.4, 1.7), CF(3.1, 0.2, 0), clair(C.pierre, 0.05), { arete = 0.08 })
	m.lisse:tour({ { 0.55, 0.4 }, { 0.42, 0.6 }, { 0.42, 1.9 }, { 0.58, 2 }, { 0.58, 2.25 }, { 0.2, 2.5 }, { 0, 2.5 } }, CF(3.1, 0, 0), C.turquoise, { pans = 9, uni = true })
	m.lisse:tube({ V(1.6, 2.9, 0), V(3.1, 2.9, 0), V(3.1, 2.2, 0) }, 0.3, C.turquoise, { rayon = 0.3, segments = 2, pans = 6, uni = true })
	livraison(m, V(3.3, LIVRE.Y, 0))
	-- Seau plein sur la margelle
	m.lisse:tour({ { 0.42, 0 }, { 0.56, 0.85 }, { 0.48, 0.85 }, { 0.46, 0.68, C.eau }, { 0, 0.68 } }, CF(-0.7, 2.6, -1.7), C.boisClair, { pans = 9, uni = true })
	m.lisse:anneau(0.54, 0.09, CF(-0.7, 3.2, -1.7), C.fer, 9, 3, { uni = true })
end

-- Son treuil : rouleau, corde et manivelle, le long de Z
function objets.treuil(m)
	m.lisse:cylindre(3.4, 0.62, DEVANT, C.boisClair, 8, { uni = true })
	for i = -2, 2 do
		m.lisse:anneau(0.36, 0.16, CF(0, 0, i * 0.2) * DEVANT, C.paille, 8, 4, { uni = true })
	end
	m.lisse:tube({ V(0, 0, 1.6), V(0, 0, 2.5), V(0, 0.85, 2.5), V(0, 0.85, 3.2) }, 0.2, C.fer, { pans = 5, uni = true })
	m.lisse:cylindre(0.7, 0.32, CF(0, 0.85, 3) * DEVANT, C.rouge, 6, { uni = true })
end

-- Pylône à quatre pieds. foot, head : demi-largeur en bas et en haut ; levels : nombre d'étages croisillonnés
local function pylone(couche: any, foot: number, head: number, height: number, levels: number, thick: number, color: Color3, brace: Color3)
	local function half(y: number): number
		return foot + (head - foot) * y / height
	end
	for turn = 0, 3 do
		local side = tourne(0, turn * 90, 0)
		couche:tube({ side * V(-foot, 0.3, -foot), side * V(-head, height, -head) }, thick, color, { pans = 4, uni = true })
		for i = 0, levels - 1 do
			local y0, y1 = 0.6 + i * (height - 0.6) / levels, 0.6 + (i + 1) * (height - 0.6) / levels
			local a, b = half(y0), half(y1)
			couche:tube({ side * V(-b, y1, -b), side * V(b, y1, -b) }, thick * 0.72, color, { pans = 4, uni = true, ouvert = true })
			couche:tube({ side * V(-a, y0, -a), side * V(b, y1, -b) }, thick * 0.5, brace, { pans = 3, uni = true, ouvert = true })
			couche:tube({ side * V(a, y0, -a), side * V(-b, y1, -b) }, thick * 0.5, brace, { pans = 3, uni = true, ouvert = true })
		end
	end
end

local function plots(m: any, foot: number, size: number)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			m.lisse:pave(V(size, 0.7, size), CF(x * foot, 0.35, z * foot), C.pierre, { arete = 0.1, haut = { 0.86, 0.86 } })
		end
	end
end

-- Pompe au pied d'une éolienne : la tige du rotor y descend
local function pompe(m: any, height: number, rod: Color3)
	m.lisse:pave(V(2, 0.5, 2), CF(0, 0.25, 0), clair(C.pierre, 0.06), { arete = 0.09 })
	m.lisse:tour({ { 0.7, 0.5 }, { 0.56, 0.8 }, { 0.56, 2 }, { 0.78, 2.1 }, { 0.78, 2.4 }, { 0.3, 2.8 }, { 0, 2.8 } }, CFrame.identity, C.turquoise, { pans = 9, uni = true })
	m.lisse:cylindre(height - 2.6, 0.22, CF(0, 2.6 + (height - 2.6) / 2, 0), rod, 5, { uni = true })
	livraison(m, V(0.4, LIVRE.Y, 0))
	vanne(m, V(2.7, LIVRE.Y, 0), 0.8, 0.6)
end

-- 2. Éolienne de bois. Le rotor est à part : il tourne
local BOIS = { foot = 2.6, head = 1, height = 10.4 }
function objets.moulinBois(m)
	plots(m, BOIS.foot, 1.3)
	pylone(m.bois, BOIS.foot, BOIS.head, BOIS.height, 3, 0.5, C.boisSombre, C.boisClair)
	pompe(m, BOIS.height, C.boisClair)
	m.bois:pave(V(3.4, 0.3, 3.4), CF(0, BOIS.height, 0), C.boisClair, { uni = true })
	-- Tête et gouvernail
	local head = CF(0, BOIS.height + 1.3, 0)
	m.bois:cylindre(0.9, 0.8, CF(0, BOIS.height + 0.4, 0), C.fer, 8, { uni = true }) -- pivot de la tête
	m.bois:pave(V(1.2, 1.2, 2.6), head, C.bois, { arete = 0.1, uni = true })
	m.bois:cylindre(1.3, 0.5, head * CF(0, 0, -1.6) * DEVANT, C.fer, 7, { uni = true })
	m.bois:pave(V(0.26, 0.26, 4.4), head * CF(0, 0, 3.2), C.boisSombre, { uni = true })
	m.lisse:contour({ P(0, -0.3), P(2.4, -1.2), P(2.9, 0), P(2.4, 1.2), P(0, 0.3) }, 0.16, head * CF(0, 0, 3.8) * tourne(0, -90, 0), C.rouge, { uni = true })
	Annexes.echelle(m.bois, V(-1.1, 0.3, 2.9), V(-0.9, BOIS.height, 1.3), 1.1, V(0, 0, 1), C.bois, 0.18)
end

function objets.rotorBois(m)
	m.lisse:cylindre(0.9, 1.1, DEVANT, C.boisSombre, 8, { uni = true })
	m.lisse:boule(V(0.8, 0.8, 0.8), CF(0, 0, -0.5), C.jaune, "boule", { finesse = 0 })
	for i = 0, 5 do
		local arm = tourne(0, 0, i * 60)
		m.lisse:pave(V(0.24, 3.7, 0.2), arm * CF(0, 1.9, 0), C.boisSombre, { uni = true })
		m.lisse:contour({ P(-0.3, 0.9), P(0.3, 0.9), P(0.85, 3.8), P(-0.85, 3.8) }, 0.12, arm * CF(0, 0, -0.08) * tourne(0, 24, 0), if i % 2 == 0 then C.boisClair else C.creme, { uni = true })
	end
end

-- 3. Éolienne d'acier : plus haute, quinze pales
local ACIER = { foot = 3, head = 0.8, height = 15 }
function objets.moulinAcier(m)
	plots(m, ACIER.foot, 1.5)
	pylone(m.lisse, ACIER.foot, ACIER.head, ACIER.height, 4, 0.4, clair(C.acier, 0.15), C.acier)
	pompe(m, ACIER.height, C.acier)
	-- Plate-forme et garde-corps
	local deck = ACIER.height - 1.2
	m.lisse:tour({ { 2.1, deck }, { 2.1, deck + 0.2 }, { 0, deck + 0.2 } }, CFrame.identity, C.fer, { pans = 8, uni = true })
	for i = 0, 7 do
		local post = tourne(0, i * 45 + 22.5, 0) * V(0, deck + 0.2, -2)
		m.lisse:tube({ post, post + V(0, 1.2, 0) }, 0.12, C.jaune, { pans = 3, uni = true })
	end
	m.lisse:anneau(2, 0.14, tourne(0, 22.5, 0) * CF(0, deck + 1.4, 0), C.jaune, 8, 4, { uni = true })
	-- Carter et gouvernail à la goutte
	local head = CF(0, ACIER.height + 1, 0)
	m.lisse:cylindre(1, 0.9, CF(0, ACIER.height, 0), C.fer, 8, { uni = true }) -- pivot de la tête
	m.lisse:pave(V(1.3, 1.4, 2.4), head, C.turquoise, { arete = 0.24, uni = true })
	m.lisse:cylindre(1, 0.5, head * CF(0, 0, -1.5) * DEVANT, C.fer, 7, { uni = true })
	m.lisse:tube({ head * V(0, 0.2, 1), head * V(0, 0.2, 5.4) }, 0.24, C.acier, { pans = 5, uni = true })
	local tail = head * CF(0, 0.2, 3.6) * tourne(0, -90, 0)
	m.lisse:contour({ P(0, -0.5), P(3, -1.6), P(3.6, -1.1), P(3.6, 1.1), P(3, 1.6), P(0, 0.5) }, 0.16, tail, C.creme, { arete = 0.05, uni = true })
	for _, s in { -1, 1 } do
		goutte(m, tail * CF(2.3, 0, s * -0.12) * tourne(0, if s > 0 then 0 else 180, 0), 1.7)
	end
	Annexes.echelle(m.lisse, V(0, 0.3, 3.3), V(0, deck, 1.2), 1, V(0, 0, 1), C.fer, 0.14)
end

function objets.rotorAcier(m)
	m.lisse:cylindre(0.8, 1.2, DEVANT, C.rouge, 9, { uni = true })
	m.lisse:boule(V(0.8, 0.8, 0.8), CF(0, 0, -0.45), C.jaune, "boule", { finesse = 0 })
	m.lisse:anneau(2.5, 0.14, DEVANT, C.fer, 15, 3, { uni = true })
	m.lisse:anneau(4, 0.14, DEVANT, C.fer, 15, 3, { uni = true })
	for i = 0, 14 do
		local arm = tourne(0, 0, i * 24)
		m.lisse:contour({ P(-0.26, 1), P(0.26, 1), P(0.66, 3.5), P(-0.66, 3.5) }, 0.08, arm * CF(0, 0, -0.06) * tourne(0, 28, 0), C.creme, { uni = true })
		m.lisse:contour({ P(-0.66, 3.5), P(0.66, 3.5), P(0.84, 4.5), P(-0.84, 4.5) }, 0.08, arm * CF(0, 0, -0.06) * tourne(0, 28, 0), C.rouge, { uni = true })
	end
end

-- 4. Pompe à balancier : massif, chevalet, moteur ; le balancier et la manivelle bougent
local CHEVALET = V(0, 6.6, 0.6) -- l'axe du balancier
local MANIVELLE = V(0, 3, 4.2)
function objets.pompe(m)
	m.lisse:pave(V(5.4, 0.7, 11.4), CF(0, 0.35, 0.6), clair(C.pierre, 0.05), { arete = 0.14, force = 0.6 })
	-- Chevalet en A
	for _, x in { -1.1, 1.1 } do
		for _, z in { -1.6, 1.6 } do
			m.lisse:tube({ V(x * 1.25, 0.7, CHEVALET.Z + z), V(x * 0.7, CHEVALET.Y, CHEVALET.Z) }, 0.42, C.rouge, { pans = 5, uni = true })
		end
		m.lisse:tube({ V(x * 1.05, 2.8, CHEVALET.Z - 1.05), V(x * 1.05, 2.8, CHEVALET.Z + 1.05) }, 0.28, C.rouge, { pans = 5, uni = true })
	end
	m.lisse:cylindre(2, 0.6, CF(CHEVALET) * COUCHE, C.fer, 8, { uni = true })
	-- Réducteur et moteur sous capot
	m.lisse:pave(V(1.7, 2.2, 2.2), CF(0, 2, MANIVELLE.Z), C.turquoise, { arete = 0.2, uni = true })
	m.lisse:cylindre(3, 0.5, CF(0, MANIVELLE.Y, MANIVELLE.Z) * COUCHE, C.fer, 8, { uni = true })
	m.lisse:pave(V(2, 1.7, 1.7), CF(-1.4, 1.6, 6) * tourne(0, 0, 0), C.turquoise, { arete = 0.22, uni = true })
	for i = 0, 3 do
		m.lisse:pave(V(0.14, 1.2, 1.76), CF(-2 + i * 0.4, 1.65, 6), sombre(C.turquoise, 0.22), { uni = true })
	end
	m.lisse:pave(V(0.5, 1.7, 3), CF(1, 1.8, 5.1), C.jaune, { arete = 0.16, uni = true })
	-- Tête de puits, son presse-étoupe et la livraison
	m.lisse:tour({ { 0.8, 0.7 }, { 0.62, 1 }, { 0.62, 1.7 }, { 0.84, 1.8 }, { 0.84, 2.1 }, { 0.36, 2.4 }, { 0.36, 2.9 }, { 0, 2.9 } }, CF(0, 0, -3.9), C.turquoise, { pans = 9, uni = true })
	m.lisse:tube({ V(0.4, LIVRE.Y, -3.9), V(3.4, LIVRE.Y, -3.9), V(3.4, LIVRE.Y, 0), LIVRE }, 0.8, TUYAU, { rayon = 0.75, segments = 3, pans = 8, uni = true })
	bride(m, V(1.8, LIVRE.Y, -3.9), COUCHE, 0.8)
	bride(m, LIVRE, COUCHE, 0.8)
	manometre(m, CF(-0.2, 2.8, -4.4), 0.6)
	-- Barrière rayée
	for _, z in { -4.8, -1, 2.8, 6 } do
		m.lisse:cylindre(1.9, 0.24, CF(-2.9, 0.95, z), C.jaune, 6, { uni = true })
	end
	for i = 0, 8 do
		m.lisse:pave(V(0.18, 0.4, 1.2), CF(-2.9, 1.6, -4.2 + i * 1.2), if i % 2 == 0 then C.jaune else C.encre, { uni = true })
	end
end

-- Le balancier, autour de son axe : poutre, tête de cheval et câble
function objets.balancier(m)
	m.lisse:pave(V(0.8, 0.95, 8.8), CF(0, 0.45, 0), C.rouge, { arete = 0.1, uni = true })
	m.lisse:pave(V(0.86, 0.2, 7.4), CF(0, 0.45, 0), C.creme, { uni = true })
	m.lisse:pave(V(1.3, 1, 1.4), CF(0, 0, 0), C.fer, { arete = 0.1, uni = true })
	-- Tête : l'arc où s'enroule le câble
	m.lisse:contour({ P(-0.4, -1.5), P(0.5, -1.6), P(1.05, -0.7), P(1.2, 0.4), P(0.95, 1.5), P(0.3, 1.9), P(-0.4, 1.2) }, 0.9, CF(0, 0.45, -3.9) * tourne(0, 90, 0), C.jaune, { arete = 0.1, uni = true })
	m.lisse:tube({ V(0, 0.2, -4.75), V(0, -3.8, -4.55) }, 0.14, C.fer, { pans = 4, uni = true })
	m.lisse:pave(V(0.9, 0.3, 0.3), CF(0, -1.9, -4.66), C.acier, { uni = true })
	for _, x in { -0.85, 0.85 } do
		m.lisse:tube({ V(x, 0.3, 3.8), V(x * 1.35, -2.7, 3.6) }, 0.24, C.acier, { pans = 5, uni = true })
	end
	m.lisse:cylindre(2, 0.4, CF(0, 0.3, 3.8) * COUCHE, C.fer, 7, { uni = true })
end

-- La manivelle et ses contrepoids, le long de Z
function objets.manivelle(m)
	for _, z in { -1.35, 1.35 } do
		m.lisse:pave(V(0.7, 2.6, 0.34), CF(0, 0.5, z), C.fer, { arete = 0.08, uni = true })
		m.lisse:contour({ P(-1, -0.3), P(1, -0.3), P(1.15, -1.1), P(0.7, -1.8), P(-0.7, -1.8), P(-1.15, -1.1) }, 0.5, CF(0, 0, z), C.jaune, { arete = 0.08, uni = true })
	end
end

-- 5. Derrick : tour de treillis, plancher, cabine, pompes à boue et projecteurs ; la tige de forage tourne
function objets.derrick(m)
	local foot, head, height = 3.6, 1.1, 24
	local steel = C.creme
	m.lisse:pave(V(10.2, 0.6, 10.2), CF(0, 0.3, 0), clair(C.pierre, 0.05), { arete = 0.14, force = 0.6 })
	pylone(m.lisse, foot, head, height, 6, 0.46, steel, C.rouge)
	-- Plancher de forage et son garde-corps
	local deck = 4.4
	m.lisse:pave(V(7.6, 0.4, 7.6), CF(0, deck, 0), C.fer, { arete = 0.06, uni = true })
	for turn = 0, 3 do
		local side = tourne(0, turn * 90, 0)
		for i = -2, 2 do
			m.lisse:pave(V(1.52, 0.42, 0.14), side * CF(i * 1.52, deck, -3.86), if i % 2 == 0 then C.jaune else C.encre, { uni = true })
			if turn ~= 3 or i ~= 0 then
				m.lisse:cylindre(1.5, 0.16, side * CF(i * 1.85, deck + 0.9, -3.7), C.jaune, 4, { uni = true })
			end
		end
		if turn ~= 3 then
			m.lisse:pave(V(7.5, 0.18, 0.18), side * CF(0, deck + 1.6, -3.7), C.jaune, { uni = true })
		end
	end
	m.lisse:cylindre(0.5, 2.4, CF(0, deck + 0.4, 0), C.rouge, 10, { uni = true })
	m.lisse:cylindre(deck, 1.1, CF(0, deck / 2, 0), TUYAU, 9, { uni = true })
	-- Escalier
	for i = 0, 7 do
		m.lisse:pave(V(0.8, 0.16, 1.7), CF(-4 - i * 0.5, deck - 0.1 - i * 0.53, 0), C.acier, { uni = true })
	end
	for _, z in { -0.9, 0.9 } do
		m.lisse:tube({ V(-3.8, deck, z), V(-7.8, 0.3, z) }, 0.22, C.fer, { pans = 4, uni = true })
		m.lisse:tube({ V(-3.8, deck + 1.5, z), V(-7.8, 1.8, z) }, 0.14, C.jaune, { pans = 4, uni = true })
	end
	-- Moufle, câbles et couronne
	m.lisse:pave(V(2.8, 0.6, 2.8), CF(0, height, 0), C.jaune, { arete = 0.1, uni = true })
	for _, x in { -0.5, 0.5 } do
		m.lisse:cylindre(0.24, 1.3, CF(x, height + 0.7, 0) * COUCHE, C.fer, 9, { uni = true })
	end
	for _, z in { -0.3, 0.3 } do
		m.lisse:tube({ V(0, height, z), V(0, 17.2, z) }, 0.1, C.fer, { pans = 3, uni = true })
	end
	m.lisse:pave(V(1.2, 1.9, 1), CF(0, 16.4, 0), C.jaune, { arete = 0.16, uni = true })
	m.lisse:tube({ V(0, 15.6, 0), V(0, 15, 0.4), V(0.4, 14.7, 0), V(0, 14.4, -0.3) }, 0.26, C.fer, { rayon = 0.3, segments = 2, pans = 5, uni = true })
	-- Projecteurs et girophare
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.9, 0.7, 0.6), CF(s * 1.9, 13.4, -1.9) * tourne(-24, s * -20, 0), C.fer, { arete = 0.08, uni = true })
		m.lumiere:pave(V(0.7, 0.5, 0.1), CF(s * 1.9, 13.4, -1.9) * tourne(-24, s * -20, 0) * CF(0, 0, -0.33), C.lampe, { uni = true })
	end
	m.lumiere:cylindre(0.7, 0.7, CF(0, height + 1.6, 0), C.lampe, 7, { uni = true })
	-- Drapeau à la goutte
	m.lisse:cylindre(3, 0.18, CF(1, height + 1.7, 1), C.bois, 5, { uni = true })
	m.lisse:contour({ P(0, 0), P(2.6, -0.2), P(2.6, -1.5), P(0, -1.6) }, 0.1, CF(1, height + 3.1, 1), C.bleu, { uni = true })
	-- Pompe à boue et moteur au pied
	m.lisse:pave(V(2.4, 1.6, 1.6), CF(-0.4, 1.4, -4) * tourne(0, 0, 0), C.turquoise, { arete = 0.2, uni = true })
	for i = 0, 2 do
		m.lisse:cylindre(0.9, 0.62, CF(-1.1 + i * 0.7, 2.4, -4), C.acier, 7, { uni = true })
	end
	m.lisse:cylindre(1.5, 1.3, CF(1.7, 1.4, -4) * COUCHE, C.jaune, 10, { uni = true })
	Annexes.volant(m.lisse, CF(2.6, 1.4, -4) * COUCHE, 0.95, C.rouge)
	livraison(m, V(0.5, LIVRE.Y, 0))
	vanne(m, V(3.1, LIVRE.Y, 0), 0.8, 0.6)
end

-- Sa tige de forage, couchée le long de Z : elle est posée debout
function objets.tige(m)
	m.lisse:cylindre(11, 0.5, CF(0, 0, 0) * DEVANT, C.acier, 6, { uni = true })
	for i = 0, 2 do
		m.lisse:cylindre(0.6, 0.86, CF(0, 0, -3.6 + i * 3.6) * DEVANT, C.fer, 6, { uni = true })
	end
	m.lisse:cylindre(0.5, 1.7, CF(0, 0, 4.6) * DEVANT, C.jaune, 6, { uni = true })
end

----------------------------------------------------------------------------------------------------
-- Le départ du réseau

-- Chambre des vannes, à la sortie du réservoir : collecteur, manomètre, ventouse, et la conduite vers l'allée
function objets.chambre(m)
	local at = CF(SORTIE.X, 0, Z)
	m.lisse:pave(V(7.4, 0.5, 4.2), at * CF(3.9, 0.25, 0), clair(C.pierre, 0.05), { arete = 0.12, force = 0.6 })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(7.6, 0.5, 0.6), at * CF(3.9, 0.6, s * 2), C.pierre, { arete = 0.1 })
	end
	m.lisse:tube({ at * V(0.1, SORTIE.Y, 0), at * V(8.2, SORTIE.Y, 0) }, 1.1, TUYAU, { pans = 8, uni = true })
	for _, x in { 1, 7 } do
		m.lisse:pave(V(0.6, 0.7, 1.4), at * CF(x, 0.7, 0), C.pierre, { arete = 0.08 })
	end
	bride(m, at * V(7.6, SORTIE.Y, 0), COUCHE, 1.1)
	manometre(m, at * CF(0.95, SORTIE.Y + 0.4, 0), 0.8)
end

-- Une vanne du collecteur : une par rang de tuyaux
function objets.vanne(m)
	vanne(m, V(0, SORTIE.Y, 0), 1.1, 0.78)
end

-- Conduite posée sur ses plots, longue de 1 : étirée à la pose
function objets.conduite(m)
	m.lisse:tube({ V(0, SORTIE.Y, 0), V(1, SORTIE.Y, 0) }, 1.1, TUYAU, { pans = 8, uni = true })
end

-- Bouche où la conduite plonge sous le trottoir et l'allée : elle arrive de -X
function objets.bouche(m)
	m.lisse:pave(V(2.6, 0.9, 2.8), CF(1.1, 0.45, 0), C.pierre, { arete = 0.14, force = 0.6 })
	m.lisse:pave(V(2.9, 0.3, 3.1), CF(1.1, 0.95, 0), clair(C.pierre, 0.2), { arete = 0.09, uni = true })
	m.lisse:tube({ V(-0.6, SORTIE.Y, 0), V(1.1, SORTIE.Y, 0), V(1.1, 0.6, 0) }, 1.1, TUYAU, { rayon = 0.7, segments = 3, pans = 8, uni = true })
	bride(m, V(-0.5, SORTIE.Y, 0), COUCHE, 1.1)
	for i = -1, 1 do
		m.lisse:pave(V(0.3, 0.1, 1.9), CF(1.9 + i * 0.01, 1.12, 0) * CF(i * 0.36, 0, 0), C.fer, { uni = true })
	end
end

-- Borne d'eau qui sort de terre près d'une rangée de parcelles, son bec vers +X
function objets.borne(m)
	m.lisse:tour({ { 1, 0 }, { 0.9, 0.35 }, { 0, 0.4 } }, CFrame.identity, C.pierre, { pans = 8 })
	m.lisse:tour({ { 0.42, 0.3 }, { 0.42, 1.7 }, { 0.6, 1.8 }, { 0.6, 2.05 }, { 0.3, 2.35 }, { 0, 2.35 } }, CFrame.identity, TUYAU, { pans = 8, uni = true })
	bride(m, V(0, 0.75, 0), DEBOUT, 0.8)
	m.lisse:tube({ V(0, 1.4, 0), V(1.1, 1.4, 0), V(1.3, 1, 0) }, 0.55, TUYAU, { rayon = 0.3, segments = 2, pans = 7, uni = true })
	m.lisse:cylindre(0.3, 0.8, CF(1.02, 1.4, 0) * COUCHE, C.jaune, 8, { uni = true })
	Annexes.volant(m.lisse, CF(0, 2.6, 0), 0.62, C.rouge)
end

----------------------------------------------------------------------------------------------------
-- Pose

local function poser(parent: Instance, name: string, cf: CFrame, options: { [string]: any }?): { [string]: BasePart }
	local settings: { [string]: any } = if options then table.clone(options) else {}
	settings.fondre = settings.fondre or TOUT
	local parts = Bloc.moule(parent, "reservoir:" .. name, cf, objets[name], settings)
	if parts.verre then
		parts.verre:AddTag("Fenetre")
	end
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
	return parts
end

-- Pièce qui bouge (voir client/Animations) : elle tourne autour de son axe Z, à speed radians par seconde ; balance : elle
-- oscille plutôt de tant de radians autour de son axe X
local function mobile(parent: Instance, name: string, cf: CFrame, speed: number, balance: number?)
	local model = Bloc.model(parent, "Mobile")
	local parts = poser(model, name, cf)
	if parts.lisse then
		model.PrimaryPart = parts.lisse
	end
	model:SetAttribute("Speed", speed)
	model:SetAttribute("Balance", balance)
	model:AddTag("Helice")
end

-- Ce qu'aucun joueur ne traverse : { x, z, largeur, hauteur, profondeur }, selon la réserve
local MASSES = {
	{ 0, Z, 6, 7, 6 },
	{ 0, Z, 13, 7.5, 7.2 },
	{ 0, Z, 13, 15, 7.2 },
	{ 0, Z, 10, 11, 10 },
	{ 0, Z, 11, 14, 11 },
	{ 0, Z, 12, 16, 12 },
}

-- Le réseau d'eau : la chambre des vannes, la conduite jusqu'au trottoir, et les bornes où l'eau ressort. Chaque rang mène
-- l'eau, sous la route, à la rangée de parcelles d'après ; le second, au poulailler aussi
local function reseau(model: Instance, base: CFrame, pipes: number)
	local farm = Config.Farm
	local tank = farm.buildings.tank.at
	local side = farm.laneWidth / 2 + farm.sidewalk
	poser(model, "chambre", base)
	for i = 1, pipes do
		poser(model, "vanne", base * CF(SORTIE.X + 1 + i * 1.75, 0, Z))
	end
	local from, to = SORTIE.X + 7.9, -side - 3.2 - tank[1]
	poser(model, "conduite", base * CF(from, 0, Z), { etire = V(to - from, 1, 1) })
	poser(model, "bouche", base * CF(to, 0, Z))
	local rows: { number } = {}
	for _, parcel in farm.parcels do
		local z = parcel[2] - tank[2] + Z
		if not table.find(rows, z) then
			table.insert(rows, z)
		end
	end
	table.sort(rows)
	for i = 1, math.min(pipes, #rows) do
		poser(model, "borne", base * CF(side + 1.6 - tank[1], 0, rows[i]))
	end
	if pipes >= Config.Pipes.buildings then
		poser(model, "borne", base * CF(-side - 1.8 - tank[1], 0, farm.buildings.coop.at[2] - tank[2] - 12) * tourne(0, 180, 0))
	end
end

function Reservoir.build(model: Instance, base: CFrame, ranks: { [string]: number })
	local capacity, drill = ranks.capacity or 0, ranks.drill or 0
	local axis = base * CF(0, 0, Z)
	if capacity == 0 then
		poser(model, "socle1", base)
		poser(model, "cuve", axis * CF(0, 0.5, 0))
		if drill > 0 then
			poser(model, "arrivee", base)
		end
	elseif capacity <= 2 then
		poser(model, if capacity == 1 then "socle2" else "socle3", base, { fondre = if capacity == 1 then TOUT else DEMI })
		for _, x in { -3.1, 3.1 } do
			poser(model, "cuve", axis * CF(x, 0.5, 0))
		end
		if capacity == 2 then
			poser(model, "cuve", axis * CF(0, 8.65, 0))
		end
	else
		poser(model, "chateau" .. capacity + 1, base, { fondre = if capacity == 3 then DEMI else TOUT })
	end
	local mass = MASSES[capacity + 1]
	Bloc.mur(model, V(mass[3], mass[4], mass[5]), base * CF(mass[1], mass[4] / 2, mass[2]), Enum.Material.Metal)

	local spot = base * FORAGE
	if drill == 1 then
		poser(model, "puits", spot, { fondre = DEMI })
		mobile(model, "treuil", spot * CF(0, 4.3, 0) * tourne(0, 90, 0), 1.6)
		Bloc.mur(model, V(4.6, 6, 4.4), spot * CF(0, 3, 0), Enum.Material.Slate)
	elseif drill == 2 then
		poser(model, "moulinBois", spot, { fondre = DEMI })
		mobile(model, "rotorBois", spot * CF(0, BOIS.height + 1.3, -2.4), 1.7)
		Bloc.mur(model, V(5.6, 10, 5.6), spot * CF(0, 5, 0), Enum.Material.Wood)
	elseif drill == 3 then
		poser(model, "moulinAcier", spot)
		mobile(model, "rotorAcier", spot * CF(0, ACIER.height + 1, -2.2), 2.4)
		Bloc.mur(model, V(6.4, 14, 6.4), spot * CF(0, 7, 0), Enum.Material.Metal)
	elseif drill == 4 then
		poser(model, "pompe", spot)
		mobile(model, "balancier", spot * CF(CHEVALET), 1.5, 0.2)
		mobile(model, "manivelle", spot * CF(MANIVELLE) * tourne(0, 90, 0), 1.5)
		Bloc.mur(model, V(5.8, 8, 11.4), spot * CF(0, 4, 0.6), Enum.Material.Metal)
	elseif drill >= 5 then
		poser(model, "derrick", spot)
		mobile(model, "tige", spot * CF(0, 9.6, 0) * tourne(90, 0, 0), 3)
		Bloc.mur(model, V(8, 12, 9.6), spot * CF(0, 6, -0.4), Enum.Material.Metal)
	end
	if (ranks.pipes or 0) > 0 then
		reseau(model, base, ranks.pipes)
	end
end

return Reservoir
