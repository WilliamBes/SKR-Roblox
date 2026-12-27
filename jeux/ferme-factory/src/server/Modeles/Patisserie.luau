-- La pâtisserie, sous quatre allures selon la part des améliorations achetées : une cabane à gâteaux sous un toit nappé de
-- crème, un salon rond au toit pointu, un gâteau à deux étages, puis la pièce montée, trois étages, deux tourelles et une
-- cerise géante. Rondeurs, rose et menthe : on ne la confond pas avec la boulangerie. Devant, à gauche, un batteur par fournée
-- menée en même temps ; à droite, une table sous son parasol.
-- base : au sol, au centre du bâtiment, façade vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Logos = require(script.Parent.Logos)
local Roues = require(script.Parent.Roues)

local Patisserie = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne

local ROSE = clair(C.rose, 0.08)
local MENTHE = clair(C.turquoise, 0.35)
local CREME = clair(C.creme, 0.6)
local GENOISE = C.paille:Lerp(C.creme, 0.5)
local CHOCOLAT = C.boisSombre
local FONDRE = { "pierre", "metal", "terre", "toit", "mur" }
local TOUT = { "bois", "pierre", "metal", "terre", "toit", "mur" }
local PANS = 12 -- côtés des étages ronds : un pan tous les 30 degrés, dont un devant

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

-- Point { x, y } d'une façade
local function sur(face: { any }, x: number, y: number): CFrame
	return (face[1] :: CFrame) * CF(x, y, 0)
end

----------------------------------------------------------------------------------------------------
-- Les gâteaux

-- Gâteau rond à plusieurs étages : génoise, nappage qui coule, roses de crème et cerise. cf : dessous ; s : son diamètre
local function gateau(m: any, cf: CFrame, s: number, tiers: number, glaze: Color3)
	local y = 0
	for tier = 1, tiers do
		local r, h = s * 0.5 * (1 - (tier - 1) * 0.3), s * 0.3
		local at = cf * CF(0, y, 0)
		m.lisse:tour({ { r * 0.94, 0 }, { r * 0.94, h * 0.7 }, { r, h * 0.7, glaze }, { r, h * 0.92, glaze }, { r * 0.86, h, glaze }, { 0, h, glaze } }, at, if tier % 2 == 1 then GENOISE else clair(GENOISE, 0.4), { pans = 10, uni = true })
		for i = 0, 4 do
			local side = at * tourne(0, i * 72 + tier * 20, 0)
			m.lisse:pave(V(r * 0.26, h * (0.36 + (i % 2) * 0.16), r * 0.1), side * CF(0, h * 0.56, -r * 0.93), glaze, { arete = r * 0.03, uni = true })
			if tier == tiers then
				m.lisse:losange(V(r * 0.36, r * 0.34, r * 0.36), side * CF(0, h + r * 0.06, -r * 0.6), CREME, { uni = true })
			end
		end
		y += h
	end
	m.lisse:boule(V(s, s, s) * 0.17, cf * CF(0, y + s * 0.06, 0), C.rouge, "boule", { finesse = 0 })
end

-- Part de gâteau, la pointe vers -Z
local function part(m: any, cf: CFrame, s: number, glaze: Color3)
	local shape = { Vector2.new(-0.32 * s, -0.4 * s), Vector2.new(0.32 * s, -0.4 * s), Vector2.new(0, 0.5 * s) }
	m.lisse:contour(shape, 0.34 * s, cf * CF(0, 0.17 * s, 0) * tourne(-90, 0, 0), GENOISE, { uni = true })
	m.lisse:contour(shape, 0.1 * s, cf * CF(0, 0.38 * s, 0) * tourne(-90, 0, 0), glaze, { uni = true })
	m.lisse:boule(V(0.2, 0.2, 0.2) * s, cf * CF(0, 0.5 * s, 0.16 * s), C.rouge, "boule", { finesse = 0 })
end

