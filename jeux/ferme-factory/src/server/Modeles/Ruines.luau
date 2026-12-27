-- Ce qui attend d'être racheté : la ruine de chaque bâtiment, où l'on devine déjà ce qu'il redeviendra, et la friche d'une
-- parcelle. Chaque modèle est dessiné autour de son origine, au sol, façade vers -Z, dans l'emprise du bâtiment neuf.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)
local Voirie = require(script.Parent.Voirie)

local Ruines = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local DEVANT = Roues.DEVANT

local TOUT = { "metal", "pierre", "terre", "mur", "toit" }
local BOIS = { C.vieuxBois, sombre(C.vieuxBois, 0.12), clair(C.vieuxBois, 0.1), sombre(C.vieuxBois, 0.2) }
local PIERRES = { C.pierre, clair(C.pierre, 0.1), sombre(C.pierre, 0.1), C.pierre:Lerp(C.feuille, 0.14), clair(C.pierre, 0.05) }
local BRIQUES = { C.brique, sombre(C.brique, 0.12), clair(C.brique, 0.1), sombre(C.brique, 0.2), C.brique:Lerp(C.creme, 0.2) }
local ROUILLE = C.orange:Lerp(C.boisSombre, 0.62)
local MOUSSE = sombre(C.feuille, 0.1)

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

----------------------------------------------------------------------------------------------------
-- Morceaux de ruine

