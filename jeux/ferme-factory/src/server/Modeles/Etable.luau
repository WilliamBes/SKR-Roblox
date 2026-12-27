-- L'étable, sous quatre allures selon la part des améliorations achetées : un abri de chaume, une étable de ferme, une grande
-- étable à colombages et sa tour à lait, puis la laiterie royale. Chaque branche ajoute ce qu'on achète : vaches et veau dans
-- le pré, réserve de maïs, sortie des caisses, presse, rouages, étoiles du vacher.
-- base : au sol, au centre du bâtiment, façade vers -Z ; le pré est devant, jusqu'à 12 studs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Animaux = require(script.Parent.Animaux)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Grange = require(script.Parent.Grange)
local Logos = require(script.Parent.Logos)
local Roues = require(script.Parent.Roues)

local Etable = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne

local MAIS = Color3.fromRGB(250, 190, 40)
local LAIT = clair(C.creme, 0.75)
local VERT = C.sapin:Lerp(C.turquoise, 0.35)
local EMAIL = clair(C.acier, 0.5) -- tôle émaillée de la tour à lait
local FONDRE = { "pierre", "metal", "terre", "toit", "mur" }
local TOUT = { "bois", "pierre", "metal", "terre", "toit", "mur" }
local TOUR = tourne(0, 90, 0) -- le faîte va de l'avant à l'arrière : le pignon est en façade

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

-- Point { x, y } d'une façade
local function sur(face: { any }, x: number, y: number): CFrame
	return (face[1] :: CFrame) * CF(x, y, 0)
end

----------------------------------------------------------------------------------------------------
-- Morceaux propres aux vaches

-- Bidon de lait en fer-blanc, ses deux anses et sa ceinture de couleur. cf : au milieu de sa base
local function bidon(m: any, cf: CFrame, k: number, band: Color3)
	m.lisse:tour({ { 0.5 * k, 0 }, { 0.56 * k, 0.1 * k }, { 0.56 * k, 0.55 * k, band }, { 0.56 * k, 0.78 * k }, { 0.56 * k, 1.15 * k }, { 0.3 * k, 1.5 * k }, { 0.3 * k, 1.74 * k }, { 0.44 * k, 1.78 * k }, { 0.44 * k, 1.94 * k }, { 0.16 * k, 2.02 * k }, { 0, 2.02 * k } }, cf, clair(C.acier, 0.2), { pans = 10, force = 0.4 })
	for _, s in { -1, 1 } do
		m.lisse:tube({ cf * V(s * 0.32 * k, 1.56 * k, 0), cf * V(s * 0.72 * k, 1.5 * k, 0), cf * V(s * 0.54 * k, 1.06 * k, 0) }, 0.1 * k, C.fer, { pans = 4, uni = true })
	end
end

-- Étagère à bidons accrochée à un mur. cf : au pied du mur
local function etagere(m: any, cf: CFrame, count: number, wood: Color3)
	local wide = count * 1.35 + 0.3
	for row = 0, 1 do
		local y = 0.7 + row * 2.4
		m.bois:pave(V(wide, 0.22, 1.5), cf * CF(0, y, -0.95), wood, { arete = 0.05, uni = true })
		m.bois:pave(V(wide, 0.16, 0.14), cf * CF(0, y + 0.75, -1.62), sombre(wood, 0.15), { uni = true })
		for i = 0, count - 1 do
			if row == 0 or i ~= 1 then
				bidon(m, cf * CF(-wide / 2 + 0.82 + i * 1.35, y + 0.11, -0.9), 0.92, choix({ C.turquoise, C.rouge, C.jaune }, i + row))
			end
		end
	end
	for _, s in { -1, 1 } do
		for _, z in { -0.3, -1.6 } do
			m.bois:pave(V(0.24, 4.3, 0.24), cf * CF(s * (wide / 2), 2.15, z), sombre(wood, 0.25), { axe = 2, arete = 0.05, uni = true })
		end
	end
end