-- Vitrine garnie, trois plateaux de gâteaux. cf : au bas, sur le mur
local function vitrine(m: any, cf: CFrame, width: number, height: number, frame: Color3)
	m.lisse:pave(V(width, height, 0.1), cf * CF(0, height / 2, -0.12), sombre(C.rose, 0.45), { uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.4, height + 0.4, 1.5), cf * CF(s * (width / 2 + 0.16), height / 2, -0.62), frame, { arete = 0.08, uni = true })
	end
	m.bois:pave(V(width + 1, 0.42, 1.7), cf * CF(0, height + 0.12, -0.68), frame, { arete = 0.09, uni = true })
	m.bois:pave(V(width + 1, 0.4, 1.9), cf * CF(0, 0, -0.76), frame, { arete = 0.09, uni = true })
	m.bois:pave(V(width, 0.14, 0.95), cf * CF(0, height * 0.56, -0.58), CREME, { uni = true })
	local n = math.max(2, math.floor(width / 1.35))
	for i = 0, n - 1 do
		local x = -width / 2 + (i + 0.5) * width / n
		gateau(m, cf * CF(x, 0.2, -0.82), 1.02, 1 + i % 2, choix({ ROSE, CHOCOLAT, MENTHE }, i))
		if i % 2 == 0 then
			part(m, cf * CF(x, height * 0.56 + 0.07, -0.6) * tourne(0, 30, 0), 0.82, choix({ CREME, ROSE }, i // 2))
		else
			gateau(m, cf * CF(x, height * 0.56 + 0.07, -0.58), 0.74, 1, choix({ C.jaune, ROSE }, i // 2))
		end
	end
end

-- Bougie géante qui éclaire. cf : à son pied
local function bougie(m: any, cf: CFrame, height: number, color: Color3)
	m.lisse:tour({ { 0.3, 0 }, { 0.3, height }, { 0.12, height + 0.08 }, { 0, height + 0.08 } }, cf, color, { pans = 8, uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(0.66, 0.14, 0.66), cf * CF(0, height * (0.2 + i * 0.28), 0) * tourne(14, i * 40, 0), CREME, { uni = true })
	end
	m.lumiere:tour({ { 0.05, 0.1 }, { 0.22, 0.32 }, { 0.12, 0.62 }, { 0, 0.88 } }, cf * CF(0, height, 0), C.lampe, { pans = 6, uni = true })
end

-- Cerise et sa queue. cf : dessous ; s : son diamètre
local function cerise(m: any, cf: CFrame, s: number)
	m.lisse:boule(V(s, s * 0.94, s), cf * CF(0, s * 0.47, 0), C.rouge, "boule", { finesse = 1 })
	m.lisse:losange(V(s * 0.22, s * 0.34, s * 0.1), cf * CF(-s * 0.24, s * 0.66, -s * 0.4) * tourne(0, 0, 24), clair(C.rouge, 0.7), { uni = true })
	m.lisse:tube({ cf * V(0, s * 0.88, 0), cf * V(s * 0.08, s * 1.2, 0), cf * V(s * 0.34, s * 1.46, 0) }, s * 0.08, C.sapin, { pans = 5, uni = true })
	m.lisse:losange(V(s * 0.56, s * 0.1, s * 0.3), cf * CF(s * 0.6, s * 1.44, 0) * tourne(0, 0, -14), C.feuille, { uni = true })
end

----------------------------------------------------------------------------------------------------
-- Étages ronds

-- Le milieu du pan i, au pied du mur, tourné vers dehors
local function pan(at: CFrame, radius: number, i: number): CFrame
	return at * tourne(0, i * 360 / PANS, 0) * CF(0, 0, -radius * math.cos(math.pi / PANS))
end

-- Nappage qui déborde d'un étage : un bourrelet, et des coulures de trois longueurs
local function nappage(m: any, at: CFrame, radius: number, y: number, color: Color3, long: number)
	local drum = at * tourne(0, 180 / PANS, 0)
	m.lisse:tour({ { radius, y - 0.3 }, { radius + 0.36, y - 0.2 }, { radius + 0.42, y + 0.15 }, { radius + 0.2, y + 0.42 }, { radius - 0.7, y + 0.5 } }, drum, color, { pans = PANS, uni = true, ouvert = true })
	local wide = 2 * radius * math.tan(math.pi / PANS)
	local n = math.max(2, math.round(wide / 1.15))
	for i = 0, PANS - 1 do
		for k = 0, n - 1 do
			local drip = long * (0.45 + ((i * 5 + k * 3) % 4) * 0.2)
			m.lisse:pave(V(wide / n * 0.62, drip, 0.34), pan(at, radius, i) * CF((k + 0.5) * wide / n - wide / 2, y - drip / 2 - 0.1, -0.12), color, { arete = 0.13, uni = true })
		end
	end
end

-- Étage rond de y0 à y1 : mur, montants aux angles, filet au pied. trim : couleur des montants
local function etage(m: any, at: CFrame, radius: number, y0: number, y1: number, wall: Color3, trim: Color3)
	local drum = at * tourne(0, 180 / PANS, 0)
	m.mur:tour({ { radius, y0 }, { radius, y1 }, { 0, y1 } }, drum, wall, { pans = PANS, force = 0.3, ouvert = true })
	for i = 0, PANS - 1 do
		m.bois:pave(V(0.5, y1 - y0, 0.4), drum * tourne(0, i * 360 / PANS, 0) * CF(0, (y0 + y1) / 2, -radius + 0.04), trim, { axe = 2, arete = 0.08, uni = true })
	end
	m.lisse:tour({ { radius + 0.02, y0 }, { radius + 0.22, y0 + 0.06 }, { radius + 0.22, y0 + 0.4 }, { radius + 0.02, y0 + 0.48 } }, drum, trim, { pans = PANS, uni = true, ouvert = true })
end

-- Socle de pierre d'un étage au sol
local function socle(m: any, at: CFrame, radius: number, height: number)
	m.pierre:tour({ { radius + 0.5, 0 }, { radius + 0.4, height - 0.2 }, { radius + 0.1, height } }, at * tourne(0, 180 / PANS, 0), C.pierre, { pans = PANS, force = 0.5 })
	for i = 0, PANS - 1 do
		Batir.briques(m.pierre, { { -1.2 + (i % 3) * 0.5, 0.45 }, { 0.9 - (i % 2) * 0.6, 0.85 } }, pan(at, radius + 0.42, i), choix({ C.pierre, clair(C.pierre, 0.12), sombre(C.pierre, 0.08) }, i), Vector2.new(0.95, 0.42))
	end
end

-- Roses de crème tout autour d'une terrasse
local function roses(m: any, at: CFrame, radius: number, y: number, count: number, colors: { Color3 })
	for i = 0, count - 1 do
		local spot = at * tourne(0, (i + 0.5) * 360 / count, 0) * CF(0, y, -radius)
		m.lisse:tour({ { 0.5, 0 }, { 0.56, 0.2 }, { 0.3, 0.52 }, { 0.32, 0.58 }, { 0, 0.92 } }, spot, choix(colors, i), { pans = 7, uni = true })
	end
end

-- Perron arrondi devant la porte
local function perron(m: any, cf: CFrame, width: number)
	for i = 0, 1 do
		m.pierre:pave(V(width + 1.6 - i * 1.2, 0.34, 2.2 - i * 0.9), cf * CF(0, 0.17 + i * 0.34, -1 + i * 0.4), clair(C.pierre, 0.15 + i * 0.1), { arete = 0.1, uni = true })
	end
end

-- Enseigne : le gâteau dans son rond, sous un fronton
local function enseigne(m: any, cf: CFrame, size: number, trim: Color3)
	m.lisse:cylindre(0.3, size + 0.5, cf * Roues.DEVANT, trim, 14, { uni = true })
	Logos.pastille(m, "cake", cf * CF(0, 0, -0.16), size)
end

----------------------------------------------------------------------------------------------------
-- Les quatre allures

local CENTRE = CF(0, 0, 5)
local allures: { (any) -> () } = {}

-- Cabane à gâteaux : planches crème, toit rose nappé, guichet sous un auvent
allures[1] = function(m)
	local w, d, stone, top = 15, 10, 1, 6.4
	Batir.soubassement(m, w, d, stone, CENTRE)
	local roof = { { 0, 5.4 }, { d / 2 + 1.1, 0 } }
	Batir.noyau(m, w, d, stone, top, roof, CENTRE, sombre(GENOISE, 0.3))
	local faces = Batir.faces(w, d, CENTRE)
	for _, face in faces do
		Batir.planches(m.bois, face[2], top - stone, (face[1] :: CFrame) * CF(0, stone, 0), CREME, { large = 1.05, sombre = GENOISE })
		local half = (face[2] :: number) / 2
		Batir.poutre(m, { -half, top - 0.3 }, { half, top - 0.3 }, 0.5, face[1], MENTHE)
	end
	Batir.angles(m, w, d, top - 0.2, CENTRE, MENTHE, 0.7)
	local ridge = Batir.comble(m, w, d, top, roof, CENTRE, ROSE, { pignon = { m.bois, CREME }, rangs = 6, large = 1.4, debord = 0.9, rives = CREME, faite = CREME })
	-- La crème coule du faîte et des deux gouttières
	local pitch = math.deg(math.atan2(5.4, d / 2 + 1.1))
	for _, s in { -1, 1 } do
		local slope = CENTRE * CF(0, ridge, 0) * tourne(0, if s < 0 then 0 else 180, 0) * tourne(-pitch, 0, 0)
		for i = 0, 11 do
			local long = 0.9 + (i * 5 % 4) * 0.42
			m.lisse:pave(V(1.02, 0.34, long), slope * CF(-7.4 + i * 1.345, 0.12, -long / 2), CREME, { arete = 0.13, uni = true })
		end
	end
	cerise(m, CENTRE * CF(0, ridge + 0.1, 0), 1.7)
	local front = faces[1]
	Batir.porte(m, sur(front, -4.3, 0), 2.6, 4.5, { couleur = MENTHE, cintre = true, marche = true, vitre = true })
	vitrine(m, sur(front, 2.4, 1.9), 6, 2.6, MENTHE)
	Batir.auvent(m, sur(front, 2.4, 5.9) * CF(0, 0, -0.1), 7.4, 2.8, 1.2, ROSE)
	enseigne(m, sur(front, -4.3, 6.6) * CF(0, 0, -1.9), 2, MENTHE)
	Batir.lanterne(m, sur(front, -6.5, 4.4), 0.85)
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], 0, 3.9), 2, 2, { cadre = CREME, volets = MENTHE, fleurs = i })
		Batir.fenetre(m, sur(faces[i], 0, 8.4), 1.3, 1.3, { appui = false, cadre = MENTHE })
	end
	for _, x in { -4, 0, 4 } do
		Batir.fenetre(m, sur(faces[3], x, 3.9), 1.8, 2, { cadre = CREME, volets = if x == 0 then nil else MENTHE, fleurs = if x == 0 then 2 else nil })
	end
	Batir.cheminee(m, CENTRE * CF(4.6, top + 1.6, 2.4), V(1.6, 4.4, 1.6), C.brique, 1)
end

-- Porte, vitrines et fenêtres de l'étage du bas d'une pâtisserie ronde
local function devanture(m: any, radius: number, trim: Color3, high: number)
	local door = pan(CENTRE, radius, 0)
	perron(m, door, 3)
	Batir.porte(m, door, 2.9, 4.8, { couleur = trim, cintre = true, vitre = true })
	for _, i in { -1, 1 } do
		local face = pan(CENTRE, radius, i)
		vitrine(m, face * CF(0, 1.7, 0), 2 * radius * math.tan(math.pi / PANS) - 1.5, 2.7, trim)
		Batir.auvent(m, face * CF(0, high, -0.1), 2 * radius * math.tan(math.pi / PANS) - 0.2, 2.4, 1, ROSE)
	end
	for i = 2, PANS - 2 do
		Batir.fenetre(m, pan(CENTRE, radius, i) * CF(0, 3.9, 0), 1.9, 2.5, { cintre = true, cadre = CREME, fleurs = if i % 2 == 0 then i else nil })
	end
end

-- Salon de thé rond, son toit pointu comme un cornet et sa cerise
allures[2] = function(m)
	local radius, top = 8, 7.2
	socle(m, CENTRE, radius, 1.2)
	etage(m, CENTRE, radius, 1.1, top, CREME, MENTHE)
	devanture(m, radius, MENTHE, 6.3)
	Batir.fleche(m, radius + 1.3, 8.6, PANS, CENTRE * CF(0, top, 0) * tourne(0, 180 / PANS, 0), ROSE)
	nappage(m, CENTRE, radius + 0.7, top + 0.1, CREME, 1.3)
	-- Chapeau de crème au sommet
	m.lisse:tour({ { 2.6, 0 }, { 2.7, 0.4 }, { 1.7, 1.5 }, { 1.8, 1.7 }, { 0.9, 2.8 }, { 0, 3 } }, CENTRE * CF(0, top + 6, 0), CREME, { pans = PANS, uni = true })
	cerise(m, CENTRE * CF(0, top + 8.6, 0), 1.9)
	enseigne(m, pan(CENTRE, radius, 0) * CF(0, 7.4, -1.5), 2.3, MENTHE)
	for _, s in { -1, 1 } do
		Batir.lanterne(m, pan(CENTRE, radius, 0) * CF(s * 1.9, 4.6, 0), 0.8)
	end
end

-- Gâteau à deux étages, bougies sur la terrasse
allures[3] = function(m)
	local low, high, floor, top = 8.8, 6.1, 7, 12.6
	socle(m, CENTRE, low, 1.2)
	etage(m, CENTRE, low, 1.1, floor, CREME, MENTHE)
	etage(m, CENTRE, high, floor, top, GENOISE, CHOCOLAT)
	devanture(m, low, MENTHE, 6)
	nappage(m, CENTRE, low, floor, ROSE, 1.3)
	m.lisse:tour({ { low, floor + 0.42 }, { 0, floor + 0.44 } }, CENTRE * tourne(0, 180 / PANS, 0), ROSE, { pans = PANS, uni = true, ouvert = true })
	roses(m, CENTRE, low - 0.75, floor + 0.4, PANS, { CREME, clair(C.rose, 0.6) })
	for i = 0, PANS - 1 do
		Batir.fenetre(m, pan(CENTRE, high, i) * CF(0, 10, 0), 1.4, 2.2, { cintre = true, cadre = CREME, appui = false })
		if i % 2 == 1 then
			bougie(m, CENTRE * tourne(0, i * 30, 0) * CF(0, floor + 0.4, -low + 0.8), 2, choix({ MENTHE, C.jaune, C.rouge }, i // 2))
		end
	end
	Batir.fleche(m, high + 0.9, 4.6, PANS, CENTRE * CF(0, top + 0.1, 0) * tourne(0, 180 / PANS, 0), MENTHE)
	nappage(m, CENTRE, high + 0.4, top + 0.1, CHOCOLAT, 1.5)
	m.lisse:tour({ { 2.1, 0 }, { 2.2, 0.4 }, { 1.3, 1.3 }, { 1.4, 1.5 }, { 0, 2.4 } }, CENTRE * CF(0, top + 3, 0), CREME, { pans = PANS, uni = true })
	cerise(m, CENTRE * CF(0, top + 5, 0), 2.3)
	enseigne(m, pan(CENTRE, low, 0) * CF(0, 7.5, -0.8), 2.6, CHOCOLAT)
	for _, s in { -1, 1 } do
		Batir.lanterne(m, pan(CENTRE, low, 0) * CF(s * 2, 4.7, 0), 0.9)
	end
end

-- Tourelle ronde au toit de sucre d'orge
local function tourelle(m: any, at: CFrame, height: number, gold: Color3)
	local r = 2.1
	local drum = at * tourne(0, 22.5, 0)
	m.pierre:tour({ { r + 0.4, 0 }, { r + 0.3, 1.1 }, { r, 1.2 } }, drum, C.pierre, { pans = 8 })
	m.mur:tour({ { r, 1.1 }, { r, height } }, drum, clair(C.rose, 0.72), { pans = 8, ouvert = true, force = 0.3 })
	for _, y in { height * 0.36, height * 0.68 } do
		m.lisse:tour({ { r, y - 0.2 }, { r + 0.2, y - 0.12 }, { r + 0.2, y + 0.12 }, { r, y + 0.2 } }, drum, gold, { pans = 8, uni = true, ouvert = true })
	end
	for _, turn in { 0, 90, -90, 180 } do
		local face = at * tourne(0, turn, 0) * CF(0, 0, -r * math.cos(math.pi / 8))
		Batir.fenetre(m, face * CF(0, height * 0.52, 0), 0.95, 1.9, { cintre = true, cadre = CREME, appui = false })
		Batir.fenetre(m, face * CF(0, height * 0.84, 0), 0.95, 1.4, { cintre = true, cadre = CREME, appui = false })
	end
	-- Le toit, une torsade rose et crème
	for i = 0, 5 do
		local a, b = (r + 0.8) * (1 - i / 6), (r + 0.8) * (1 - (i + 1) / 6)
		m.lisse:tour({ { a + 0.14, i * 0.95 }, { b + 0.1, (i + 1) * 0.95 } }, at * CF(0, height, 0) * tourne(0, i * 9, 0), if i % 2 == 0 then ROSE else CREME, { pans = 8, uni = true })
	end
	m.lisse:boule(V(0.9, 0.9, 0.9), at * CF(0, height + 5.9, 0), gold, "boule", { finesse = 0 })
end

-- La pièce montée : trois étages, deux tourelles, filets d'or
allures[4] = function(m)
	local r1, r2, r3, y1, y2, y3 = 9.2, 6.7, 4.2, 7, 12.4, 17
	local gold = C.jaune
	socle(m, CENTRE, r1, 1.2)
	etage(m, CENTRE, r1, 1.1, y1, CREME, gold)
	etage(m, CENTRE, r2, y1, y2, clair(C.rose, 0.72), CREME)
	etage(m, CENTRE, r3, y2, y3, CREME, gold)
	devanture(m, r1, MENTHE, 6)
	for _, tier in { { r1, y1, ROSE }, { r2, y2, MENTHE }, { r3, y3, ROSE } } :: { any } do
		nappage(m, CENTRE, tier[1], tier[2], tier[3], 1.4)
		m.lisse:tour({ { tier[1], tier[2] + 0.42 }, { 0, tier[2] + 0.44 } }, CENTRE * tourne(0, 180 / PANS, 0), tier[3], { pans = PANS, uni = true, ouvert = true })
	end
	roses(m, CENTRE, r1 - 0.7, y1 + 0.4, PANS, { CREME, gold })
	roses(m, CENTRE, r2 - 0.65, y2 + 0.4, PANS, { CREME, clair(C.rose, 0.5) })
	for i = 0, PANS - 1 do
		Batir.fenetre(m, pan(CENTRE, r2, i) * CF(0, 9.9, 0), 1.6, 2.2, { cintre = true, cadre = gold, appui = false })
		if i % 2 == 0 then
			Batir.fenetre(m, pan(CENTRE, r3, i) * CF(0, 14.8, 0), 1.1, 2, { cintre = true, cadre = CREME, appui = false })
		else
			bougie(m, CENTRE * tourne(0, i * 30, 0) * CF(0, y1 + 0.4, -r1 + 0.75), 2.2, choix({ C.rouge, MENTHE, gold }, i // 2))
			bougie(m, CENTRE * tourne(0, i * 30, 0) * CF(0, y2 + 0.4, -r2 + 0.7), 1.6, choix({ gold, C.rouge, MENTHE }, i // 2))
		end
	end
	-- Couronne de crème et la cerise géante
	m.lisse:tour({ { 3.3, 0 }, { 3.4, 0.5 }, { 2.2, 1.7 }, { 2.3, 1.9 }, { 1.3, 2.7 }, { 0, 2.8 } }, CENTRE * CF(0, y3 + 0.3, 0), CREME, { pans = PANS, uni = true })
	cerise(m, CENTRE * CF(0, y3 + 2.7, 0), 3)
	for _, s in { -1, 1 } do
		tourelle(m, CF(s * 9.7, 0, 1.2), 11, gold)
		Batir.fanions(m, V(s * 8.2, 12, -0.4), V(s * 1.6, 10.6, 5 - r2 - 0.5), 0.9, { C.rouge, gold, C.turquoise }, 5)
		Batir.lanterne(m, pan(CENTRE, r1, 0) * CF(s * 2.1, 4.7, 0), 0.95)
	end
	enseigne(m, pan(CENTRE, r1, 0) * CF(0, 7.7, -0.8), 3, gold)
end

----------------------------------------------------------------------------------------------------
-- Devant la boutique

-- Batteur sur son établi : cuve de fer-blanc, bras rabattu, fouet dans la crème. Origine : au sol
local function batteur(color: Color3): (any) -> ()
	return function(m: any)
		-- L'établi
		m.bois:pave(V(2.3, 0.26, 2), CF(0, 1.7, 0), C.boisClair, { arete = 0.06, uni = true })
		for _, x in { -0.92, 0.92 } do
			for _, z in { -0.76, 0.76 } do
				m.bois:pave(V(0.26, 1.6, 0.26), CF(x, 0.8, z), CREME, { axe = 2, arete = 0.05, uni = true })
			end
		end
		m.bois:pave(V(1.9, 0.12, 1.6), CF(0, 0.55, 0), C.bois, { uni = true })
		Annexes.sac(m, CF(-0.4, 0.6, 0) * tourne(0, 20, 0), V(0.9, 0.95, 0.75), C.paille:Lerp(C.creme, 0.45), C.rouge)
		-- Le batteur
		local at = CF(0, 1.83, 0)
		m.lisse:pave(V(1, 0.26, 1.7), at * CF(0, 0.13, 0), color, { arete = 0.09, uni = true })
		m.lisse:pave(V(0.62, 1.5, 0.52), at * CF(0, 0.9, 0.56), color, { arete = 0.12, uni = true })
		m.lisse:pave(V(0.78, 0.7, 1.75), at * CF(0, 1.85, -0.05), color, { axe = 3, arete = 0.2, uni = true })
		m.lisse:pave(V(0.82, 0.12, 1.5), at * CF(0, 1.72, -0.05), C.acier, { arete = 0.03, uni = true })
		m.lisse:tour({ { 0.18, 0 }, { 0.12, 0.12 } }, at * CF(0.39, 1.9, 0.5) * tourne(0, 0, -90), C.rouge, { pans = 8, uni = true })
		m.lisse:cylindre(0.4, 0.3, at * CF(0, 1.36, -0.46), C.acier, 8, { uni = true })
		for i = 0, 2 do
			m.lisse:pave(V(0.44, 0.5, 0.05), at * CF(0, 0.98, -0.46) * tourne(0, i * 60, 0), clair(C.acier, 0.3), { uni = true })
		end
		m.lisse:tour({ { 0.3, 0 }, { 0.36, 0.08 }, { 0.62, 0.5 }, { 0.66, 0.86 }, { 0.72, 0.88 }, { 0.72, 0.94 }, { 0.6, 0.94 }, { 0.56, 0.78, CREME }, { 0.2, 0.92, CREME }, { 0, 0.9, CREME } }, at * CF(0, 0.26, -0.46), clair(C.acier, 0.15), { pans = 10, uni = true })
	end
end

-- Terrasse : table ronde, deux tabourets, une part de gâteau et le parasol rayé. Origine : au sol
local function terrasse(m: any)
	m.metal:tour({ { 0.8, 0 }, { 0.7, 0.14 }, { 0.14, 0.24 }, { 0.12, 2.1 } }, CFrame.identity, C.fer, { pans = 8, uni = true })
	m.lisse:tour({ { 1.5, 2.1 }, { 1.56, 2.18 }, { 1.5, 2.28 }, { 0, 2.28 } }, CFrame.identity, CREME, { pans = 12, uni = true })
	m.bois:pave(V(0.2, 5.4, 0.2), CF(0, 4.8, 0), C.boisClair, { axe = 2, uni = true })
	for i = 0, 7 do
		local a, b = math.rad(i * 45), math.rad((i + 1) * 45)
		local rim = 3
		m.lisse:face({ V(0, 7.7, 0), V(math.cos(a) * rim, 6.5, math.sin(a) * rim), V(math.cos(b) * rim, 6.5, math.sin(b) * rim) }, V(0, 1, 0), if i % 2 == 0 then ROSE else CREME)
		m.lisse:face({ V(0, 7.62, 0), V(math.cos(a) * rim, 6.42, math.sin(a) * rim), V(math.cos(b) * rim, 6.42, math.sin(b) * rim) }, V(0, -1, 0), sombre(if i % 2 == 0 then ROSE else CREME, 0.16))
		m.lisse:pave(V(2.2, 0.42, 0.1), tourne(0, -(i + 0.5) * 45 + 90, 0) * CF(0, 6.34, -rim * math.cos(math.pi / 8)), if i % 2 == 0 then ROSE else CREME, { uni = true })
	end
	m.lisse:boule(V(0.44, 0.44, 0.44), CF(0, 7.8, 0), C.rouge, "boule", { finesse = 0 })
	part(m, CF(-0.8, 2.3, -0.4) * tourne(0, 40, 0), 0.8, ROSE)
	gateau(m, CF(0.75, 2.3, 0.2), 0.9, 2, CHOCOLAT)
	for _, s in { -1, 1 } do
		local at = CF(s * 2.2, 0, -0.5)
		m.lisse:tour({ { 0.6, 1.3 }, { 0.66, 1.4 }, { 0.6, 1.6 }, { 0, 1.62 } }, at, MENTHE, { pans = 9, uni = true })
		for i = 0, 2 do
			m.bois:tube({ at * tourne(0, i * 120, 0) * V(0, 1.3, -0.3), at * tourne(0, i * 120, 0) * V(0, 0, -0.62) }, 0.16, C.boisClair, { pans = 4, uni = true })
		end
	end
end

local function eclairer(parts: { [string]: BasePart })
	if parts.verre then
		parts.verre:AddTag("Fenetre")
	end
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
end

local COULEURS = { C.rouge, MENTHE, C.jaune, ROSE, C.bleu }
-- Où se posent les batteurs : { x, z }
local ETABLIS = { { -4.7, -7.6 }, { -7.4, -7.6 }, { -10.1, -7.6 }, { -6, -10.4 }, { -8.8, -10.4 } }
-- Rayon et hauteur du mur du bas, à chaque allure ronde
local RONDS: { [number]: { number } } = { [2] = { 8, 15 }, [3] = { 8.8, 15 }, [4] = { 9.2, 19 } }
-- Où se pose la baie des rouages : { x, hauteur du milieu, z, degrés, taille }
local BAIES = { { 7.5, 3.8, 3.2, 90, 0.5 }, { 6.8, 4, 0.9, 60, 0.5 }, { 7.5, 4.1, 0.6, 60, 0.52 }, { 9.3, 4.2, 5, 90, 0.52 } }

function Patisserie.build(model: Instance, base: CFrame, ranks: { [string]: number }, look: number)
	eclairer(Bloc.moule(model, "patisserie:" .. look, base, allures[look], { fondre = FONDRE }))
	local round = RONDS[look]
	if round then
		-- Deux pavés croisés suivent le rond d'assez près
		local side = round[1] * 1.44
		for i = 0, 1 do
			Bloc.mur(model, V(side, round[2], side), base * CENTRE * CF(0, round[2] / 2, 0) * tourne(0, i * 45, 0), Enum.Material.Wood)
		end
	else
		Bloc.mur(model, V(15.2, 9, 10.2), base * CENTRE * CF(0, 4.5, 0), Enum.Material.Wood)
	end
	if look == 4 then
		for _, s in { -1, 1 } do
			Bloc.mur(model, V(4, 11, 4), base * CF(s * 9.7, 5.5, 1.2), Enum.Material.Wood)
		end
	end
	for i = 1, math.min(1 + (ranks.mixers or 0), #ETABLIS) do
		local spot = ETABLIS[i]
		local cf = base * CF(spot[1], 0, spot[2]) * tourne(0, (i * 7 % 5) * 4 - 8, 0)
		Bloc.moule(model, "patisserie:batteur" .. i, cf, batteur(COULEURS[i]), { fondre = TOUT })
		Bloc.mur(model, V(2.3, 3.6, 2), cf * CF(0, 1.8, 0), Enum.Material.Wood)
	end
	local table_ = base * CF(6.6, 0, -8.6)
	Bloc.moule(model, "patisserie:terrasse", table_, terrasse, { fondre = TOUT })
	Bloc.mur(model, V(2.4, 2.3, 2.4), table_ * CF(0, 1.15, 0), Enum.Material.Wood)

	Annexes.reserve(model, base * CF(-15.4, 0, 5.2), ranks.input or 0)
	Annexes.sortie(model, base * CF(15.1, 0, 7.4), ranks.output or 0)
	Annexes.presse(model, base * CF(15, 0, -5.4), ranks.compactor or 0)
	local bay = BAIES[look]
	Annexes.rouages(model, base * CF(bay[1], bay[2], bay[3]) * tourne(0, -bay[4], 0), ranks.speed or 0, bay[5])
	Annexes.honneur(model, base * CF(-14, 0, -11.2) * tourne(0, -14, 0), ranks.worker or 0)
end

return Patisserie