-- Hauteur du mur à la part t (0 à 1) de sa longueur ; profil : hauteurs à intervalles réguliers
local function crete(profil: { number }, t: number): number
	local k = math.clamp(t, 0, 1) * (#profil - 1)
	local i = math.clamp(math.floor(k), 0, #profil - 2)
	return profil[i + 1] + (profil[i + 2] - profil[i + 1]) * (k - i)
end

-- Mur de moellons (ou de briques) écroulé : des rangs réguliers jusqu'à la crête, sur un cœur sombre. cf : au pied, au milieu
local function mur(m: any, cf: CFrame, long: number, thick: number, profil: { number }, colors: { Color3 }, course: number, seed: number)
	local random = Random.new(seed)
	local coeur = { P(-long / 2 + 0.2, 0) }
	for i = 0, 12 do
		local t = i / 12
		table.insert(coeur, P((t - 0.5) * (long - 0.4), math.max(0.15, crete(profil, t) - course * 0.7)))
	end
	table.insert(coeur, P(long / 2 - 0.2, 0))
	m.lisse:contour(coeur, thick * 0.7, cf, sombre(colors[1], 0.35), { uni = true })
	for row = 0, 24 do
		local y, placed = row * course, false
		local x = -long / 2
		local n = row
		while x < long / 2 - 0.2 do
			local wide = if x == -long / 2 and row % 2 == 1 then course * 0.9 else random:NextNumber(1.5, 2.3) * course
			local right = math.min(x + wide, long / 2)
			local middle = (x + right) / 2
			local top = crete(profil, middle / long + 0.5)
			if top > y + course * 0.45 then
				local loose = top < y + course * 1.5 -- la dernière pierre de la colonne est un peu de travers
				local tilt = if loose then tourne(0, random:NextNumber(-9, 9), random:NextNumber(-4, 4)) else CFrame.identity
				m.pierre:pave(V(right - x - 0.05, course - 0.05, thick + (n * 5 % 3 - 1) * 0.12), cf * CF(middle, y + course / 2, 0) * tilt, choix(colors, n * 3 + row), if loose then { arete = 0.09 } else { uni = true })
				placed = true
			end
			x = right
			n += 1
		end
		if not placed then
			return
		end
	end
end

-- Pierres tombées, à moitié enfoncées. spots : { x, z, taille }
local function eboulis(m: any, spots: { { number } }, colors: { Color3 }, long: number)
	for i, s in spots do
		local size = V(s[3] * long, s[3] * 0.62, s[3] * 0.8)
		m.pierre:pave(size, CF(s[1], s[3] * 0.2, s[2]) * tourne((i * 37 % 30) - 15, i * 71, (i * 53 % 24) - 12), choix(colors, i * 2), { arete = s[3] * 0.1 })
	end
end

-- Poteau ou poutre au bout éclaté. cf : au pied, il monte vers +Y
local function poteau(m: any, cf: CFrame, height: number, thick: number, seed: number)
	local color = choix(BOIS, seed)
	m.bois:pave(V(thick, height, thick), cf * CF(0, height / 2, 0), color, { arete = thick * 0.12, force = 0.5 })
	for i = 0, 3 do
		local tall = thick * (0.9 + (i * 7 + seed) % 3 * 0.55)
		m.bois:pave(V(thick * 0.42, tall, thick * 0.42), cf * CF((i % 2 - 0.5) * thick * 0.5, height + tall / 2 - 0.04, (i // 2 - 0.5) * thick * 0.5), clair(color, 0.14 + (i % 2) * 0.08), { haut = { 0.12, 0.5 }, uni = true })
	end
end

-- Planche clouée ou tombée. cf : son milieu, longue selon X, à plat dans le plan XZ
local function planche(m: any, cf: CFrame, long: number, wide: number, seed: number)
	m.bois:pave(V(long, 0.16, wide), cf, choix(BOIS, seed), { arete = 0.04, uni = seed % 2 == 0 })
end

-- Cloison de planches debout, de hauteurs inégales. cf : au pied, au milieu, face vers -Z
local function cloison(m: any, cf: CFrame, width: number, profil: { number }, seed: number)
	local n = math.max(2, math.round(width / 1.15))
	for i = 0, n - 1 do
		local tall = crete(profil, (i + 0.5) / n)
		if tall > 0.4 then
			local x = -width / 2 + (i + 0.5) * width / n
			m.bois:pave(V(width / n - 0.07, tall, 0.2), cf * CF(x, tall / 2, ((i * 5 + seed) % 3 - 1) * 0.04) * tourne(0, 0, ((i * 11 + seed) % 5 - 2) * 0.7), choix(BOIS, i * 3 + seed), { uni = true })
			m.bois:pave(V((width / n) * 0.5, 0.5, 0.18), cf * CF(x - 0.2, tall + 0.2, 0), choix(BOIS, i * 3 + seed), { haut = { 0.1, 1 }, uni = true })
		end
	end
end

-- Pan de toit effondré : chevrons, liteaux, et les bardeaux qui tiennent encore. cf : au milieu du bas du pan, il monte vers +Z
local function pan(m: any, cf: CFrame, width: number, length: number, color: Color3, seed: number)
	local count = math.max(3, math.round(width / 3) + 1)
	for i = 0, count - 1 do
		local x = -width / 2 + 0.2 + i * (width - 0.4) / (count - 1)
		m.bois:pave(V(0.34, 0.4, length + (i * 5 + seed) % 3 * 0.7), cf * CF(x, -0.3, length / 2), choix(BOIS, i + seed), { uni = true })
	end
	local rows, cols = math.max(2, math.round(length / 1.35)), math.max(3, math.round(width / 1.3))
	for row = 0, rows - 1 do
		local z = (row + 0.5) * length / rows
		m.bois:pave(V(width, 0.12, 0.34), cf * CF(0, -0.04, z), BOIS[2], { uni = true })
		for col = 0, cols - 1 do
			if (row * 7 + col * 13 + row * col * 3 + seed) % 10 > 3 then
				local tint = choix({ color, sombre(color, 0.1), clair(color, 0.08), color:Lerp(MOUSSE, 0.4) }, row * 3 + col * 5 + seed)
				m.toit:pave(V(width / cols - 0.07, 0.16, length / rows + 0.35), cf * CF(-width / 2 + (col + 0.5) * width / cols, 0.14, z) * tourne(-5, 0, ((col + row) % 3 - 1) * 1.6), tint, { uni = true })
			end
		end
	end
end

-- Herbes folles, orties et fleurs autour des murs, jamais dedans ni à travers une pierre. spots : { x, z, taille }
local function herbes(m: any, spots: { { number } }, seed: number)
	for i, s in spots do
		Voirie.touffe(m.lisse, V(s[1], 0, s[2]), s[3], i * 3 + seed)
		if i % 3 == 0 then
			local top = V(s[1] + (i % 2 - 0.5) * 0.8, s[3] * 1.5, s[2] + 0.3)
			m.lisse:tube({ V(s[1], 0, s[2]), top }, 0.09, C.feuille, { pans = 3, uni = true, ouvert = true })
			m.lisse:losange(V(0.42, 0.5, 0.42), CF(top), choix({ C.violet, C.jaune, C.creme }, i // 3), { uni = true })
		end
	end
end

local function mousses(m: any, spots: { { number } })
	for i, s in spots do
		m.lisse:boule(V(s[4], s[4] * 0.36, s[4] * 0.8), CF(s[1], s[2], s[3]), choix({ MOUSSE, C.feuille }, i), "feuillage", { graine = i, finesse = 0 })
	end
end

local objets: { [string]: (any) -> () } = {}

----------------------------------------------------------------------------------------------------
-- Le réservoir : tréteau brisé, cuve de bois renversée et fendue, vieille pompe à bras

function objets.tank(m)
	local z = 2.5
	m.lisse:tour({ { 5, 0 }, { 4.7, 0.3 }, { 0, 0.34 } }, CF(0, 0, z), sombre(C.terre, 0.05), { pans = 9 })
	for i = 0, 10 do
		if i ~= 3 and i ~= 7 then
			local turn = tourne(0, i * 360 / 11, 0)
			m.pierre:pave(V(2.3, 0.7 + (i * 5 % 3) * 0.14, 1.1), CF(0, 0.3, z) * turn * CF(0, 0, -4.7), choix(PIERRES, i * 2), { arete = 0.14 })
		end
	end
	poteau(m, CF(-2.6, 0.2, z - 2.2) * tourne(0, 8, -6), 4.4, 0.62, 1)
	poteau(m, CF(2.7, 0.2, z + 2.3) * tourne(6, 0, 4), 3.1, 0.62, 2)
	poteau(m, CF(-2.5, 0.2, z + 2.4) * tourne(-3, 20, 0), 5, 0.62, 3)
	m.bois:pave(V(5.4, 0.5, 0.5), CF(-0.5, 3.6, z + 2.2) * tourne(0, 4, -14), BOIS[2], { arete = 0.07 })
	-- La cuve, couchée sur le flanc : douelles, cercles, une ouverture noire et deux douelles arrachées
	local barrel = CF(0.9, 2.05, z - 0.6) * tourne(0, 24, 0) * tourne(82, 0, 0)
	for i = 0, 13 do
		if i ~= 4 and i ~= 5 then
			m.bois:tour({ { 2.05, -2.6 }, { 2.35, 0 }, { 2.1, 2.5 } }, barrel, choix(BOIS, i * 3), { pans = 1, de = i * 360 / 14 + 1, a = (i + 1) * 360 / 14 - 1, force = 0.4 })
		end
	end
	m.lisse:tour({ { 1.9, 2.3 }, { 1.9, 2.32 } }, barrel, sombre(C.boisSombre, 0.55), { pans = 14, uni = true })
	m.lisse:tour({ { 1.85, -2.4 }, { 2.05, 0 }, { 1.85, 2.3 } }, barrel, sombre(C.boisSombre, 0.5), { pans = 14, uni = true })
	for _, h in { -1.8, 0.1, 1.9 } do
		m.metal:tour({ { 2.28, h - 0.16 }, { 2.4, h - 0.14 }, { 2.4, h + 0.14 }, { 2.28, h + 0.16 } }, barrel, ROUILLE, { pans = 14, uni = true, de = 175, a = 455 })
	end
	planche(m, CF(4.5, 0.35, z - 2.2) * tourne(4, 38, 3), 4.6, 0.8, 5)
	planche(m, CF(-1.2, 0.42, z - 4.2) * tourne(-3, -14, 0), 3.8, 0.7, 2)
	-- Pompe à bras rouillée
	local pump = CF(-4.6, 0.2, z - 3.6) * tourne(0, 30, 4)
	m.metal:tour({ { 0.62, 0 }, { 0.5, 0.2 }, { 0.3, 0.3 }, { 0.3, 2.3 }, { 0.46, 2.4 }, { 0.46, 3 }, { 0.12, 3.3 }, { 0, 3.3 } }, pump, ROUILLE, { pans = 8 })
	m.metal:tube({ pump * V(0, 2.1, -0.2), pump * V(0, 2.1, -1), pump * V(0, 1.6, -1.15) }, 0.3, sombre(ROUILLE, 0.15), { rayon = 0.25, segments = 2, pans = 6, uni = true })
	m.metal:tube({ pump * V(0, 2.9, 0.2), pump * V(0, 3.1, 1.2), pump * V(0, 1.6, 2) }, 0.16, sombre(ROUILLE, 0.1), { rayon = 0.4, segments = 2, pans = 5, uni = true })
	eboulis(m, { { -4.8, z + 3.4, 1 }, { 5.2, z + 2.9, 0.8 }, { 4.4, z + 4.2, 1.1 }, { -6.3, z - 0.9, 0.7 } }, PIERRES, 1.3)
	herbes(m, { { -6.2, z + 1.6, 1.9 }, { 6.4, z - 0.4, 1.7 }, { 2.4, z + 6.1, 2 }, { -2.8, z + 6, 1.6 }, { 0.8, z - 6.4, 1.6 }, { 6.8, z - 4.2, 1.8 }, { -6.8, z - 4.4, 1.5 } }, 1)
	mousses(m, { { -4.4, 0.75, z - 1.6, 1.3 }, { 3.4, 0.7, z + 3.2, 1.4 }, { 1.6, 4.25, z - 0.4, 1.4 } })
end

----------------------------------------------------------------------------------------------------
-- Le poulailler : soubassement, dos encore debout, toit effondré, vieux pondoir et coquilles

function objets.coop(m)
	local w, d = 16, 11
	m.lisse:pave(V(w - 1, 0.24, d - 1), CF(0, 0.1, 0.5), sombre(C.terre, 0.06), { uni = true })
	mur(m, CF(-5.4, 0, -5), 5.2, 1, { 1.5, 2.3, 1.7, 0.9 }, PIERRES, 0.62, 3)
	mur(m, CF(5.2, 0, -5), 5.6, 1, { 0.6, 1.4, 0.8, 1.9 }, PIERRES, 0.62, 5)
	mur(m, CF(0, 0, 6), w, 1, { 2.4, 1.9, 2.5, 2, 2.4 }, PIERRES, 0.62, 7)
	mur(m, CF(-7.6, 0, 0.5) * tourne(0, 90, 0), d, 1, { 2.4, 1.9, 1.5, 2 }, PIERRES, 0.62, 9)
	mur(m, CF(7.6, 0, 0.5) * tourne(0, 90, 0), d, 1, { 1.9, 1.2, 0.8, 1.6 }, PIERRES, 0.62, 11)
	-- Ossature : le dos tient, le devant est rompu
	poteau(m, CF(-7.4, 0.4, 5.9), 8.4, 0.7, 1)
	poteau(m, CF(7.4, 0.4, 5.9) * tourne(0, 0, -3), 6.8, 0.7, 2)
	poteau(m, CF(-7.4, 0.4, -4.9) * tourne(4, 0, 3), 6.2, 0.7, 3)
	poteau(m, CF(7.2, 0.4, -4.9) * tourne(-7, 0, -5), 3.4, 0.7, 4)
	poteau(m, CF(-2.3, 0.2, -4.9), 5.6, 0.55, 5)
	poteau(m, CF(2.1, 0.2, -4.9) * tourne(0, 0, 4), 4.3, 0.55, 6)
	m.bois:pave(V(15.6, 0.6, 0.6), CF(0, 7.7, 5.9) * tourne(0, 0, -4.5), BOIS[1], { arete = 0.09, force = 0.4 })
	m.bois:pave(V(5.6, 0.5, 0.5), CF(-4.9, 5.7, -4.9) * tourne(0, 0, 6), BOIS[3], { arete = 0.07 })
	cloison(m, CF(-1.2, 2, 5.7), 11, { 5.4, 4.2, 5.2, 3, 4.6, 2.2 }, 2)
	cloison(m, CF(-7.4, 1.6, 2.8) * tourne(0, 90, 0), 5.4, { 3, 4.6, 4.2 }, 4)
	cloison(m, CF(-5, 1.6, -4.9), 3.6, { 2.6, 3.4, 1.4 }, 6)
	-- Le pan de toit a glissé vers l'avant, à droite
	pan(m, CF(3.4, 1.1, -4.6) * tourne(-27, -7, 3), 8.4, 9.6, C.rougeSombre, 2)
	-- Porte à une seule penture, vieux pondoir et sa paille, une coquille éclose
	local door = CF(-2, 0.2, -5.6) * tourne(0, -52, -5)
	for i = 0, 2 do
		m.bois:pave(V(0.95, 4 - i * 0.5, 0.18), door * CF(0.55 + i * 1, 2 - i * 0.25, 0), choix(BOIS, i + 2), { uni = true })
	end
	m.bois:pave(V(2.8, 0.4, 0.16), door * CF(1.5, 3, -0.16), BOIS[2], { uni = true })
	m.bois:pave(V(2.8, 0.4, 0.16), door * CF(1.5, 0.9, -0.16), BOIS[2], { uni = true })
	local nest = CF(-5, 0.25, -7.6) * tourne(0, 17, 0) * tourne(0, 0, 7)
	m.bois:pave(V(3, 0.2, 2), nest * CF(0, 0.1, 0), BOIS[2], { uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.2, 1.3, 2), nest * CF(s * 1.4, 0.75, 0), BOIS[1], { arete = 0.05 })
		m.bois:pave(V(3, 0.75 + (s + 1) * 0.3, 0.2), nest * CF(0, 0.5 + (s + 1) * 0.15, s * 0.9), BOIS[3], { arete = 0.05 })
	end
	m.lisse:tour({ { 1.25, 0.2 }, { 1.2, 0.55 }, { 0.5, 0.42 }, { 0, 0.4 } }, nest, C.paille, { pans = 9 })
	for i, s in { { 0, 0.62, 0, 14, 0 }, { 2.4, -0.16, -1.1, 70, 40 } } do
		local egg = nest * CF(s[1], s[2], s[3]) * tourne(s[4], s[5], 0)
		m.lisse:tour({ { 0, -0.42 }, { 0.3, -0.32 }, { 0.42, 0 }, { 0.4, 0.14 } }, egg, C.creme, { pans = 8, ouvert = true })
		m.lisse:tour({ { 0.36, 0.14 }, { 0.36, 0 }, { 0.24, -0.26 }, { 0, -0.34 } }, egg, sombre(C.creme, 0.16), { pans = 8, ouvert = true })
		for k = 0, 3 do
			m.lisse:pave(V(0.24, 0.24, 0.06), egg * tourne(0, k * 90 + i * 20, 0) * CF(0, 0.2, -0.37), C.creme, { haut = { 0.05, 1 }, uni = true })
		end
	end
	-- La girouette au coq, plantée de travers dans l'herbe
	Annexes.girouette(m, CF(-9.1, 0, -6.6) * tourne(14, 40, -22), 0.85)
	eboulis(m, { { -8.9, -1.2, 1 }, { -9.4, 3.2, 0.7 }, { 1, -7.4, 0.8 }, { 8.9, -6.6, 1.1 }, { 9.6, 1.8, 0.9 }, { 4.8, 8, 1 } }, PIERRES, 1.4)
	planche(m, CF(0.8, 0.3, -9) * tourne(2, 22, 0), 5.2, 0.8, 1)
	planche(m, CF(9.4, 0.3, -2.8) * tourne(0, 76, 3), 4.4, 0.7, 4)
	herbes(m, { { -9.2, -4.2, 1.9 }, { 0.8, -6.4, 1.5 }, { 9.3, -8, 1.8 }, { 9.5, 4.6, 2.1 }, { 2.8, 7.8, 1.8 }, { -6.2, 7.9, 2 }, { -9.6, 6, 1.7 }, { -6.9, -9.2, 1.6 }, { 4.6, -9, 1.7 }, { -9.4, 1.2, 1.8 } }, 4)
	mousses(m, { { -7.6, 2.4, 3, 1.4 }, { 5.8, 1.2, -5, 1.3 }, { 0.8, 2.5, 6, 1.6 }, { -5.8, 2.1, -5, 1.2 } })
end

----------------------------------------------------------------------------------------------------
-- Le moulin : tour de pierre éventrée, roue dentée et meule tombées, une aile appuyée au mur, l'autre dans l'herbe

-- Aile brisée : mât, barreaux et lambeaux de toile. cf : au pied, elle monte vers +Y, face vers -Z
local function aile(m: any, cf: CFrame, long: number, seed: number)
	poteau(m, cf, long, 0.5, seed)
	local bars = math.floor((long - 1.6) / 1.05)
	for i = 0, bars do
		if (i * 5 + seed) % 7 ~= 0 then
			local width = if (i + seed) % 4 == 0 then 1.7 else 2.9
			m.bois:pave(V(width, 0.18, 0.16), cf * CF(width / 2 - 0.1, 1.2 + i * 1.05, -0.24) * tourne(0, 0, (i * 3 + seed) % 5 - 2), choix(BOIS, i), { uni = true })
		end
	end
	m.bois:pave(V(0.2, long * 0.62, 0.18), cf * CF(2.6, long * 0.42, -0.24), BOIS[3], { uni = true })
	-- Toile déchirée, visible des deux côtés
	for i, s in { { 0.4, 1.6, 2.1, 2.4, 0.9 }, { 0.5, 5.2, 1.8, 2, -0.7 } } do
		local x, y, w, h, cut = s[1], s[2], s[3], s[4], s[5]
		if y + h < long then
			local rag = { cf * V(x, y, -0.36), cf * V(x + w, y + 0.2 * i, -0.36), cf * V(x + w - 0.2, y + h * 0.7, -0.42), cf * V(x + w * 0.55, y + h * 0.62 + cut * 0.4, -0.4), cf * V(x + 0.15, y + h, -0.36) }
			for _, side in { -1, 1 } do
				m.lisse:face(rag, cf:VectorToWorldSpace(V(0, 0, side)), if side < 0 then sombre(C.creme, 0.12) else sombre(C.creme, 0.25))
			end
		end
	end
end

function objets.mill(m)
	local radius, thick, course = 7, 1.4, 0.82
	-- La crête du mur, tous les 30 degrés depuis la porte : basse devant, haute derrière
	local profil = { 6.4, 5.2, 3.2, 2.4, 6.2, 9.6, 12.2, 13, 11.4, 9.8, 7.4, 6.8, 6.4 }
	m.lisse:tour({ { radius - 0.4, 0 }, { radius - 0.4, 0.22 }, { 0, 0.26 } }, CFrame.identity, sombre(C.terre, 0.08), { pans = 12, uni = true })
	local blocks = 20
	for row = 0, 16 do
		local y = row * course
		local r = radius + 0.7 - y * 0.075
		for i = 0, blocks - 1 do
			local t = ((i + (row % 2) * 0.5) / blocks) % 1
			local top = crete(profil, t)
			local degrees = t * 360
			local door = (degrees < 19 or degrees > 341) and y < 4.6
			if top > y + course * 0.4 and not door then
				local loose = top < y + course * 1.5
				local chord = 2 * r * math.tan(math.pi / blocks)
				local at = tourne(0, degrees, 0) * CF(0, y + course / 2, -r + thick / 2) * tourne(-4, if loose then (i * 7 % 5 - 2) * 4 else 0, 0)
				m.pierre:pave(V(chord + 0.04, course - 0.05, thick + (i * 5 + row) % 3 * 0.14), at, choix(PIERRES, i * 3 + row * 2), if loose then { arete = 0.12 } else { uni = true })
			end
		end
	end
	-- Porte : claveaux, linteau, et ses planches clouées de travers
	local gate = CF(0, 0, -radius - 0.72)
	for i = 0, 6 do
		local turn = tourne(0, 0, -78 + i * 26)
		m.pierre:pave(V(1.02, 1, 1.5), gate * CF(0, 3.2, 0.5) * turn * CF(0, 1.95, 0), choix({ clair(C.pierre, 0.2), clair(C.pierre, 0.12) }, i), { haut = { 1.4, 1 }, arete = 0.08 })
	end
	for _, s in { -1, 1 } do
		m.pierre:pave(V(0.95, 3.3, 1.5), gate * CF(s * 1.98, 1.6, 0.5), clair(C.pierre, 0.16), { arete = 0.1 })
	end
	m.lisse:pave(V(3.2, 4.9, 0.1), gate * CF(0, 2.4, 1), sombre(C.boisSombre, 0.6), { uni = true })
	for i, tilt in { 9, -14, 4 } do
		planche(m, gate * CF((i % 2) * 0.2, 0.4 + i * 1.15, -0.3) * tourne(90, 0, 0) * tourne(0, tilt, 0), 4.9, 0.7, i)
	end
	-- Planchers effondrés : poutres qui sortent du mur du fond
	poteau(m, CF(-3.4, 7.6, 4.9) * tourne(-78, 16, 0), 6, 0.6, 2)
	poteau(m, CF(0.8, 7.4, 5.4) * tourne(-104, -6, 0), 5, 0.6, 4)
	poteau(m, CF(3.6, 5.9, 4.4) * tourne(-60, -28, 0), 6.4, 0.6, 1)
	-- L'arbre et son rouet, tombés devant à gauche ; la meule contre le mur
	local shaft = CF(-7.4, 1.1, -7.2) * tourne(0, 62, 0) * tourne(80, 0, 0)
	m.bois:tour({ { 0.55, -4 }, { 0.62, -3.6 }, { 0.62, 3.4 }, { 0.42, 3.9 } }, shaft, BOIS[1], { pans = 8 })
	for _, y in { -2.9, 2.6 } do
		m.metal:tour({ { 0.62, y - 0.2 }, { 0.72, y - 0.18 }, { 0.72, y + 0.18 }, { 0.62, y + 0.2 } }, shaft, ROUILLE, { pans = 8, uni = true })
	end
	local cog = shaft * CF(0, 1.1, 0)
	m.bois:tour({ { 1.6, -0.24 }, { 2.05, -0.24 }, { 2.05, 0.24 }, { 1.6, 0.24 } }, cog, BOIS[3], { pans = 14, boucle = true })
	for i = 0, 11 do
		if i ~= 4 and i ~= 9 then
			m.bois:pave(V(0.36, 0.34, 0.5), cog * tourne(0, i * 30, 0) * CF(0, 0, -2.2), BOIS[2], { uni = true })
		end
	end
	for i = 0, 3 do
		m.bois:pave(V(0.4, 0.3, 1.6), cog * tourne(0, i * 90 + 20, 0) * CF(0, 0, -1), BOIS[2], { uni = true })
	end
	local stone = CF(-4.6, 1.55, -8.9) * tourne(0, 28, 0) * tourne(-74, 0, 0)
	m.pierre:tour({ { 0.4, 0.46 }, { 0.4, 0 }, { 1.75, 0 }, { 1.85, 0.12 }, { 1.85, 0.62 }, { 1.7, 0.72 }, { 0.4, 0.72 }, { 0.4, 0.46 } }, stone, clair(C.pierre, 0.18), { pans = 14, boucle = true })
	for i = 0, 7 do
		m.pierre:pave(V(0.1, 0.06, 1.1), stone * tourne(0, i * 45, 0) * CF(0.25, 0.74, -1.1), sombre(C.pierre, 0.25), { uni = true })
	end
	aile(m, CF(8.9, 0.1, -4.4) * tourne(0, -118, 0) * tourne(17, 0, 0), 11.5, 3)
	aile(m, CF(3.4, 0.34, -10.2) * tourne(0, 0, -89) * tourne(0, 86, 0), 7.6, 1)
	eboulis(m, { { 7.8, -6.6, 1.2 }, { 5.6, -8, 0.9 }, { 9.3, -1.6, 1 }, { 8.6, 1.8, 1.4 }, { 9.8, 3.6, 0.8 }, { 5.4, 3, 1.3 }, { 3.6, -1.6, 1 }, { -1.8, 1.4, 1.2 }, { -9.4, 1, 0.9 } }, PIERRES, 1.5)
	herbes(m, { { -9.4, -3.4, 1.9 }, { -8.8, 5, 2 }, { 9.6, 6.2, 1.9 }, { 11.6, -6.4, 1.7 }, { -9.6, -10, 1.6 }, { 0.6, -12.4, 1.4 }, { -4.8, 8.9, 1.9 }, { 4.4, 8.9, 1.8 }, { 12.2, -9.6, 1.6 }, { 9.8, 1.2, 1.7 } }, 2)
	Batir.lierre(m, { { -1.6, 2, 1.8 }, { -2.2, 3.5, 1.7 }, { -1.2, 4.6, 1.5 } }, tourne(0, 104, 0) * CF(0, 0, -radius - 0.4), nil)
	Batir.lierre(m, { { 0, 1.4, 1.7 }, { 0.8, 2.8, 1.5 }, { 0.2, 4, 1.2 } }, tourne(0, 36, 0) * CF(0, 0, -radius - 0.5), nil)
end

----------------------------------------------------------------------------------------------------
-- La boulangerie : murs de brique écroulés, four et cheminée encore debout, deux fermes noircies, l'enseigne de travers

-- La miche de l'enseigne. cf : son milieu, face vers -Z
local function enseigne(m: any, cf: CFrame)
	m.bois:pave(V(3.6, 2.4, 0.3), cf, BOIS[1], { arete = 0.08 })
	m.lisse:boule(V(2.5, 1.35, 0.5), cf * CF(0, 0, -0.2), sombre(C.orange, 0.2), "boule", { finesse = 1 })
	for i = -1, 1 do
		m.lisse:pave(V(0.16, 0.7, 0.12), cf * CF(i * 0.55, 0.05, -0.44) * tourne(0, 0, -28), sombre(C.creme, 0.2), { uni = true })
	end
end

function objets.bakery(m)
	local w, z0, z1 = 24, -1.6, 13.6
	local middle, d = (z0 + z1) / 2, z1 - z0
	m.lisse:pave(V(w - 1, 0.24, d - 1), CF(0, 0.1, middle), sombre(C.terre, 0.02), { uni = true })
	-- Carrelage qui reste au sol
	for i = 0, 21 do
		if (i * 7) % 5 ~= 2 then
			m.lisse:pave(V(1.5, 0.12, 1.5), CF(-9 + (i % 8) * 1.6, 0.27, 1 + (i // 8) * 1.6) * tourne(0, (i * 3 % 5 - 2) * 2, 0), if (i + i // 8) % 2 == 0 then sombre(C.creme, 0.14) else sombre(C.brique, 0.1), { uni = true })
		end
	end
	mur(m, CF(-8.1, 0, z0), 7.4, 1.1, { 5.4, 4, 2.6, 1.4 }, BRIQUES, 0.62, 1)
	mur(m, CF(4.4, 0, z0), 8.4, 1.1, { 1, 2.2, 1.2, 0.7 }, BRIQUES, 0.62, 2)
	mur(m, CF(-11.4, 0, middle) * tourne(0, 90, 0), d, 1.1, { 6.4, 4.6, 5.6, 4.8 }, BRIQUES, 0.62, 3)
	mur(m, CF(0, 0, z1), w, 1.1, { 5, 6.4, 4.2, 5.6, 3.6, 6.8, 7.4 }, BRIQUES, 0.62, 4)
	mur(m, CF(11.4, 0, middle + 2.4) * tourne(0, 90, 0), d - 5, 1.1, { 6.6, 4.4, 3, 1 }, BRIQUES, 0.62, 5)
	-- Le four : voûte, gueule noire cernée de claveaux, et la cheminée
	local oven = CF(7.2, 0, 9)
	m.pierre:pave(V(7.6, 2.4, 6.6), oven * CF(0, 1.2, 0.4), C.pierre, { arete = 0.16, force = 0.6 })
	m.pierre:pave(V(8.2, 0.42, 7.2), oven * CF(0, 2.55, 0.4), clair(C.pierre, 0.16), { arete = 0.1 })
	m.pierre:tour({ { 3.5, 2.7 }, { 3.4, 3.8 }, { 2.7, 5.2 }, { 1.4, 6.1 }, { 0, 6.3 } }, oven * CF(0, 0, 0.4), C.brique, { pans = 10 })
	for i = 0, 6 do
		m.pierre:pave(V(0.9, 0.85, 1.2), oven * CF(0, 3.3, -3) * tourne(0, 0, -84 + i * 28) * CF(0, 1.35, 0), choix({ sombre(C.brique, 0.12), clair(C.brique, 0.14) }, i), { haut = { 1.3, 1 }, uni = true })
	end
	m.lisse:cylindre(0.3, 2.3, oven * CF(0, 3.3, -3.35) * DEVANT, sombre(C.boisSombre, 0.7), 12, { uni = true })
	m.pierre:pave(V(3.4, 0.36, 1.1), oven * CF(0, 2.72, -3.7), clair(C.pierre, 0.22), { arete = 0.07 })
	for row = 0, 12 do
		local y = 5.4 + row * 0.72
		for k = 0, 1 do
			if row < 11 or k == 0 then
				m.pierre:pave(V(1.36, 0.68, 2.3), oven * CF((k - 0.5) * 1.4 * (if row % 2 == 0 then 1 else 0.96), y, 2.6), choix(BRIQUES, row * 2 + k * 3), if row >= 10 then { arete = 0.08 } else { uni = true })
			end
		end
	end
	-- Pelle du boulanger oubliée contre le four
	m.bois:pave(V(0.2, 7.4, 0.2), oven * CF(-4.7, 3.6, -3) * tourne(12, 0, -8), BOIS[3], { uni = true })
	m.bois:pave(V(1.5, 1.9, 0.14), oven * CF(-4.16, 7.7, -2.2) * tourne(12, 0, -8), BOIS[1], { arete = 0.05 })
	-- Charpente : une ferme entière, une autre rompue
	for i, s in { { 3.4, 1 }, { 8.6, 0.55 } } do
		local z, part = s[1], s[2]
		m.bois:pave(V(w * part, 0.6, 0.6), CF(-w * (1 - part) / 2 + 0.2, 6.9, z) * tourne(0, 0, if i == 1 then 1.5 else -7), BOIS[4], { arete = 0.09 })
		m.bois:pave(V(12.6, 0.55, 0.5), CF(-5.6, 9.6, z) * tourne(0, 0, 27), BOIS[2], { arete = 0.08 })
		if i == 1 then
			m.bois:pave(V(9, 0.55, 0.5), CF(4, 10.3, z) * tourne(0, 0, -27), BOIS[4], { arete = 0.08 })
			m.bois:pave(V(0.5, 5, 0.5), CF(0, 9.4, z), BOIS[1], { arete = 0.08 })
		end
	end
	poteau(m, CF(-11, 0.2, 3.4), 7, 0.75, 1)
	poteau(m, CF(-11, 0.2, 8.6) * tourne(0, 0, 2), 6.6, 0.75, 3)
	poteau(m, CF(10.6, 0.2, 3.4) * tourne(0, 0, -2), 7.2, 0.75, 2)
	m.bois:pave(V(0.44, 0.44, 7.4), CF(-8, 8.8, 6) * tourne(3, 0, 0), BOIS[1], { uni = true })
	pan(m, CF(-6.2, 1.4, 4) * tourne(-24, 9, -2), 7.6, 8.4, C.toit, 5)
	-- L'enseigne, sur son poteau de travers
	local post = CF(-1.6, 0, -4) * tourne(0, 8, -7)
	poteau(m, post, 6.6, 0.5, 2)
	m.bois:pave(V(4, 0.36, 0.36), post * CF(1.5, 6, 0), BOIS[2], { arete = 0.06 })
	enseigne(m, post * CF(2, 4.1, 0) * tourne(0, 0, -16))
	m.metal:tube({ post * V(0.6, 5.9, 0), post * V(0.75, 5.5, 0) }, 0.1, ROUILLE, { pans = 4, uni = true })
	m.metal:tube({ post * V(3.2, 5.9, 0), post * V(3.4, 4.8, 0) }, 0.1, ROUILLE, { pans = 4, uni = true })
	eboulis(m, { { 0.6, -3.2, 0.8 }, { 5.4, -3.6, 0.9 }, { 7.4, -2.8, 0.7 }, { 9.6, -1, 1.1 }, { 11.2, 1.6, 0.9 }, { 12.8, 4, 0.8 }, { -13, 3, 0.8 }, { 1.4, 2.4, 0.9 }, { 2.6, 6.2, 0.8 }, { -5.2, -3.4, 0.7 } }, BRIQUES, 1.7)
	planche(m, CF(8.4, 0.3, -5) * tourne(2, 14, 0), 5.4, 0.8, 1)
	planche(m, CF(-9.4, 0.3, -4.2) * tourne(0, -24, 3), 4.4, 0.7, 3)
	herbes(m, { { -13.4, 6.4, 2 }, { -12.6, -2.4, 1.8 }, { 2.4, -4.8, 1.7 }, { 11.8, -2.8, 1.9 }, { 13.2, 6.6, 2 }, { 13.2, 11.4, 1.8 }, { -6, 15.4, 1.9 }, { 4.6, 15.4, 2 }, { -0.6, 15.4, 1.6 }, { -5.8, -4.8, 1.5 }, { -13.4, 11.6, 1.7 } }, 3)
	mousses(m, { { -11.4, 5.9, 4, 1.5 }, { 3.6, 2, z0, 1.3 }, { 6, 6.3, 8.4, 1.6 }, { 1.6, 5.2, z1, 1.6 } })
	Batir.lierre(m, { { 3.4, 1.6, 1.8 }, { 2.6, 3.2, 1.8 }, { 3.4, 4.6, 1.5 }, { 1.4, 2.2, 1.4 } }, CF(-11.9, 0, middle) * tourne(0, 90, 0), nil)
end

----------------------------------------------------------------------------------------------------
-- L'étable : trois murs de pierre, deux stalles sans toit, une mangeoire renversée et des bidons rouillés

function objets.dairy(m)
	local w, d, z = 17, 11, 3
	m.lisse:pave(V(w - 1, 0.24, d - 1), CF(0, 0.1, z), sombre(C.terre, 0.06), { uni = true })
	mur(m, CF(-6, 0, z - d / 2), 5, 1, { 2.4, 3.1, 1.9, 0.8 }, PIERRES, 0.62, 13)
	mur(m, CF(6, 0, z - d / 2), 5, 1, { 0.7, 1.7, 1.2, 2.3 }, PIERRES, 0.62, 15)
	mur(m, CF(0, 0, z + d / 2), w, 1, { 3, 2.4, 1.7, 2.6, 3.1 }, PIERRES, 0.62, 17)
	mur(m, CF(-w / 2 + 0.4, 0, z) * tourne(0, 90, 0), d, 1, { 3, 2.2, 1.6, 2.4 }, PIERRES, 0.62, 19)
	mur(m, CF(w / 2 - 0.4, 0, z) * tourne(0, 90, 0), d, 1, { 2.2, 1.1, 1.7, 3 }, PIERRES, 0.62, 21)
	-- Ossature : un pignon tient encore, l'autre est à terre
	poteau(m, CF(-7.9, 0.4, z + 5.3), 8.8, 0.75, 1)
	poteau(m, CF(7.9, 0.4, z + 5.3) * tourne(0, 0, -4), 7.2, 0.75, 2)
	poteau(m, CF(-7.9, 0.4, z - 5.3) * tourne(5, 0, 3), 6.4, 0.75, 3)
	poteau(m, CF(7.7, 0.4, z - 5.3) * tourne(-6, 0, -6), 3.2, 0.75, 4)
	poteau(m, CF(-3, 0.2, z - 5.3), 5.8, 0.6, 5)
	poteau(m, CF(2.6, 0.2, z - 5.3) * tourne(0, 0, 5), 3.9, 0.6, 6)
	m.bois:pave(V(16.6, 0.65, 0.65), CF(0, 8, z + 5.3) * tourne(0, 0, -4.5), BOIS[1], { arete = 0.09, force = 0.4 })
	m.bois:pave(V(5.4, 0.5, 0.5), CF(-5.4, 6, z - 5.3) * tourne(0, 0, 5), BOIS[3], { arete = 0.07 })
	cloison(m, CF(1.4, 2.2, z + 5.1), 11, { 3, 4.8, 3.6, 5.2, 2.6, 4.4 }, 3)
	cloison(m, CF(-7.9, 1.8, z + 2.4) * tourne(0, 90, 0), 5.2, { 3.4, 4.8, 4.4 }, 5)
	-- Séparations des stalles
	for i, x in { -2.8, 2.4 } do
		poteau(m, CF(x, 0.2, z - 0.6) * tourne(0, 0, i * 6 - 9), 3.4, 0.5, i + 7)
		cloison(m, CF(x, 0.2, z + 2.2) * tourne(0, 90, 0), 5, { 3.2, 2.6, 1.6 + i * 0.4 }, i + 8)
	end
	-- Le pan de toit a glissé sur la droite
	pan(m, CF(4.4, 1.2, z - 5) * tourne(-28, -9, 3), 7.4, 9, C.sapin, 5)
	-- Mangeoire renversée et son foin moisi
	local trough = CF(-4.6, 0.5, -5.6) * tourne(0, 24, 0) * tourne(62, 0, 0)
	m.bois:pave(V(4.4, 0.2, 1.4), trough, BOIS[2], { uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(4.4, 1, 0.2), trough * CF(0, 0.5, s * 0.7) * tourne(s * 16, 0, 0), BOIS[1], { uni = true })
		m.bois:pave(V(0.2, 1, 1.4), trough * CF(s * 2.1, 0.5, 0), BOIS[3], { uni = true })
	end
	m.lisse:boule(V(2.6, 0.9, 1.9), CF(-4.2, 0.2, -7.2), sombre(C.paille, 0.22), "caillou", { graine = 6, finesse = 0 })
	-- Vieux bidons : un debout, un couché
	local rust = C.brique:Lerp(C.fer, 0.45)
	for i, at in { CF(1.5, 0, -6.2) * tourne(0, 0, 4), CF(4, 0.5, -7.4) * tourne(0, 38, 0) * tourne(0, 0, 90) } do
		m.lisse:tour({ { 0.5, 0 }, { 0.55, 0.1 }, { 0.55, 1.1 }, { 0.3, 1.5 }, { 0.3, 1.72 }, { 0.42, 1.76 }, { 0.42, 1.92 }, { 0, 1.96 } }, at, if i == 1 then rust else sombre(C.acier, 0.25), { pans = 9, force = 0.4 })
	end
	planche(m, CF(-0.6, 0.2, -4.2) * tourne(0, 32, 3), 4.2, 0.8, 2)
	planche(m, CF(6.6, 0.2, -6.4) * tourne(0, -50, 2), 3.4, 0.7, 5)
	mousses(m, { { -7.6, 3.1, z - 5.4, 1.3 }, { 0.6, 2.2, z + 5.5, 1.4 }, { 8, 2.4, z + 3, 1.2 } })
	herbes(m, { { -9.4, z - 4, 1 }, { 9.6, z + 1, 1.1 }, { -9.6, z + 4, 0.9 }, { -1, -7.6, 0.9 }, { 7.4, -5, 0.8 }, { -6.8, -4.4, 0.8 } }, 5)
end

----------------------------------------------------------------------------------------------------
-- La pâtisserie : une rotonde éventrée, son toit pointu tombé à côté, et l'enseigne au gâteau dans les herbes

function objets.pastry(m)
	local at, radius = CF(0, 0, 4), 7.4
	m.lisse:tour({ { radius, 0 }, { radius, 0.22 }, { 0, 0.24 } }, at * tourne(0, 15, 0), sombre(C.pierre, 0.16), { pans = 12, uni = true })
	-- Les pans du mur, de plus en plus bas vers la porte ; le premier est ouvert
	local wide = 2 * radius * math.tan(math.pi / 12)
	local tall = { 0, 1.6, 2.4, 3.6, 4.6, 5.2, 4.2, 5, 3.4, 2.8, 1.8, 1.1 }
	for i = 1, 11 do
		local high = tall[i + 1]
		mur(m, at * tourne(0, i * 30, 0) * CF(0, 0, -radius + 0.4), wide - 0.1, 0.9, { high, high * 0.8, (high + tall[(i + 1) % 12 + 1]) / 2 }, PIERRES, 0.62, i + 30)
		if i % 2 == 1 then
			poteau(m, at * tourne(0, i * 30 + 15, 0) * CF(0, 0.2, -radius + 0.5) * tourne(i % 3 * 3 - 3, 0, i % 4 * 3 - 4), high + 1.6, 0.6, i)
		end
	end
	-- Ce qui reste de la charpente, au fond
	for i, turn in { 120, 150, 180, 210 } do
		local spot = at * tourne(0, turn, 0)
		m.bois:tube({ spot * V(0, tall[turn // 30 + 1] - 0.4, -radius + 0.5), spot * V(0, 7.4 + i % 2 * 0.9, -3.4) }, 0.44, BOIS[i % 3 + 1], { pans = 4, uni = true })
	end
	-- Le cornet du toit, couché devant à droite, ses bardeaux roses passés
	local faded = C.rose:Lerp(C.vieuxBois, 0.55)
	local cone = CF(7.6, 1.5, -6) * tourne(0, 28, 0) * tourne(0, 0, 97)
	for i = 0, 3 do
		m.lisse:tour({ { 2.9 - i * 0.68, i * 1.25 }, { 2.3 - i * 0.68 + (if i == 3 then -0.2 else 0), (i + 1) * 1.25 } }, cone * tourne(0, i * 8, 0), if i % 2 == 0 then faded else sombre(faded, 0.12), { pans = 9, force = 0.4 })
	end
	-- L'enseigne : un vieux gâteau de bois, penché contre une pierre
	local sign = CF(-5.4, 0.9, -6.6) * tourne(0, 20, 0) * tourne(-24, 0, -9)
	m.bois:pave(V(2.8, 0.95, 0.3), sign, faded, { arete = 0.07, uni = true })
	m.bois:pave(V(1.8, 0.8, 0.3), sign * CF(0.1, 0.88, 0), sombre(C.creme, 0.22), { arete = 0.07, uni = true })
	m.lisse:boule(V(0.6, 0.6, 0.6), sign * CF(0.1, 1.6, 0), sombre(C.rouge, 0.3), "boule", { finesse = 0 })
	-- Une cuve cabossée
	m.lisse:tour({ { 0.4, 0 }, { 0.75, 0.6 }, { 0.85, 1.1 }, { 0.74, 1.1 }, { 0.6, 0.6 }, { 0, 0.3 } }, CF(-1.6, 0.6, -6.8) * tourne(-64, 30, 0), sombre(C.acier, 0.2), { pans = 9, uni = true })
	planche(m, CF(1.8, 0.3, -5.6) * tourne(2, 40, 0), 4.4, 0.8, 1)
	planche(m, CF(-9, 0.3, -1.8) * tourne(0, -60, 3), 3.6, 0.7, 3)
	eboulis(m, { { 1.6, -4.4, 0.8 }, { -2.8, -4.2, 0.7 }, { 4, -3.6, 0.9 }, { -7.6, -3, 0.9 }, { 8.6, 0.4, 0.7 }, { 1, 3, 0.8 }, { -3.4, 6, 0.7 } }, PIERRES, 1.6)
	mousses(m, { { -5.6, 3.2, 8.4, 1.4 }, { 5.2, 4, 9, 1.3 } })
	herbes(m, { { -8.8, 1, 1.5 }, { 9, 5, 1.6 }, { -3.8, -8, 1.2 }, { 3.2, -8.4, 1.3 }, { 0.4, 12.4, 1.6 }, { -7, 10, 1.4 }, { 2.6, 5, 1.3 } }, 7)
end

----------------------------------------------------------------------------------------------------
-- La grange : portiques de charpente brisée encore dressés sur leur soubassement, un vantail par terre

-- Portique à deux pentes. cf : au sol, au milieu ; parts : ce qui tient encore, { poteau gauche, droit, bas de pente gauche,
-- droit, haut gauche, droit, entrait }
local function portique(m: any, cf: CFrame, half: number, height: number, parts: { boolean }, seed: number)
	for i, s in { -1, 1 } do
		if parts[i] then
			m.bois:pave(V(0.85, height, 0.85), cf * CF(s * half, height / 2, 0), choix(BOIS, i + seed), { arete = 0.12, force = 0.5 })
			m.bois:pave(V(0.5, 3.6, 0.5), cf * CF(s * (half - 1.2), height - 1.4, 0) * tourne(0, 0, -s * 42), BOIS[2], { uni = true })
		else
			poteau(m, cf * CF(s * half, 0, 0) * tourne(0, 0, -s * 5), height * 0.42, 0.85, i + seed)
		end
		local eave, knee, ridge = V(s * (half + 0.5), height - 0.4, 0), V(s * half * 0.62, height + 4.9, 0), V(0, height + 7.6, 0)
		for k, ends in { { eave, knee }, { knee, ridge } } do
			if parts[k * 2 + i] then
				local a, b = cf * ends[1], cf * ends[2]
				local long = (b - a).Magnitude
				m.bois:pave(V(0.6, 0.6, long + 0.4), CFrame.lookAt((a + b) / 2, b), choix(BOIS, k + i + seed), { arete = 0.09 })
			end
		end
	end
	if parts[7] then
		m.bois:pave(V(half * 2, 0.7, 0.6), cf * CF(0, height - 0.3, 0), choix(BOIS, seed + 1), { arete = 0.1, force = 0.4 })
	end
end

function objets.barn(m)
	local half, d, height = 10.6, 18, 8.6
	m.lisse:pave(V(half * 2 - 1, 0.24, d - 1), CF(0, 0.1, 0), sombre(C.terre, 0.04), { uni = true })
	for _, s in { -1, 1 } do
		mur(m, CF(s * half, 0, 0) * tourne(0, 90, 0), d, 1.5, if s < 0 then { 1.9, 1.7, 1.9, 1.3, 1.8 } else { 1.6, 0.9, 1.8, 1.2, 1.9 }, PIERRES, 0.82, 6 + s)
	end
	mur(m, CF(0, 0, d / 2), half * 2, 1.5, { 1.9, 1.6, 1, 1.7, 1.9 }, PIERRES, 0.82, 3)
	mur(m, CF(-8, 0, -d / 2), 5, 1.5, { 1.9, 1.6, 0.9 }, PIERRES, 0.82, 4)
	mur(m, CF(8, 0, -d / 2), 5, 1.5, { 0.7, 1.4, 1.8 }, PIERRES, 0.82, 5)
	portique(m, CF(0, 1.2, -d / 2 + 0.2), half - 0.2, height, { true, false, true, false, false, false, false }, 1)
	portique(m, CF(0, 1.2, 0), half - 0.2, height, { true, true, true, true, true, false, true }, 2)
	portique(m, CF(0, 1.2, d / 2 - 0.2), half - 0.2, height, { true, true, true, true, true, true, true }, 3)
	-- Pannes et ce qui reste de la couverture, au fond à gauche
	m.bois:pave(V(0.55, 0.55, d / 2 + 1), CF(-half * 0.61, height + 6.2, d / 4), BOIS[1], { uni = true })
	m.bois:pave(V(0.5, 0.5, d / 2 + 0.6), CF(0, height + 8.8, d / 4) * tourne(2, 0, 0), BOIS[2], { uni = true })
	m.bois:pave(V(0.55, 0.55, d + 0.4), CF(-half + 0.1, height + 0.9, 0), BOIS[3], { arete = 0.08 })
	m.bois:pave(V(0.55, 0.55, d / 2), CF(half - 0.1, height + 0.9, d / 4) * tourne(-3, 0, 0), BOIS[1], { arete = 0.08 })
	pan(m, CF(-half - 0.4, height + 0.9, d / 4 + 0.6) * tourne(0, 90, 0) * tourne(-52, 0, 0), 8, 5.6, C.rougeSombre, 1)
	pan(m, CF(-half * 0.6, height + 6.4, d / 4 + 1.8) * tourne(0, 90, 0) * tourne(-23, 0, 0), 5.6, 5.4, C.rougeSombre, 4)
	-- Bardage : le long pan gauche et le pignon du fond
	cloison(m, CF(-half - 0.1, 1.6, 2.2) * tourne(0, 90, 0), 13, { 7, 7.6, 5, 7.4, 3.2, 1.2 }, 1)
	cloison(m, CF(-2.6, 1.6, d / 2 + 0.2), 14, { 7.6, 7.8, 6.4, 7.6, 4.4, 5.6, 2 }, 3)
	cloison(m, CF(half + 0.1, 1.4, 5.6) * tourne(0, 90, 0), 5, { 2.4, 6, 5.2 }, 5)
	-- Un vantail tombé devant, l'autre qui pend à son rail
	local leaf = CF(4.6, 0.36, -d / 2 - 1.6) * tourne(3, -16, 0)
	for i = 0, 4 do
		planche(m, leaf * CF(0, (i % 2) * 0.03, -2 + i), 6.4 - (i % 3) * 0.6, 0.92, i)
	end
	for _, x in { -2.4, 2.4 } do
		m.bois:pave(V(0.6, 0.18, 5), leaf * CF(x, 0.17, 0), sombre(C.creme, 0.18), { uni = true })
	end
	m.bois:pave(V(6.4, 0.18, 0.55), leaf * CF(0, 0.2, 0) * tourne(0, 40, 0), sombre(C.creme, 0.22), { uni = true })
	-- Foin gris, fourche rouillée et roue de charrette
	m.lisse:boule(V(6, 3.2, 5.4), CF(4.4, 0.7, 4.4), C.paille:Lerp(C.pierre, 0.3), "caillou", { graine = 3, finesse = 1 })
	m.lisse:boule(V(3.4, 1.8, 3.2), CF(1, 0.4, 5.6), C.paille:Lerp(C.pierre, 0.2), "caillou", { graine = 5, finesse = 1 })
	local fork = CF(3.6, 1.4, 3.2) * tourne(16, 20, 12)
	m.bois:cylindre(5.4, 0.22, fork * CF(0, 2.6, 0), BOIS[3], 6, { uni = true })
	local wheel = CF(-6.6, 1.75, -d / 2 - 1.5) * tourne(0, 12, 0) * tourne(12, 0, 0) * DEVANT
	m.bois:tour({ { 1.5, -0.2 }, { 1.85, -0.2 }, { 1.85, 0.2 }, { 1.5, 0.2 } }, wheel, BOIS[1], { pans = 14, boucle = true })
	m.metal:tour({ { 1.85, -0.18 }, { 1.95, -0.16 }, { 1.95, 0.16 }, { 1.85, 0.18 } }, wheel, ROUILLE, { pans = 14, uni = true, ouvert = true })
	m.bois:tour({ { 0.42, -0.35 }, { 0.42, 0.35 } }, wheel, BOIS[2], { pans = 8 })
	for i = 0, 7 do
		if i ~= 2 then
			m.bois:pave(V(0.22, 0.2, 1.2), wheel * tourne(0, i * 45, 0) * CF(0, 0, -0.95), BOIS[3], { uni = true })
		end
	end
	eboulis(m, { { half + 2, -4.4, 1.1 }, { half + 1.6, 0.8, 1.3 }, { -half - 2, -5.6, 1.2 }, { -2, -d / 2 - 1.2, 0.9 }, { 2.4, d / 2 + 2, 1.2 }, { half + 2.4, -d / 2 + 0.4, 0.9 } }, PIERRES, 1.5)
	planche(m, CF(0.6, 0.35, -4) * tourne(2, 34, 0), 7, 0.9, 2)
	planche(m, CF(-4.4, 0.4, -1.6) * tourne(0, -52, 4), 6, 0.9, 4)
	poteau(m, CF(6.6, 0.55, -5.4) * tourne(0, 28, -88), 7.4, 0.62, 2)
	herbes(m, { { -half - 2.2, -1, 2 }, { half + 2.4, 4, 2.1 }, { -half - 1.8, 6.4, 1.9 }, { half + 1.8, -7, 1.8 }, { 0.6, -d / 2 - 2, 1.5 }, { -9.6, -d / 2 - 1.9, 1.7 }, { 8.9, -d / 2 - 2, 1.8 }, { -4.8, d / 2 + 2, 2 }, { 6, d / 2 + 1.9, 1.9 }, { half + 2, 7.6, 1.8 } }, 5)
	mousses(m, { { -half, 2.1, -3.4, 1.5 }, { half, 2, 0.4, 1.5 }, { 4.6, 1.8, d / 2, 1.6 }, { -7.4, 2, -d / 2, 1.4 } })
	Batir.lierre(m, { { -7.4, 2.4, 1.9 }, { -6.6, 4.2, 1.9 }, { -7.6, 5.9, 1.7 }, { -6.8, 7.4, 1.4 }, { -5, 3, 1.5 } }, CF(-half - 0.3, 0, 0) * tourne(0, 90, 0), nil)
end

----------------------------------------------------------------------------------------------------
-- La friche d'une parcelle

local SIDE = Config.Field.size * Config.Farm.tile

-- Terre dure et herbue, ronces, chardons, souches, et les piquets de la future parcelle. graine : deux friches différentes
local function friche(m: any, graine: number)
	local random = Random.new(graine * 31)
	local half = SIDE / 2
	-- Sol : un grand polygone irrégulier, plus sombre que la pelouse, et des plaques de terre nue
	local edge = {}
	for i = 0, 27 do
		local side, t = i // 7, (i % 7) / 7
		local along, out = -half + t * SIDE, half - (i * 5 % 3) * 0.3
		edge[i + 1] = if side == 0 then P(along, -out) elseif side == 1 then P(out, along) elseif side == 2 then P(-along, out) else P(-out, -along)
	end
	m.lisse:contour(edge, 0.06, CF(0, 0.09, 0) * tourne(90, 0, 0), sombre(C.herbe, 0.13), { uni = true })
	for i = 0, 8 do
		local size = random:NextNumber(2.6, 5.4)
		local points = {}
		for k = 0, 8 do
			local angle = k * math.pi * 2 / 9
			local r = size * random:NextNumber(0.72, 1.05)
			points[k + 1] = P(math.cos(angle) * r, math.sin(angle) * r * 0.78)
		end
		local at = CF(random:NextNumber(-half + 6, half - 6), 0.12 + i * 0.006, random:NextNumber(-half + 6, half - 6))
		m.lisse:contour(points, 0.05, at * tourne(0, i * 40, 0) * tourne(90, 0, 0), if i % 3 == 0 then C.terre elseif i % 3 == 1 then sombre(C.herbe, 0.22) else clair(C.terre, 0.1), { uni = true })
	end
	local function somewhere(margin: number): (number, number)
		return random:NextNumber(-half + margin, half - margin), random:NextNumber(-half + margin, half - margin)
	end
	-- Touffes, épis secs et chardons
	for i = 1, 46 do
		local x, z = somewhere(1.6)
		local size = random:NextNumber(1.5, 2.8)
		Voirie.touffe(m.lisse, V(x, 0.1, z), size, i)
		Voirie.touffe(m.lisse, V(x + 0.6, 0.1, z - 0.5), size * 0.75, i + 20)
		if i % 3 == 0 then
			Voirie.touffe(m.lisse, V(x + 0.9, 0.1, z + 0.5), random:NextNumber(1.1, 1.7), i + 40)
			local top = V(x + random:NextNumber(-0.7, 0.7), random:NextNumber(2, 2.8), z + random:NextNumber(-0.7, 0.7))
			m.lisse:tube({ V(x, 0, z), top }, 0.09, if i % 2 == 0 then C.feuille else C.paille, { pans = 3, uni = true, ouvert = true })
			if i % 2 == 0 then
				m.lisse:tour({ { 0.1, -0.2 }, { 0.3, 0 }, { 0.22, 0.2 } }, CF(top), C.feuille, { pans = 6, uni = true })
				m.lisse:tour({ { 0.2, 0.16 }, { 0.36, 0.5 }, { 0, 0.42 } }, CF(top), C.violet, { pans = 7, uni = true })
			else
				m.lisse:tronc(0.9, 0.28, 0.1, CF(top), clair(C.paille, 0.1), 5, { uni = true })
			end
		end
	end
	-- Rochers moussus à moitié enterrés
	for i = 1, 5 do
		local x, z = somewhere(4)
		local size = random:NextNumber(1.6, 3)
		m.lisse:boule(V(size * 1.3, size, size), CF(x, size * 0.2, z) * tourne(0, i * 70, 0), choix(PIERRES, i), "rocher", { graine = i + graine, finesse = if i < 3 then 1 else 0 })
		m.lisse:boule(V(size * 0.8, size * 0.3, size * 0.6), CF(x, size * 0.62, z), MOUSSE, "feuillage", { graine = i, finesse = 0 })
	end
	-- Deux souches et un tronc couché, à débarrasser
	for i = 1, 2 do
		local x, z = somewhere(6)
		local at = CF(x, 0, z) * tourne(0, i * 80, 0)
		m.lisse:tour({ { 1.5, 0 }, { 1.2, 0.35 }, { 1.08, 1.25, C.boisClair }, { 0.62, 1.28, C.bois }, { 0.5, 1.29, C.boisClair }, { 0, 1.3 } }, at, C.tronc, { pans = 9 })
		for k = 0, 4 do
			m.lisse:tronc(1.8, 0.62, 0.18, at * tourne(0, k * 72, 0) * CF(0, 0.2, -1.6) * tourne(-78, 0, 0), sombre(C.tronc, 0.08), 5, { uni = true })
		end
		m.lisse:boule(V(1, 0.4, 0.9), at * CF(-0.7, 1.2, 0.3), MOUSSE, "feuillage", { graine = i, finesse = 0 })
	end
	do
		local x, z = somewhere(8)
		local at = CF(x, 0.62, z) * tourne(0, graine * 65, 0)
		m.lisse:tour({ { 0, -3.4 }, { 0.6, -3.4, C.boisClair }, { 0.68, -3.3 }, { 0.72, 0 }, { 0.58, 3.3 }, { 0.5, 3.4, C.boisClair }, { 0, 3.4 } }, at * tourne(0, 0, 90), C.tronc, { pans = 9 })
		m.lisse:tube({ at * V(1.2, 0.4, 0), at * V(1.7, 1.3, 0.2), at * V(1.6, 1.9, 0.5) }, 0.4, C.tronc, { pans = 5, uni = true, bout = 0.2 })
		for i = -1, 1 do
			m.lisse:boule(V(1.7, 0.5, 1.1), at * CF(i * 1.8 - 0.4, 0.62, i * 0.12), choix({ MOUSSE, C.feuille }, i + 1), "feuillage", { graine = i + 3, finesse = 0 })
			m.lisse:tour({ { 0.12, 0 }, { 0.32, 0.08 }, { 0, 0.24 } }, at * CF(i * 0.5 - 0.6, 0.1 + (i % 2) * 0.16, -0.72), C.orange, { pans = 6, uni = true })
		end
	end
	-- Ronciers : des arceaux épineux et leurs mûres
	for i = 1, 3 do
		local x, z = somewhere(5)
		m.lisse:boule(V(3.6, 1.9, 3.2), CF(x, 0.6, z), sombre(C.feuille, 0.18), "feuillage", { graine = i + graine, finesse = 0 })
		m.lisse:boule(V(2.2, 1.5, 2.2), CF(x + 1.6, 0.5, z + 0.9), sombre(C.feuille, 0.1), "feuillage", { graine = i + 5, finesse = 0 })
		for k = 0, 5 do
			local turn = CF(x, 0, z) * tourne(0, k * 60 + i * 20, 0)
			m.lisse:losange(V(0.34, 0.34, 0.34), turn * CF(1.2 + (k % 2) * 0.4, 0.95 + (k % 3) * 0.25, 0), if k % 3 == 0 then C.rouge else C.violet:Lerp(C.encre, 0.5), { uni = true })
		end
	end
	-- Piquets et ficelle qui marquent la parcelle à défricher
	for i, s in { { -1, -1 }, { 0, -1 }, { 1, -1 }, { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 } } do
		local stake = CF(s[1] * half, 0, s[2] * half) * tourne((i % 3 - 1) * 4, 0, (i * 2 % 3 - 1) * 4)
		m.lisse:pave(V(0.42, 1.7, 0.42), stake * CF(0, 0.85, 0), choix({ C.bois, C.boisClair }, i), { arete = 0.06 })
		m.lisse:pave(V(0.5, 0.34, 0.5), stake * CF(0, 1.5, 0), C.rouge, { arete = 0.05, uni = true })
		m.lisse:pave(V(0.42, 0.24, 0.42), stake * CF(0, 1.8, 0), choix({ C.bois, C.boisClair }, i), { haut = { 0.2, 0.2 }, uni = true })
	end
	for turn = 0, 3 do
		local side = tourne(0, turn * 90, 0)
		for _, s in { -1, 1 } do
			m.lisse:tube({ side * V(0, 1.2, half), side * V(s * half * 0.5, 0.86, half), side * V(s * half, 1.2, half) }, 0.09, C.creme, { pans = 3, uni = true, ouvert = true })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Pose

-- Ce qu'on ne traverse pas : { x, z, largeur, hauteur, profondeur }
local MASSES: { [string]: { { number } } } = {
	tank = { { 0.4, 2.2, 8, 9, 7.4 } },
	coop = { { 0, 0.5, 16.4, 11, 12.4 } },
	mill = { { 0, 0, 14.6, 14, 14.6 }, { -6.6, -7.8, 7, 5, 4 } },
	bakery = { { 0, 6, 24.4, 14, 16.4 } },
	barn = { { 0, 0, 23, 14, 20 } },
	dairy = { { 0, 2.6, 17.4, 9, 11.4 } },
	pastry = { { 0, 4, 14.5, 6, 14.5 } },
}

-- Ruine d'un bâtiment pas encore racheté. base : au sol, au centre du bâtiment, façade vers -Z
function Ruines.build(parent: Instance, key: string, base: CFrame): Model
	local model = Bloc.model(parent, key .. "Ruine")
	Bloc.moule(model, "ruine:" .. key, base, objets[key], { fondre = TOUT })
	for _, mass in MASSES[key] do
		Bloc.mur(model, V(mass[3], mass[4], mass[5]), base * CF(mass[1], mass[4] / 2, mass[2]), Enum.Material.Wood)
	end
	model.WorldPivot = base
	return model
end

-- Parcelle pas encore défrichée. center : au sol, au milieu ; seed : la varie d'une parcelle à l'autre
function Ruines.friche(parent: Instance, center: CFrame, seed: number): Model
	local model = Bloc.model(parent, "Friche")
	local graine = seed % 2 + 1
	Bloc.moule(model, "friche:" .. graine, center * tourne(0, (seed // 2 % 4) * 90, 0), function(m)
		friche(m, graine)
	end, { fondre = { "bois" }, ombre = false })
	model.WorldPivot = center
	return model
end

Ruines.ORDRE = { "tank", "coop", "mill", "bakery", "dairy", "pastry", "barn" }

return Ruines