-- Porte d'étable en deux moitiés : le bas fermé à croix, le haut grand ouvert sur la pénombre. cf : au pied, sur le mur
local COUPE = 0.5 -- part de la hauteur où elle se coupe
local function porte(m: any, foot: CFrame, width: number, height: number, color: Color3, trim: Color3, double: boolean?)
	local cf = foot * CF(0, 0, -0.28)
	m.lisse:pave(V(width, height, 0.2), cf * CF(0, height / 2, 0.02), sombre(C.encre, 0.1), { uni = true })
	-- La litière qu'on devine
	m.lisse:boule(V(width * 0.8, 0.9, 0.5), cf * CF(0, height * COUPE, -0.02), sombre(C.paille, 0.25), "caillou", { graine = 4, finesse = 0 })
	local leaves = if double then { -1, 1 } else { 1 }
	local wide = if double then width / 2 else width
	for _, s in leaves do
		Grange.vantail(m, cf * CF(if double then s * wide / 2 else 0, 0.05, -0.22), wide - 0.04, height * COUPE, color, trim, 1)
		-- Le battant du haut, rabattu contre le mur
		Grange.vantail(m, cf * CF(s * (width / 2 + wide / 2 + 0.36), height * COUPE + 0.12, 0), wide - 0.04, height * (1 - COUPE) - 0.12, color, trim, 1)
		for _, y in { 0.14, 0.36, 0.64, 0.9 } do
			m.lisse:carreau(V(0.7, 0.2, 0.1), cf * CF(s * (width / 2 + (if y > 0.5 then 0.5 else -0.4)), height * y, if y > 0.5 then -0.5 else -0.74), C.fer, { arete = 0.03, uni = true })
		end
	end
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * (width / 2 + 0.16), 0 }, { s * (width / 2 + 0.16), height + 0.1 }, 0.4, cf * CF(0, 0, -0.18), trim, 0.62)
	end
	Batir.poutre(m, { -width / 2 - 0.5, height + 0.18 }, { width / 2 + 0.5, height + 0.18 }, 0.5, cf * CF(0, 0, -0.18), trim, 0.68)
end

-- Porte du grenier à foin, ses battants ouverts et le foin qui déborde. cf : au milieu de son seuil, sur le mur
local function grenier(m: any, cf: CFrame, width: number, height: number, color: Color3, trim: Color3)
	m.lisse:pave(V(width, height, 0.16), cf * CF(0, height / 2, -0.06), C.encre, { uni = true })
	for i = 0, 2 do
		m.lisse:boule(V(width * 0.46, height * 0.56, 0.9), cf * CF((i - 1) * width * 0.26, height * 0.22, -0.16), choix({ C.paille, clair(C.paille, 0.12) }, i), "caillou", { graine = i + 2, finesse = 0 })
	end
	for _, s in { -1, 1 } do
		Batir.poutre(m, { s * (width / 2 + 0.16), -0.1 }, { s * (width / 2 + 0.16), height + 0.2 }, 0.36, cf * CF(0, 0, -0.1), trim)
		Grange.vantail(m, cf * CF(s * (width / 2 + 0.34), 0, -0.2) * tourne(0, s * 24, 0) * CF(s * width * 0.25, 0, 0), width / 2, height, color, trim, 1)
	end
	Batir.poutre(m, { -width / 2 - 0.3, height + 0.12 }, { width / 2 + 0.3, height + 0.12 }, 0.4, cf * CF(0, 0, -0.1), trim)
	Batir.poutre(m, { -width / 2 - 0.3, -0.12 }, { width / 2 + 0.3, -0.12 }, 0.32, cf * CF(0, 0, -0.2), trim, 0.6)
end

-- Tour à lait : cuve émaillée sur son socle de pierre, cerclages, hublot où l'on voit le niveau, échelle et toit pointu
local function tour(m: any, at: CFrame, radius: number, height: number, roof: Color3, trim: Color3)
	local sides = 10
	m.pierre:tour({ { radius + 0.45, 0 }, { radius + 0.3, 1.7 }, { radius, 1.9 } }, at, C.pierre, { pans = sides })
	m.lisse:tour({ { radius, 1.8 }, { radius, height } }, at, EMAIL, { pans = sides, ouvert = true, force = 0.45 })
	for i, y in { 2.1, height * 0.38, height * 0.62, height - 0.5 } do
		m.lisse:tour({ { radius + 0.02, y - 0.16 }, { radius + 0.16, y - 0.12 }, { radius + 0.16, y + 0.12 }, { radius + 0.02, y + 0.16 } }, at, if i % 2 == 1 then trim else C.acier, { pans = sides, uni = true, ouvert = true })
	end
	local flat = radius * math.cos(math.pi / sides)
	-- Hublot tout en hauteur, le lait aux deux tiers
	local face = at * CF(0, 0, -flat)
	local low, high = height * 0.42, height * 0.62 - 0.4
	m.lisse:pave(V(0.96, high - low + 0.4, 0.2), face * CF(0, (low + high) / 2, -0.06), C.fer, { arete = 0.06, uni = true })
	m.lisse:pave(V(0.62, high - low, 0.1), face * CF(0, (low + high) / 2, -0.16), C.vitre, { uni = true })
	m.lisse:pave(V(0.62, (high - low) * 0.68, 0.12), face * CF(0, low + (high - low) * 0.34, -0.17), LAIT, { uni = true })
	Logos.pastille(m, "milk", face * CF(0, height * 0.8, -0.04), radius * 0.92)
	-- Robinet de cuivre et le bidon qui se remplit
	m.lisse:tube({ face * V(0, 2.9, 0), face * V(0, 2.9, -0.7), face * V(0, 2.45, -0.8) }, 0.3, C.orange:Lerp(C.bois, 0.4), { pans = 6, uni = true })
	Annexes.volant(m.lisse, face * CF(0, 3.2, -0.5), 0.34, C.rouge)
	bidon(m, face * CF(0, 0, -1.05), 0.98, trim)
	m.lisse:tour({ { radius + 0.45, height - 0.2 }, { radius + 0.6, height + 0.1 } }, at, C.creme, { pans = sides, uni = true })
	Batir.fleche(m, radius + 0.8, radius * 1.5, sides, at * CF(0, height + 0.1, 0), roof)
	m.lisse:boule(V(0.7, 0.7, 0.7), at * CF(0, height + radius * 1.5 + 0.35, 0), C.jaune, "boule", { finesse = 0 })
end

-- Grande bouteille de lait, l'enseigne de la maison. cf : à son pied
local function bouteille(m: any, cf: CFrame, k: number)
	m.lisse:tour({ { 0.62 * k, 0 }, { 0.72 * k, 0.14 * k }, { 0.72 * k, 1.5 * k }, { 0.4 * k, 2.2 * k }, { 0.36 * k, 2.7 * k }, { 0.44 * k, 2.74 * k, C.rouge }, { 0.44 * k, 3 * k, C.rouge }, { 0, 3.06 * k } }, cf, LAIT, { pans = 10, force = 0.3 })
	m.lisse:tour({ { 0.73 * k, 0.5 * k }, { 0.76 * k, 0.56 * k }, { 0.76 * k, 1.14 * k }, { 0.73 * k, 1.2 * k } }, cf, C.turquoise, { pans = 10, uni = true, ouvert = true })
end

----------------------------------------------------------------------------------------------------
-- Les quatre allures. Le bâtiment est centré à z = 4.5, sa façade à 4.5 moins la moitié de sa profondeur

local allures: { (any) -> () } = {}

-- Abri au toit de chaume : pierres sèches, vieilles planches et rondins
allures[1] = function(m)
	local w, d, stone, top = 15, 8.6, 1.5, 6
	local at = CF(0, 0, 4.5)
	local old = C.vieuxBois
	local roof = { { 0, 4 }, { d / 2 + 1.3, 0 } }
	Batir.soubassement(m, w, d, stone, at)
	Batir.noyau(m, w, d, stone, top, roof, at, sombre(old, 0.5))
	local faces = Batir.faces(w, d, at)
	for i, face in faces do
		Batir.bardage(m.bois, face[2], top - stone, face[1] :: CFrame, old, { graine = i * 3, large = 0.86, sombre = sombre(old, 0.2), y = stone })
	end
	Batir.angles(m, w, d, top - 0.3, at, C.boisSombre, 0.66)
	Batir.comble(m, w, d, top, roof, at, C.paille, { chaume = true, rives = false, pignon = { m.bois, sombre(old, 0.06) }, debord = 0.9 })
	local front = faces[1]
	porte(m, sur(front, -3.1, 0), 3.4, 4.6, C.bois, C.boisClair)
	-- Fenêtre de guingois, planches de rechange et fer à cheval
	m.bois:carreau(V(3, 0.66, 0.2), sur(front, 1.5, 2.6) * CF(0, 0, -0.16) * tourne(0, 0, 6), C.boisClair, { arete = 0.05, uni = true })
	m.lisse:tour({ { 0.5, -0.07 }, { 0.5, 0.07 }, { 0.32, 0.07 }, { 0.32, -0.07 } }, sur(front, -3.1, 5.3) * CF(0, 0, -0.62) * Roues.DEVANT * tourne(0, 120, 0), C.fer, { pans = 9, de = 0, a = 300, boucle = true, uni = true })
	-- Côté droit : bottes de foin contre le mur ; côté gauche : trois bidons sur leur banc
	for i, s in { { -1.7, 0 }, { 0.9, 0 }, { -0.5, 1.4 } } do
		Grange.botte(m, sur(faces[2], s[1], s[2]) * CF(0, 0, -1.05) * tourne(0, i * 5 - 8, 0), V(2.4, 1.4, 1.5))
	end
	local bench = sur(faces[4], 0.4, 0)
	m.bois:pave(V(4.4, 0.24, 1.3), bench * CF(0, 1, -0.95), C.boisClair, { arete = 0.06, uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.3, 0.9, 1.1), bench * CF(s * 1.8, 0.45, -0.95), C.bois, { uni = true })
	end
	for i = -1, 1 do
		bidon(m, bench * CF(i * 1.35, 1.12, -0.95), 0.9, choix({ C.turquoise, C.rouge, C.jaune }, i + 1))
	end
	Batir.lanterne(m, sur(faces[4], -2.9, 4.2), 0.8)
	-- Le dos : une fenêtre fleurie, une fourche oubliée et du bois
	Batir.fenetre(m, sur(faces[3], 1.2, 3.8), 2, 1.8, { cadre = C.boisClair, volets = C.toitClair, fleurs = 2, bac = C.boisClair })
	Annexes.bucher(m.bois, sur(faces[3], -4.2, 0), 5, 3)
end

-- Murs communs aux trois grandes étables : soubassement, enduit ou planches, poteaux, toit brisé dont le pignon est devant.
-- Renvoie les faces du bâtiment et la hauteur du faîte
local function nef(m: any, o: any): ({ { any } }, number)
	local w, d, stone, top = o.w, o.d, o.stone, o.top
	local at = CF(0, 0, 4.5)
	Batir.soubassement(m, w, d, stone, at)
	m.mur:pave(V(w, top - stone, d), at * CF(0, (top + stone) / 2, 0), o.wall, { force = 0.4 })
	Batir.tympans(m, d, w, top, o.roof, at * TOUR, sombre(o.wall, 0.35))
	Batir.angles(m, w, d, top - 0.5, at, o.trim, 0.85)
	local ridge = Batir.comble(m, d, w, top, o.roof, at * TOUR, o.tile, { pignon = { m.mur, o.gable }, planche = 1.2, rangs = o.rangs or 4, large = 1.7, debord = 1.1, rive = 0.7, rives = o.rive, faite = o.faite })
	return Batir.faces(w, d, at), ridge
end

-- Étable de ferme : planches crème, toit brisé vert, grenier à foin et son palan
allures[2] = function(m)
	local w, d, stone, top = 16.8, 10.6, 1.5, 7
	local cream = C.creme:Lerp(C.paille, 0.25)
	local faces, ridge = nef(m, { w = w, d = d, stone = stone, top = top, wall = cream, gable = cream, trim = C.boisSombre, tile = VERT, roof = { { 0, 6 }, { 5, 3.9 }, { w / 2 + 1.1, 0 } } })
	for i, face in faces do
		local cf, wide = face[1] :: CFrame, face[2] :: number
		Batir.planches(m.mur, wide, top - stone, cf * CF(0, stone, 0), cream, { large = 1.2, sombre = sombre(cream, 0.08) })
		for _, y in { stone + 0.25, top - 0.25 } do
			Batir.poutre(m, { -wide / 2, y }, { wide / 2, y }, 0.5, cf, C.boisSombre)
		end
		if i == 2 or i == 4 then
			for _, s in { -1, 1 } do
				Batir.poutre(m, { s * (wide / 2 - 0.3), stone + 0.4 }, { s * (wide / 2 - 2.6), top - 0.5 }, 0.4, cf, C.boisSombre)
			end
		end
	end
	local front = faces[1]
	porte(m, sur(front, -2.6, 0), 3.9, 5.2, VERT, C.creme)
	grenier(m, sur(front, 0, top + 0.4), 2.9, 2.9, VERT, C.creme)
	Grange.palan(m, sur(front, 0, ridge - 1.4), 3, 1.6)
	Batir.lanterne(m, sur(front, 1.3, 5.2), 0.9)
	-- Côtés : l'étagère à bidons, et des fenêtres fleuries
	etagere(m, sur(faces[4], 0.6, 0), 4, C.boisClair)
	Batir.fenetre(m, sur(faces[2], 0, 4.6), 2.4, 2, { volets = VERT, fleurs = 2 })
	for _, x in { -4.4, 4.4 } do
		Batir.fenetre(m, sur(faces[3], x, 4.6), 2, 2, { volets = VERT, fleurs = if x < 0 then 3 else nil })
	end
	Batir.fenetre(m, sur(faces[3], 0, top + 2.2), 2.2, 1.9, { cadre = C.creme })
	Batir.lierre(m, { { 0.1, 2, 1.5 }, { -0.3, 3.4, 1.6 }, { 0.3, 4.8, 1.5 }, { -0.1, 6.1, 1.3 } }, faces[3][1], C.rose)
	Annexes.girouette(m, CF(0, ridge + 0.3, 4.5), 0.9)
end

-- Croix de saint André entre deux poteaux d'un mur à colombages
local function croix(m: any, cf: CFrame, x0: number, x1: number, y0: number, y1: number, wood: Color3)
	Batir.poutre(m, { x0, y0 }, { x1, y1 }, 0.32, cf, wood)
	Batir.poutre(m, { x1, y0 }, { x0, y1 }, 0.32, cf, wood)
end

-- Grande étable à colombages et sa tour à lait
allures[3] = function(m)
	local w, d, stone, top = 18.4, 12, 1.9, 7.8
	local wood = C.boisSombre
	local faces, ridge = nef(m, { w = w, d = d, stone = stone, top = top, wall = C.creme, gable = C.creme, trim = wood, tile = VERT, roof = { { 0, 6.8 }, { 5.4, 4.4 }, { w / 2 + 1.2, 0 } } })
	for i, face in faces do
		local cf, half = face[1] :: CFrame, (face[2] :: number) / 2
		for _, y in { stone + 0.25, top - 0.25 } do
			Batir.poutre(m, { -half, y }, { half, y }, 0.52, cf, wood)
		end
		if i ~= 1 then
			local bays = if i == 3 then 6 else 4
			for k = 1, bays - 1 do
				Batir.poutre(m, { -half + k * half * 2 / bays, stone }, { -half + k * half * 2 / bays, top }, 0.42, cf, wood)
			end
			for _, k in { 1, bays } do
				croix(m, cf, -half + (k - 1) * half * 2 / bays + 0.2, -half + k * half * 2 / bays - 0.2, stone + 0.5, top - 0.5, wood)
			end
		end
	end
	local front = faces[1]
	porte(m, sur(front, -0.7, 0), 5, 5.6, VERT, C.creme, true)
	-- Balcon à foin sur ses consoles
	m.bois:pave(V(6.4, 0.34, 2), sur(front, 0, top + 0.35) * CF(0, 0, -0.9), C.boisClair, { arete = 0.07, uni = true })
	for _, x in { -2.8, 2.8 } do
		m.bois:tube({ sur(front, x, top - 1.3) * V(0, 0, -0.1), sur(front, x, top + 0.2) * V(0, 0, -1.6) }, 0.36, wood, { pans = 4, uni = true })
	end
	Batir.gardeCorps(m, sur(front, -3.1, top + 0.5) * V(0, 0, -1.8), sur(front, -1.5, top + 0.5) * V(0, 0, -1.8), 1.2, C.creme)
	Batir.gardeCorps(m, sur(front, 1.5, top + 0.5) * V(0, 0, -1.8), sur(front, 3.1, top + 0.5) * V(0, 0, -1.8), 1.2, C.creme)
	grenier(m, sur(front, 0, top + 0.62), 3, 3, VERT, C.creme)
	Grange.palan(m, sur(front, 0, ridge - 1.5), 3.4, 0.9)
	Batir.lanterne(m, sur(front, 2.5, 5.6), 1)
	Annexes.lanterneau(m, CF(0, ridge - 0.3, 6.4) * TOUR, 2.3, C.creme, VERT, 1)
	tour(m, CF(-w / 2 - 0.1, 0, -0.5), 2.5, 12.4, VERT, C.turquoise)
	etagere(m, sur(faces[4], -1.4, 0), 4, C.boisClair)
	Batir.fenetre(m, sur(faces[2], -1.5, 4.8), 1.8, 2, { volets = nil, fleurs = 2 })
	Batir.fenetre(m, sur(faces[2], 1.5, 4.8), 1.8, 2, { volets = nil, fleurs = 3 })
	for _, x in { -4.6, 4.6 } do
		Batir.fenetre(m, sur(faces[3], x, 4.8), 1.9, 2, { fleurs = if x < 0 then 3 else nil })
	end
	Batir.fenetre(m, sur(faces[3], 0, top + 2.4), 2.4, 2, { cintre = true })
	Batir.lierre(m, { { 0.2, 2.6, 1.5 }, { -0.4, 4, 1.7 }, { 0.3, 5.4, 1.5 }, { -0.1, 6.8, 1.3 } }, faces[3][1], C.rose)
end

-- Laiterie royale : deux tours à lait, arche et fronton à la cloche d'or, bouteille géante sur le faîte
allures[4] = function(m)
	local w, d, stone, top = 18.4, 12, 2.2, 8.6
	local gold = C.jaune
	local stoneLight = clair(C.pierre, 0.35)
	local faces, ridge = nef(m, { w = w, d = d, stone = stone, top = top, wall = C.creme, gable = C.creme, trim = stoneLight, tile = VERT, rive = gold, faite = gold, roof = { { 0, 7 }, { 5.4, 4.6 }, { w / 2 + 1.2, 0 } } })
	for i, face in faces do
		local cf, half = face[1] :: CFrame, (face[2] :: number) / 2
		if i ~= 1 then
			local bays = if i == 3 then 5 else 3
			for k = 0, bays do
				local x = -half + k * half * 2 / bays
				m.pierre:pave(V(0.8, top - 0.9 - stone, 0.5), cf * CF(x, (top - 0.9 + stone) / 2, -0.05), stoneLight, { arete = 0.08, uni = true })
				m.lisse:pave(V(1.1, 0.4, 0.7), cf * CF(x, top - 1.6, -0.12), gold, { arete = 0.08, uni = true })
			end
		end
		m.pierre:pave(V(half * 2 + 0.9, 0.6, 0.9), cf * CF(0, top - 0.6, -0.1), stoneLight, { arete = 0.12, uni = true })
	end
	local front = faces[1]
	-- Avant-corps : piliers, arche et balcon
	porte(m, sur(front, 0, 0) * CF(0, 0, -0.35), 5.2, 5.8, VERT, gold, true)
	for _, x in { -3.6, 3.6 } do
		m.pierre:pave(V(1, 7.4, 1.2), sur(front, x, 3.7) * CF(0, 0, -1.7), stoneLight, { arete = 0.12 })
		m.lisse:pave(V(1.4, 0.5, 1.5), sur(front, x, 7.4) * CF(0, 0, -1.7), gold, { arete = 0.1, uni = true })
	end
	m.pierre:pave(V(8.8, 0.5, 2.5), sur(front, 0, 7.9) * CF(0, 0, -1.2), stoneLight, { arete = 0.1 })
	Batir.gardeCorps(m, sur(front, -4, 8.1) * V(0, 0, -2.2), sur(front, 4, 8.1) * V(0, 0, -2.2), 1.3, C.creme)
	for _, x in { -4, 4 } do
		m.bois:pave(V(0.36, 1.75, 0.36), sur(front, x, 8.9) * CF(0, 0, -2.2), C.creme, { arete = 0.06, uni = true })
		m.lisse:boule(V(0.6, 0.6, 0.6), sur(front, x, 10) * CF(0, 0, -2.2), gold, "boule", { finesse = 0 })
	end
	grenier(m, sur(front, 0, top + 0.1), 3, 2.9, VERT, gold)
	-- La cloche d'or au fronton, dans son rond
	local bell = sur(front, 0, top + 4.8) * CF(0, 0, -0.3)
	m.lisse:cylindre(0.3, 2.2, bell * Roues.DEVANT, C.turquoise, 14, { uni = true })
	m.lisse:tour({ { 0.72, -0.62 }, { 0.62, -0.46 }, { 0.42, 0.3 }, { 0.22, 0.52 }, { 0, 0.56 } }, bell * CF(0, 0, -0.42), gold, { pans = 10, uni = true })
	m.lisse:boule(V(0.36, 0.36, 0.36), bell * CF(0, -0.7, -0.42), C.boisSombre, "boule", { finesse = 0 })
	-- Bouteille géante sur son socle, au milieu du faîte
	m.lisse:pave(V(2.2, 1, 2.2), CF(0, ridge + 0.1, 5), stoneLight, { arete = 0.12, uni = true })
	m.lisse:pave(V(2.5, 0.3, 2.5), CF(0, ridge + 0.7, 5), gold, { arete = 0.08, uni = true })
	bouteille(m, CF(0, ridge + 0.85, 5), 1.3)
	for _, s in { -1, 1 } do
		tour(m, CF(s * (w / 2 + 0.1), 0, -0.5), 2.45, 14, VERT, gold)
		Batir.fanions(m, sur(front, s * 3.8, 9.8) * V(0, 0, -2.2), V(s * (w / 2 - 1.6), 11.4, -2.2), 0.8, { C.rouge, gold, C.turquoise }, 5)
	end
	etagere(m, sur(faces[4], -1.6, 0), 4, C.creme)
	Batir.fenetre(m, sur(faces[2], 0, 5), 2, 2.4, { cintre = true, fleurs = 2, cadre = gold })
	Batir.fenetre(m, sur(faces[2], 3.9, 5), 1.8, 2.4, { cintre = true, fleurs = 3, cadre = gold })
	for k = -2, 2 do
		-- L'eau des tuyaux arrive sous la première : pas de fleurs
		if k ~= 0 then
			Batir.fenetre(m, sur(faces[3], k * w / 5, 5), 1.9, 2.4, { cintre = true, cadre = gold, fleurs = if k > -2 then 2 else nil })
		end
	end
	Batir.fenetre(m, sur(faces[3], 0, top + 2.4), 2.4, 2.2, { cintre = true, cadre = gold })
	Batir.lierre(m, { { 0.2, 2.9, 1.5 }, { -0.3, 4.2, 1.6 }, { 0.3, 5.5, 1.4 } }, faces[3][1], C.rose)
end

-- Où se pose la baie des rouages : { x, hauteur du milieu, avancée depuis z = 0, taille }
local BAIES = { { 4.8, 3.9, -0.1, 0.52 }, { 6, 4.3, -1.1, 0.56 }, { 6.6, 4.7, -1.8, 0.56 }, { 5.3, 4.6, -1.8, 0.4 } }
-- Emprise des murs : largeur, hauteur, profondeur
local MURS = { V(15.4, 9, 9), V(17.2, 13, 11), V(18.8, 14, 12.4), V(18.8, 15, 12.4) }
-- Portes d'où une vache regarde dehors : { x, hauteur de l'encolure, avancée depuis z = 0 }
local PORTES = { { -3.1, 2.75, 0 }, { -2.6, 3, -0.9 }, { -1.9, 3.2, -1.6 }, { 1.2, 3.3, -1.95 } }

-- Où entre l'eau des tuyaux : au pied du mur du fond, côté allée, face vers -Z (voir Irrigation)
function Etable.eau(look: number): CFrame
	return CF(MURS[look].X / 2 - 2.4, 0, 4.5 + MURS[look].Z / 2) * CFrame.Angles(0, math.pi, 0)
end

----------------------------------------------------------------------------------------------------
-- Le pré et ses habitants

local PRE = { x = 10.4, z0 = -11.6, z1 = -1.6 }

-- Herbe rase, mangeoire pleine de maïs, abreuvoir et pierre à sel ; clôture rustique puis peinte
local function pre(m: any, fine: boolean)
	local X, z0, z1 = PRE.x, PRE.z0, PRE.z1
	local ground = {}
	for i = 0, 15 do
		local angle = i * math.pi / 8
		local reach = 1 + ((i * 7) % 5) * 0.012
		local x, z = math.cos(angle), math.sin(angle)
		local k = 1 / math.max(math.abs(x), math.abs(z)) ^ 0.82
		ground[i + 1] = P(x * k * (X - 0.7) * reach, z * k * ((z1 - z0) / 2 - 0.4) * reach)
	end
	m.lisse:contour(ground, 0.16, CF(0, 0.06, (z0 + z1) / 2) * tourne(90, 0, 0), C.chemin:Lerp(C.feuille, 0.45), { uni = true })
	-- Brins de paille et pâquerettes
	for i = 1, 14 do
		local x, z = ((i * 37) % 19 - 9), z0 + 1 + (i * 23) % 9 * 0.95
		if i % 4 == 0 then
			m.lisse:losange(V(0.3, 0.16, 0.3), CF(x, 0.24, z), if i % 8 == 0 then C.jaune else C.creme, { uni = true })
		else
			m.lisse:pave(V(0.6 + (i % 3) * 0.2, 0.05, 0.12), CF(x, 0.17, z) * tourne(0, i * 47, 0), C.paille, { uni = true })
		end
	end
	local a, b, c, e = V(-X, 0, z1), V(-X, 0, z0), V(X, 0, z0), V(X, 0, z1)
	Annexes.cloture(m, a, b, fine, VERT)
	Annexes.cloture(m, b, c, fine, VERT)
	Annexes.cloture(m, c, e, fine, VERT)
	-- Mangeoire, ses épis de maïs
	local trough = CF(-9.1, 0, z0 + 4) * tourne(0, 90, 0)
	m.lisse:contour({ P(-0.75, 1.35), P(-0.45, 0.4), P(0.45, 0.4), P(0.75, 1.35), P(0.58, 1.35), P(0.36, 0.56), P(-0.36, 0.56), P(-0.58, 1.35) }, 4.4, trough * tourne(0, 90, 0), C.bois, { uni = true })
	m.lisse:pave(V(4.2, 0.5, 0.94), trough * CF(0, 0.94, 0), sombre(MAIS, 0.12), { haut = { 0.95, 0.5 }, uni = true })
	for i = 0, 4 do
		m.lisse:tour({ { 0.14, -0.5, C.feuille }, { 0.2, -0.2, MAIS }, { 0.16, 0.3, clair(MAIS, 0.25) }, { 0, 0.55 } }, trough * CF(-1.6 + i * 0.8, 1.26, (i % 2 - 0.5) * 0.3) * tourne(0, i * 50, 0) * tourne(80, 0, 0), C.feuille, { pans = 6, uni = true, ouvert = true })
	end
	for _, x in { -2.2, 2.2 } do
		m.lisse:pave(V(0.22, 1.6, 1.6), trough * CF(x, 0.8, 0), C.boisSombre, { arete = 0.05, uni = true })
	end
	-- Abreuvoir : un demi-tonneau cerclé
	local water = CF(8.9, 0, z0 + 2.2)
	m.lisse:tour({ { 0.95, 0 }, { 1.1, 0.35, C.fer }, { 1.13, 0.5 }, { 1.2, 0.95, C.fer }, { 1.22, 1.1 }, { 1.04, 1.1 }, { 1, 0.9, C.eau }, { 0, 0.9 } }, water, C.bois, { pans = 10, uni = true })
	-- Pierre à sel sur son piquet
	m.lisse:tronc(1, 0.4, 0.9, CF(9.2, 0.5, z1 - 0.8), C.bois, 6)
	m.lisse:pave(V(0.8, 0.7, 0.8), CF(9.2, 1.3, z1 - 0.8), clair(C.rose, 0.35), { arete = 0.1, uni = true })
end

----------------------------------------------------------------------------------------------------

local function eclairer(parts: { [string]: BasePart })
	if parts.verre then
		parts.verre:AddTag("Fenetre")
	end
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
end

-- Places des vaches dans le pré : { x, z, tourne }. La première est à la mangeoire
local PLACES = { { -5.9, -7.6, 90 }, { 5.2, -8.9, -78 }, { -0.2, -5.4, 74 }, { 7, -4.1, 96 }, { -6.6, -3.7, -84 }, { -0.6, -9.3, -100 } }

function Etable.build(model: Instance, base: CFrame, ranks: { [string]: number }, look: number)
	eclairer(Bloc.moule(model, "etable:" .. look, base, allures[look], { fondre = FONDRE }))
	local walls = MURS[look]
	Bloc.mur(model, walls, base * CF(0, walls.Y / 2, 4.5), Enum.Material.Wood)
	-- Les tours à lait dépassent des murs
	for side = 1, look - 2 do
		Bloc.mur(model, V(5, 13, 5), base * CF((if side == 1 then -1 else 1) * 9.3, 6.5, -0.5), Enum.Material.Metal)
	end
	Bloc.moule(model, if look >= 3 then "etable:prePeint" else "etable:pre", base, function(m)
		pre(m, look >= 3)
	end, { fondre = TOUT })
	local X, z0, z1 = PRE.x, PRE.z0, PRE.z1
	Bloc.mur(model, V(X * 2 + 0.6, 4, 0.7), base * CF(0, 2, z0), Enum.Material.Wood)
	for _, s in { -1, 1 } do
		Bloc.mur(model, V(0.7, 4, z1 - z0), base * CF(s * X, 2, (z0 + z1) / 2), Enum.Material.Wood)
	end

	local cows = ranks.cows or 0
	for i = 1, math.min(1 + cows, #PLACES) do
		local spot = PLACES[i]
		Animaux.vache(model, base * CF(spot[1], 0.14, spot[2]) * tourne(0, spot[3], 0), i + 2)
	end
	if cows >= 2 then
		Animaux.vache(model, base * CF(2.9, 0.14, -3.1) * tourne(0, -60, 0), 0, true)
	end
	-- Une vache regarde par la porte
	local door = PORTES[look]
	Animaux.tete(model, base * CF(door[1], door[2], door[3]), look)

	Annexes.reserve(model, base * CF(-15.4, 0, 5.2), ranks.input or 0)
	Annexes.sortie(model, base * CF(15.1, 0, 7.4), ranks.output or 0)
	Annexes.presse(model, base * CF(15, 0, -5.4), ranks.compactor or 0)
	local bay = BAIES[look]
	Annexes.rouages(model, base * CF(bay[1], bay[2], bay[3]), ranks.speed or 0, bay[4])
	Annexes.honneur(model, base * CF(-13.2, 0, -11.2) * tourne(0, -14, 0), ranks.worker or 0)
end

return Etable
