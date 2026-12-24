-- La boulangerie, sous quatre allures selon la part des améliorations achetées : un fournil de campagne sous le chaume, une
-- boulangerie à colombages, une maison de brique à l'enseigne du pain, puis la grande pâtisserie. À gauche de la façade
-- (côté réserve), le mur des fours : une bouche rougeoyante et sa cheminée fumante par four ; à droite, la boutique.
-- base : au sol, au centre du bâtiment, façade vers -Z, à z = 0.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Boulangerie = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT
local nuance = Batir.nuance

local CROUTE = C.bois:Lerp(C.orange, 0.35) -- pain bien cuit
local MIE = C.paille:Lerp(C.boisClair, 0.35)
local FONDRE = { "pierre", "metal", "terre", "toit", "mur" }
local TOUT = { "bois", "pierre", "metal", "terre", "mur", "toit" }

-- Tous les bâtiments ont la même emprise : la façade à z = 0, les fours à x < 0, la boutique à x > 0
local W, D = 23, 13
local CENTRE = CF(0, 0, D / 2)
local function four(i: number): number -- milieu du four i (0 à 3)
	return -1.9 - i * 2.75
end
local PORTE, VITRINE = 2.3, 7.1
local BUCHER = { cols = 9, rows = 4 } -- le bois des fours, au dos des deux premières

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

local function sur(face: { any }, x: number, y: number): CFrame
	return (face[1] :: CFrame) * CF(x, y, 0)
end

----------------------------------------------------------------------------------------------------
-- Les pains

-- Brioche à tête dans son moule cannelé. cf : dessous ; s : largeur
local function brioche(couche: any, cf: CFrame, s: number, moule: Color3?)
	couche:tour({ { 0.3 * s, 0 }, { 0.46 * s, 0.3 * s }, { 0.5 * s, 0.34 * s, CROUTE }, { 0.54 * s, 0.46 * s }, { 0.4 * s, 0.62 * s }, { 0, 0.68 * s } }, cf, moule or C.jaune, { pans = 9, uni = true })
	couche:boule(V(0.5, 0.46, 0.5) * s, cf * CF(0, 0.76 * s, 0), clair(CROUTE, 0.12), "boule", { finesse = if s > 1.5 then 1 else 0 })
end

-- Baguette couchée le long de X, avec ses grignes
local function baguette(couche: any, cf: CFrame, long: number)
	couche:pave(V(long, 0.24, 0.34), cf, CROUTE, { axe = 1, arete = 0.1, uni = true })
	local cuts = math.max(3, math.round(long / 0.5))
	for i = 0, cuts - 1 do
		couche:pave(V(0.3, 0.05, 0.08), cf * CF(-long / 2 + (i + 0.7) * long / (cuts + 0.4), 0.12, 0) * tourne(0, 28, 0), clair(MIE, 0.3), { uni = true })
	end
end

-- Miche ronde, croix farinée
local function miche(couche: any, cf: CFrame, s: number)
	couche:tour({ { 0.42 * s, 0 }, { 0.5 * s, 0.16 * s }, { 0.4 * s, 0.36 * s }, { 0, 0.44 * s } }, cf, CROUTE, { pans = 8, uni = true })
	for i = 0, 1 do
		couche:pave(V(0.6, 0.06, 0.1) * s, cf * CF(0, 0.41 * s, 0) * tourne(0, i * 90 + 20, 0), clair(MIE, 0.3), { uni = true })
	end
end

-- Croissant doré
local function croissant(couche: any, cf: CFrame, s: number)
	for i = -2, 2 do
		local a = math.rad(i * 34)
		couche:boule(V(0.36, 0.34, 0.34) * s * (1 - math.abs(i) * 0.17), cf * CF(math.sin(a) * 0.44 * s, 0.16 * s, (1 - math.cos(a)) * 0.5 * s), if i % 2 == 0 then CROUTE else clair(CROUTE, 0.16), "boule", { finesse = 0 })
	end
end

-- Panier de baguettes debout
local function panier(couche: any, cf: CFrame)
	couche:tour({ { 0.55, 0 }, { 0.7, 0.5 }, { 0.74, 1.1 }, { 0.8, 1.2 }, { 0.62, 1.2 }, { 0.6, 0.9 }, { 0, 0.9 } }, cf, C.boisClair, { pans = 9, uni = true })
	couche:anneau(0.72, 0.13, cf * CF(0, 0.6, 0), C.bois, 9, 4, { uni = true })
	for i = 0, 4 do
		local a = i * 2.5
		baguette(couche, cf * CF(math.cos(a) * 0.28, 1.5, math.sin(a) * 0.28) * tourne(math.sin(a) * 9, 0, 90 - math.cos(a) * 9), 1.9)
	end
end

-- Vitrine ouverte garnie sur deux étagères. cf : au bas, sur le mur
local function vitrine(m: any, cf: CFrame, width: number, height: number, frame: Color3, sweets: boolean)
	m.lisse:pave(V(width, height, 0.1), cf * CF(0, height / 2, -0.12), sombre(C.bois, 0.4), { uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.44, height + 0.5, 1.5), cf * CF(s * (width / 2 + 0.16), height / 2, -0.62), frame, { arete = 0.07, uni = true })
	end
	m.bois:pave(V(width + 1.1, 0.44, 1.7), cf * CF(0, height + 0.12, -0.68), frame, { arete = 0.08, uni = true })
	m.bois:pave(V(width + 1.1, 0.4, 1.9), cf * CF(0, 0, -0.76), frame, { arete = 0.08, uni = true })
	m.bois:pave(V(width, 0.16, 1), cf * CF(0, height * 0.54, -0.6), clair(frame, 0.1), { uni = true })
	local n = math.floor(width / 1.05)
	for i = 0, n - 1 do
		local x = -width / 2 + (i + 0.5) * width / n
		-- En bas : pains et brioches ; en haut : baguettes couchées et croissants
		if i % 3 == 0 then
			miche(m.lisse, cf * CF(x, 0.22, -0.8), 1.05)
		elseif i % 3 == 1 then
			brioche(m.lisse, cf * CF(x, 0.22, -0.85), 0.95, if sweets then choix({ C.rose, C.jaune, C.turquoise }, i) else nil)
		else
			croissant(m.lisse, cf * CF(x, 0.2, -0.95), 1)
			croissant(m.lisse, cf * CF(x + 0.1, 0.46, -0.7) * tourne(0, 25, 0), 0.9)
		end
	end
	for i = 0, 2 do
		baguette(m.lisse, cf * CF(-width * 0.25, height * 0.54 + 0.22 + (i // 2) * 0.24, -0.42 - (i % 2) * 0.34) * tourne(0, i * 5 - 5, 0), width * 0.4)
	end
	for i = 0, 2 do
		local spot = cf * CF(width * (0.08 + i * 0.16), height * 0.54 + 0.08, -0.6)
		if sweets then
			m.lisse:tour({ { 0.34, 0 }, { 0.34, 0.36, C.creme }, { 0.36, 0.42 }, { 0, 0.46 } }, spot, choix({ C.rose, C.bois, C.jaune }, i), { pans = 9, uni = true })
			m.lisse:boule(V(0.2, 0.2, 0.2), spot * CF(0, 0.54, 0), C.rouge, "boule", { finesse = 0 })
		else
			brioche(m.lisse, spot, 0.72)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Morceaux de façade

-- Arcade d'un four pas encore acheté : bouchée de briques. Le four allumé vient se poser devant (voir four allumé)
local function arcades(m: any, color: Color3)
	for i = 0, 3 do
		local cf = CF(four(i), 1.5, 0)
		m.pierre:contour({ P(-0.95, 0), P(0.95, 0), P(0.95, 1.3), P(0.6, 1.95), P(0, 2.2), P(-0.6, 1.95), P(-0.95, 1.3) }, 0.12, cf * CF(0, 0, -0.16), sombre(color, 0.28), { uni = true })
		Batir.briques(m.pierre, { { -0.45, 0.4 }, { 0.4, 0.85 }, { -0.35, 1.35 } }, cf * CF(0, 0, -0.2), sombre(color, 0.14), Vector2.new(0.7, 0.34))
	end
end

-- Mur de brique ou de pierre qui porte les fours, sur la hauteur des bouches, et sa tablette
local function fournil(m: any, color: Color3, top: number)
	local x0, x1 = four(3) - 1.35, four(0) + 1.35
	local wide, middle = x1 - x0, (x0 + x1) / 2
	m.pierre:pave(V(wide, top, 0.7), CF(middle, top / 2, -0.12), color, { force = 0.4 })
	for i = 0, 15 do
		Batir.briques(m.pierre, { { x0 + 0.6 + (i * 5.3) % (wide - 1.2) - middle, 0.5 + (i * 1.7) % (top - 0.9) } }, CF(middle, 0, -0.46), color, Vector2.new(0.86, 0.38))
	end
	m.pierre:pave(V(wide + 0.3, 0.34, 1.5), CF(middle, 1.42, -0.7), clair(C.pierre, 0.12), { arete = 0.09, uni = true })
	for i = 0, 4 do
		m.pierre:pave(V(0.5, 1.3, 1), CF(x0 + 0.2 + i * (wide - 0.4) / 4, 0.65, -0.72), sombre(color, 0.08), { arete = 0.07, uni = true })
	end
	m.pierre:pave(V(wide + 0.3, 0.36, 1), CF(middle, top, -0.3), clair(C.pierre, 0.12), { arete = 0.09, uni = true })
	arcades(m, color)
	-- Bois rangé sous la tablette
	for i = 0, 3 do
		for k = 0, 2 do
			m.lisse:cylindre(1, 0.42, CF(four(i) - 0.45 + (k % 2) * 0.45 + (k // 2) * 0.22, 0.24 + (k // 2) * 0.38, -0.62) * DEVANT, choix({ C.tronc, C.bois, C.boisClair }, i + k), 6, { uni = true })
		end
	end
end

-- Pans de bois d'une façade entre deux hauteurs, la croix dans les travées choisies
local function colombage(m: any, face: { any }, y0: number, y1: number, bays: number, crosses: { number }, color: Color3)
	local cf, half = face[1] :: CFrame, (face[2] :: number) / 2
	for _, y in { y0 + 0.2, y1 - 0.2 } do
		Batir.poutre(m, { -half, y }, { half, y }, 0.5, cf, color)
	end
	for k = 0, bays do
		local x = -half + k * half * 2 / bays
		Batir.poutre(m, { x, y0 }, { x, y1 }, 0.42, cf, color)
	end
	for _, k in crosses do
		local a, b = -half + (k - 1) * half * 2 / bays + 0.2, -half + k * half * 2 / bays - 0.2
		Batir.poutre(m, { a, y0 + 0.4 }, { b, y1 - 0.4 }, 0.34, cf, color)
		Batir.poutre(m, { b, y0 + 0.4 }, { a, y1 - 0.4 }, 0.34, cf, color)
	end
end

-- Enseigne ronde en potence, un pain doré dessus. cf : sur le mur
local function potence(m: any, cf: CFrame, s: number, ring: Color3)
	m.lisse:tube({ cf * V(0, 0.9 * s, 0), cf * V(0, 0.9 * s, -2.6 * s) }, 0.16 * s, C.fer, { pans = 5, uni = true })
	m.lisse:tube({ cf * V(0, -0.2 * s, 0), cf * V(0, 0.3 * s, -0.9 * s), cf * V(0, 0.85 * s, -1.5 * s) }, 0.13 * s, C.fer, { rayon = 0.4, segments = 3, pans = 5, uni = true })
	local disc = cf * CF(0, -0.4 * s, -1.75 * s)
	for _, k in { -1, 1 } do
		m.lisse:tube({ disc * V(0, 0.85 * s, k * 0.4 * s), disc * V(0, 1.3 * s, k * 0.4 * s) }, 0.08 * s, C.fer, { pans = 3, uni = true, ouvert = true })
	end
	m.lisse:cylindre(0.24 * s, 1.95 * s, disc * COUCHE, ring, 14, { uni = true })
	m.lisse:cylindre(0.3 * s, 1.62 * s, disc * COUCHE, C.creme, 14, { uni = true })
	for _, k in { -1, 1 } do
		local at = disc * CF(k * 0.18 * s, 0, 0) * tourne(0, 90, 0)
		m.lisse:pave(V(1.1, 0.42, 0.1) * s, at * tourne(0, 0, 32), CROUTE, { axe = 1, arete = 0.12 * s, uni = true })
		for i = -1, 1 do
			m.lisse:pave(V(0.09, 0.32, 0.14) * s, at * tourne(0, 0, 32) * CF(i * 0.28 * s, 0, 0) * tourne(0, 0, 24), clair(MIE, 0.3), { uni = true })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Les quatre allures

local allures: { (any) -> () } = {}

-- Fournil de campagne : pierre, enduit et gros toit de chaume
allures[1] = function(m)
	local top = 9.2
	local straw = C.paille:Lerp(C.chemin, 0.22)
	local wall = C.creme:Lerp(C.paille, 0.35)
	Batir.soubassement(m, W, D, 1.2, CENTRE)
	m.mur:pave(V(W, top - 1, D), CENTRE * CF(0, 1 + (top - 1) / 2, 0), wall, { force = 0.4 })
	Batir.angles(m, W, D, top - 0.5, CENTRE, C.boisSombre, 0.66)
	local faces = Batir.faces(W, D, CENTRE)
	for i, face in faces do
		local half = (face[2] :: number) / 2
		Batir.poutre(m, { -half, top - 0.5 }, { half, top - 0.5 }, 0.52, face[1], C.boisSombre)
		if i > 1 then
			Batir.poutre(m, { -half + 0.4, 1.4 }, { -half + 1.6, top - 0.5 }, 0.36, face[1], C.boisSombre)
			Batir.poutre(m, { half - 0.4, 1.4 }, { half - 1.6, top - 0.5 }, 0.36, face[1], C.boisSombre)
		end
		Batir.briques(m.pierre, { { -half * 0.6, 2.4 + i % 2 }, { half * 0.35, 6.4 }, { half * 0.8, 3 }, { -half * 0.15, 5.6 } }, face[1], C.pierre, Vector2.new(1.1, 0.55))
	end
	Batir.comble(m, W, D, top, { { 0, 6 }, { 1.8, 5.4 }, { D / 2 + 1.2, 0 } }, CENTRE, straw, {
		couche = m.lisse,
		chaume = true,
		debord = 1.1,
		epais = 0.7,
		rives = sombre(straw, 0.12),
		rive = 1,
		faite = sombre(straw, 0.08),
		pignon = { m.bois, C.boisClair },
	})
	fournil(m, C.pierre:Lerp(C.brique, 0.3), 4.6)
	local front = faces[1]
	Batir.porte(m, sur(front, PORTE, 0), 2.7, 4.6, { couleur = C.toitClair, cintre = true, marche = true, vitre = true })
	vitrine(m, sur(front, VITRINE, 2.2), 4.4, 2.7, C.boisClair, false)
	-- Auvent de planches
	Batir.pan(m.bois, CF(VITRINE, 6.2, -1.3) * tourne(-26, 0, 0), 2.8, 3, C.bois, { rangs = 2, large = 1 })
	for _, x in { -2.6, 2.6 } do
		m.bois:tube({ V(VITRINE + x, 4.8, 0), V(VITRINE + x, 5.7, -2.2) }, 0.24, C.boisSombre, { pans = 4, uni = true })
	end
	Batir.lanterne(m, sur(front, PORTE - 2.1, 4.6), 0.85)
	-- Enseigne découpée en forme de pain
	local sign = sur(front, PORTE, 6.9) * CF(0, 0, -0.2)
	m.lisse:pave(V(3.2, 1.2, 0.3), sign, CROUTE, { axe = 1, arete = 0.4, uni = true })
	for i = -1, 1 do
		m.lisse:pave(V(0.2, 0.9, 0.34), sign * CF(i * 0.8, 0, -0.02) * tourne(0, 0, 24), clair(MIE, 0.3), { uni = true })
	end
	for _, x in { -3.6, 0, 3.6 } do
		Batir.fenetre(m, sur(faces[2], x, 4), 1.6, 1.9, if x == 0 then { volets = C.toitClair } else {})
	end
	Batir.fenetre(m, sur(faces[2], 0, 11), 1.4, 1.4, { appui = false })
	Batir.fenetre(m, sur(faces[4], 2.4, 4), 1.8, 1.9, { volets = C.toitClair, fleurs = 1 })
	-- Le dos : deux fenêtres, et le bois des fours entre elles
	for _, x in { -6.4, 6.4 } do
		Batir.fenetre(m, sur(faces[3], x, 4.4), 1.9, 2, { volets = C.toitClair, fleurs = 2 })
	end
	Annexes.bucher(m.bois, sur(faces[3], 0, 0) * CF(0, 0, -0.2), BUCHER.cols, BUCHER.rows)
	Batir.lierre(m, { { -4.6, 1.8, 1.5 }, { -4.2, 3.2, 1.7 }, { -4.8, 4.7, 1.5 }, { -3.8, 6, 1.4 } }, faces[4][1], C.rose)
	panier(m.lisse, CF(4.4, 0, -1.3))
end

-- Boulangerie à colombages, toit rouge et auvent rayé
allures[2] = function(m)
	local top = 9.4
	Batir.soubassement(m, W, D, 1.4, CENTRE)
	m.mur:pave(V(W, top - 1.2, D), CENTRE * CF(0, 1.2 + (top - 1.2) / 2, 0), C.creme, { force = 0.4 })
	Batir.angles(m, W, D, top - 0.55, CENTRE, C.boisSombre, 0.8)
	local faces = Batir.faces(W, D, CENTRE)
	colombage(m, faces[1], 5.7, top - 0.5, 7, { 1, 7 }, C.boisSombre)
	colombage(m, faces[2], 1.4, top, 4, { 1, 4 }, C.boisSombre)
	colombage(m, faces[3], 1.4, top - 0.5, 6, { 1, 3, 6 }, C.boisSombre)
	colombage(m, faces[4], 1.4, top, 4, { 2, 3 }, C.boisSombre)
	Batir.comble(m, W, D, top, { { 0, 6 }, { D / 2 + 1.3, 0 } }, CENTRE, C.rouge, { pignon = { m.bois, C.boisClair }, rangs = 6, large = 1.6, debord = 1 })
	fournil(m, C.brique, 5.2)
	local front = faces[1]
	Batir.porte(m, sur(front, PORTE, 0), 2.8, 4.8, { couleur = C.rouge, cintre = true, marche = true, vitre = true })
	vitrine(m, sur(front, VITRINE, 1.9), 5, 2.9, C.creme, false)
	Batir.auvent(m, sur(front, VITRINE, 6.7) * CF(0, 0, -0.1), 6.6, 2.9, 1.3, C.rouge)
	potence(m, sur(front, PORTE - 2.35, 7.4), 1, C.jaune)
	for _, x in { W / 7, W * 2 / 7 } do -- au milieu d'une travée
		Batir.fenetre(m, sur(front, x, 7.6), 1.5, 1.4, {})
	end
	Batir.lanterne(m, sur(front, PORTE + 2, 5), 0.95)
	for _, x in { -3.2, 3.2 } do
		Batir.fenetre(m, sur(faces[2], x * 0.5, 5), 1.7, 2, { fleurs = 2 })
		Batir.fenetre(m, sur(faces[4], x * 1.5, 5), 1.7, 2, { fleurs = 3 })
	end
	for _, i in { 2, 4 } do
		Batir.fenetre(m, sur(faces[i], 0, top + 1.9), 1.8, 1.8, { appui = false })
	end
	-- Le dos : une fenêtre dans deux travées, et le bois des fours entre elles
	for _, x in { -W / 4, W / 4 } do
		Batir.fenetre(m, sur(faces[3], x, 5), 1.5, 2.1, { volets = C.rouge, fleurs = 2 })
	end
	Annexes.bucher(m.bois, sur(faces[3], 0, 0) * CF(0, 0, -0.2), BUCHER.cols, BUCHER.rows)
	panier(m.lisse, CF(4.2, 0, -1.4))
	panier(m.lisse, CF(10.3, 0, -1.5) * tourne(0, 60, 0))
end

-- Maison de brique et étage à colombages, toit bleu, lucarnes et terrasse
allures[3] = function(m)
	local floor, top = 6.4, 11
	Batir.soubassement(m, W, D, 1.4, CENTRE)
	m.pierre:pave(V(W, floor - 1.2, D), CENTRE * CF(0, 1.2 + (floor - 1.2) / 2, 0), C.brique, { force = 0.45 })
	local low = Batir.faces(W, D, CENTRE)
	for f, face in low do
		local half = (face[2] :: number) / 2
		local spots = {}
		for i = 0, 8 do
			table.insert(spots, { ((i * 7 + f * 3) % 9 / 4 - 1) * (half - 0.9), 1.9 + (i * 1.7 + f) % 4 })
		end
		if f > 1 then
			Batir.briques(m.pierre, spots, face[1], C.brique)
		end
		for _, s in { -1, 1 } do
			for i = 0, 5 do
				local long = if i % 2 == 0 then 1.3 else 0.8
				m.pierre:carreau(V(long, 0.8, 0.2), (face[1] :: CFrame) * CF(s * (half - long / 2 + 0.06), 1.85 + i * 0.84, -0.04), if i % 2 == 0 then clair(C.pierre, 0.25) else C.pierre, { arete = 0.07, uni = true })
			end
		end
	end
	-- Étage en encorbellement
	local wide, deep = W + 1, D + 1
	m.bois:pave(V(wide + 0.2, 0.5, deep + 0.2), CENTRE * CF(0, floor, 0), C.boisSombre, { arete = 0.1, uni = true })
	m.mur:pave(V(wide, top - floor, deep), CENTRE * CF(0, (top + floor) / 2, 0), C.creme, { force = 0.3 })
	Batir.angles(m, wide, deep, top - floor - 0.5, CENTRE, C.boisSombre, 0.7, floor)
	local high = Batir.faces(wide, deep, CENTRE)
	colombage(m, high[1], floor + 0.2, top - 0.5, 8, { 1, 8 }, C.boisSombre)
	colombage(m, high[2], floor + 0.2, top, 4, { 1, 4 }, C.boisSombre)
	colombage(m, high[3], floor + 0.2, top - 0.5, 8, { 1, 3, 6, 8 }, C.boisSombre)
	colombage(m, high[4], floor + 0.2, top, 4, { 1, 4 }, C.boisSombre)
	local ridge = Batir.comble(m, wide, deep, top, { { 0, 6.4 }, { deep / 2 + 1.2, 0 } }, CENTRE, C.bleu, { pignon = { m.mur, C.creme }, rangs = 6, large = 1.6, debord = 1 })
	for _, x in { 2.6, 8.2 } do
		Batir.lucarne(m, CF(x, top + 0.4, 0.5), 3, 2.5, 3.8, C.creme, C.bleu)
	end
	-- Pain doré géant sur le faîte
	local loaf = CENTRE * CF(5.4, ridge + 0.75, 0)
	m.lisse:boule(V(6.4, 2.1, 2.5), loaf, CROUTE, "boule", { finesse = 1 })
	for i = -2, 2 do
		m.lisse:pave(V(0.42, 0.24, 1.5 - math.abs(i) * 0.24), loaf * CF(i * 1, 0.98 - i * i * 0.13, 0) * tourne(0, 28, -i * 9), clair(MIE, 0.35), { arete = 0.06, uni = true })
	end
	fournil(m, sombre(C.brique, 0.08), 5.4)
	local front = low[1]
	Batir.porte(m, sur(front, PORTE, 0), 2.9, 4.8, { couleur = C.bleu, cintre = true, marche = true, vitre = true })
	vitrine(m, sur(front, VITRINE, 1.8), 5.4, 3, C.creme, true)
	Batir.auvent(m, sur(front, VITRINE - 2.4, 6.3) * CF(0, 0, -0.5), 11.6, 3, 1.2, C.rouge)
	potence(m, sur(high[1], 0.1, 8.4), 1.1, C.jaune)
	for _, x in { 4.5, 7.5 } do -- au milieu d'une travée
		Batir.fenetre(m, sur(high[1], x, 8.8), 1.7, 2, { fleurs = x // 1 })
	end
	Batir.lanterne(m, sur(front, 11, 4.8), 1)
	for _, i in { 2, 4 } do
		for _, x in { -3.4, 3.4 } do
			Batir.fenetre(m, sur(low[i], x, 3.7), 2, 2.4, { cintre = true, fleurs = i })
			Batir.fenetre(m, sur(high[i], x * 0.5, 8.8), 1.6, 1.9, {})
		end
		Batir.fenetre(m, sur(high[i], 0, top + 2), 1.7, 2, { cintre = true })
	end
	for _, x in { -7.5, -2.5, 2.5, 7.5 } do
		Batir.fenetre(m, sur(low[3], x, 3.7), 1.8, 2.3, { cintre = true, fleurs = 5 })
	end
	panier(m.lisse, CF(4.2, 0, -1.4))
	panier(m.lisse, CF(10.9, 0, -1.6) * tourne(0, 60, 0))
end

-- Grande pâtisserie : pierre claire, pilastres dorés, comble bleu à la Mansart et rotonde à la brioche géante
allures[4] = function(m)
	local floor, top = 6.8, 12
	local white, gold = clair(C.pierre, 0.42), C.jaune
	Batir.soubassement(m, W, D, 1.4, CENTRE)
	m.mur:pave(V(W, top - 1.2, D), CENTRE * CF(0, 1.2 + (top - 1.2) / 2, 0), C.creme, { force = 0.4 })
	local faces = Batir.faces(W, D, CENTRE)
	for i, face in faces do
		local cf, half = face[1] :: CFrame, (face[2] :: number) / 2
		local bays = if i % 2 == 1 then 6 else 4
		for k = 0, bays do
			local x = -half + k * half * 2 / bays
			local y0 = if i == 1 then floor else 1.3
			m.pierre:pave(V(0.85, top - 1.4 - y0, 0.5), cf * CF(x, (top - 1.4 + y0) / 2, -0.05), white, { arete = 0.08, uni = true })
			m.lisse:pave(V(1.15, 0.4, 0.75), cf * CF(x, top - 2.3, -0.12), gold, { arete = 0.08, uni = true })
		end
		m.pierre:pave(V(half * 2 + 0.6, 0.5, 0.8), cf * CF(0, floor, -0.12), white, { arete = 0.1, uni = true })
		m.pierre:pave(V(half * 2 + 1.1, 0.6, 1.1), cf * CF(0, top - 1.4, -0.12), white, { arete = 0.14, uni = true })
		-- Gouttes de glaçage rose sous la corniche
		local drips = math.round(half * 2 / 1.1)
		for k = 0, drips - 1 do
			local long = 0.5 + (k * 3 % 4) * 0.22
			m.lisse:pave(V(0.72, long, 0.24), cf * CF(-half + (k + 0.5) * half * 2 / drips, top - 1.65 - long / 2, -0.34), C.rose, { arete = 0.08, uni = true })
		end
		m.lisse:pave(V(half * 2 + 0.2, 0.34, 0.3), cf * CF(0, top - 1.62, -0.36), C.rose, { arete = 0.08, uni = true })
	end
	-- Comble brisé : raide en bas, doux en haut
	local ridge = Batir.comble(m, W, D, top, { { 0, 7 }, { 3.6, 5.6 }, { D / 2 + 0.8, 0 } }, CENTRE, C.bleu, { pignon = { m.mur, C.creme }, rangs = 3, large = 1.5, debord = 0.7, faite = gold })
	for _, x in { -8.6, -3.4 } do
		Batir.lucarne(m, CF(x, top + 0.6, 0.4), 2.7, 2.6, 3.2, C.creme, C.bleu, { poteaux = gold })
	end
	fournil(m, C.brique, 5.6)
	local front = faces[1]
	-- Rotonde au-dessus de la boutique, coiffée d'une brioche géante. drum : un pan devant, pas une arête
	local tower = CF(VITRINE + 0.6, 0, 1.2)
	local drum = tower * tourne(0, 18, 0)
	m.pierre:tour({ { 3.5, floor + 0.1 }, { 3.5, floor + 0.7 }, { 3.2, floor + 0.8 } }, drum, white, { pans = 10, uni = true })
	m.mur:tour({ { 3.1, floor + 0.6 }, { 3.1, top + 3.4 } }, drum, C.creme, { pans = 10, ouvert = true, force = 0.35 })
	for i = 0, 9 do
		local side = tower * tourne(0, i * 36 + 18, 0)
		m.pierre:pave(V(0.5, top + 2.8 - floor, 0.4), side * CF(0, (top + 3.4 + floor + 0.6) / 2, -3.1), white, { uni = true })
		local face = tower * tourne(0, i * 36, 0) * CF(0, 0, -3.1 * math.cos(math.pi / 10))
		-- Seulement celles qui sortent du mur, puis du toit
		if i <= 1 or i >= 9 then
			Batir.fenetre(m, face * CF(0, 9.6, 0), 1.1, 2.9, { cintre = true, cadre = gold, appui = false })
		end
		if i <= 2 or i >= 8 then
			Batir.fenetre(m, face * CF(0, 13.7, 0), 1.1, 1.9, { cintre = true, cadre = gold, appui = false })
		end
	end
	m.pierre:tour({ { 3.2, top + 3.2 }, { 3.9, top + 3.5 }, { 3.9, top + 4 }, { 3.4, top + 4.1 } }, drum, white, { pans = 10, uni = true })
	-- Moule cannelé et sa brioche
	local cup = tower * CF(0, top + 4, 0)
	for i = 0, 15 do
		m.lisse:pave(V(1.05, 2, 0.5), cup * tourne(0, i * 22.5, 0) * CF(0, 1, -2.9) * tourne(-14, 0, 0), if i % 2 == 0 then C.rose else C.creme, { arete = 0.1, uni = true })
	end
	m.lisse:tour({ { 2.6, 0.2 }, { 3.2, 1.7 }, { 3.7, 2.4 }, { 3.5, 3.3 }, { 2.4, 4.2 }, { 0, 4.5 } }, cup, CROUTE, { pans = 14, uni = true })
	m.lisse:boule(V(3.4, 3, 3.4), cup * CF(0, 5.1, 0), clair(CROUTE, 0.14), "boule", { finesse = 1 })
	-- Sucre perlé sur le dôme
	for i = 0, 11 do
		local a, ring = i * 2.4, i % 3
		local r = 1.9 + ring * 0.5
		m.lisse:losange(V(0.4, 0.28, 0.4), cup * CF(math.cos(a) * r, ({ 4.28, 4.22, 3.8 })[ring + 1], math.sin(a) * r), clair(C.creme, 0.4), { uni = true })
	end
	Batir.porte(m, sur(front, PORTE, 0), 3.1, 5, { couleur = C.bleu, cintre = true, marche = true, vitre = true, cadre = gold })
	vitrine(m, sur(front, VITRINE, 1.8), 5.6, 3.1, gold, true)
	Batir.auvent(m, sur(front, VITRINE - 2.4, 6.6) * CF(0, 0, -0.2), 12, 3.2, 1.2, C.rouge)
	-- Cartouche doré au pain
	local seal = sur(front, 0.1, 9.4) * CF(0, 0, -0.35)
	m.lisse:cylindre(0.3, 2.9, seal * DEVANT, gold, 16, { uni = true })
	m.lisse:cylindre(0.36, 2.4, seal * DEVANT, C.bleu, 16, { uni = true })
	m.lisse:pave(V(1.8, 0.7, 0.3), seal * CF(0, 0, -0.22) * tourne(0, 0, 26), CROUTE, { axe = 1, arete = 0.2, uni = true })
	for i = -1, 1 do
		m.lisse:pave(V(0.13, 0.54, 0.34), seal * CF(0, 0, -0.24) * tourne(0, 0, 26) * CF(i * 0.45, 0, 0) * tourne(0, 0, 24), clair(MIE, 0.3), { uni = true })
	end
	for _, s in { -1, 1 } do
		Batir.lanterne(m, sur(front, PORTE + s * 2.3, 5) * CF(0, 0, -0.05), 1.05)
	end
	-- Une fenêtre au milieu de chaque travée, entre les pilastres, sous les gouttes de glaçage
	for _, i in { 2, 4 } do
		for k = 1, 4 do
			local x = (k - 2.5) * D / 4
			-- L'eau des tuyaux arrive au pied de la dernière travée de droite : pas de fleurs
			Batir.fenetre(m, sur(faces[i], x, 4), 1.4, 2.8, { cintre = true, cadre = gold, fleurs = if i == 4 or k < 4 then i else nil })
			Batir.fenetre(m, sur(faces[i], x, 8.3), 1.4, 1.9, { cintre = true })
		end
		Batir.fenetre(m, sur(faces[i], 0, top + 2.4), 1.9, 2.2, { cintre = true, cadre = gold })
	end
	for k = 1, 6 do
		local x = (k - 3.5) * W / 6
		Batir.fenetre(m, sur(faces[3], x, 8.3), 1.6, 1.9, { cintre = true })
		if k ~= 3 then
			Batir.fenetre(m, sur(faces[3], x, 4), 1.7, 2.8, { cintre = true, cadre = gold, fleurs = k })
		end
	end
	-- Porte de service, et ses sacs de farine
	Batir.porte(m, sur(faces[3], -W / 12, 0), 2, 4.4, { couleur = C.bleu, cintre = true, marche = true, cadre = gold })
	-- Fleurons du faîte
	for i = 0, 6 do
		m.lisse:losange(V(0.5, 0.95, 0.5), CENTRE * CF(-W / 2 + 0.8 + i * 2.2, ridge + 0.8, 0), gold, { uni = true })
	end
	panier(m.lisse, CF(4.3, 0, -1.6))
	panier(m.lisse, CF(11.2, 0, -1.8) * tourne(0, 60, 0))
end

----------------------------------------------------------------------------------------------------
-- Ce qui s'ajoute four après four

-- Bouche de four allumée, posée devant son arcade : voûte de briques, braises, flammes, porte de fonte et pains qui dorent
local function bouche(m: any)
	local arc = { P(-0.92, 0), P(0.92, 0), P(0.92, 1.24), P(0.58, 1.88), P(0, 2.12), P(-0.58, 1.88), P(-0.92, 1.24) }
	m.lisse:contour(arc, 0.1, CF(0, 0, -0.24), C.encre, { uni = true })
	-- Voussoirs
	for i = 0, 8 do
		local a = math.rad(i * 22.5)
		m.lisse:pave(V(0.42, 0.36, 0.5), CF(-math.cos(a) * 1.12, 1.18 + math.sin(a) * 1.14, -0.32) * tourne(0, 0, 90 - i * 22.5), if i == 4 then clair(C.pierre, 0.2) elseif i % 2 == 0 then C.brique else clair(C.brique, 0.14), { arete = 0.05, uni = true })
	end
	for _, s in { -1, 1 } do
		for k = 0, 2 do
			m.lisse:pave(V(0.4, 0.38, 0.5), CF(s * 1.13, 0.2 + k * 0.4, -0.32), if k % 2 == 0 then clair(C.brique, 0.1) else C.brique, { arete = 0.05, uni = true })
		end
	end
	-- Braises et flammes, au fond
	m.lumiere:pave(V(1.7, 0.3, 0.12), CF(0, 0.2, -0.34), C.orange, { uni = true })
	for i, flame in { { -0.55, 0.9 }, { -0.15, 1.35 }, { 0.3, 1.1 }, { 0.62, 0.75 } } do
		local x, tall = flame[1], flame[2]
		m.lumiere:contour({ P(-0.24, 0), P(0.24, 0), P(0.16, tall * 0.5), P(0.04 * (i % 2 * 2 - 1), tall), P(-0.2, tall * 0.45) }, 0.08, CF(x, 0.3, -0.36), if i % 2 == 0 then C.jaune else C.orange, { uni = true })
	end
	-- Pains sur la sole
	miche(m.lisse, CF(-0.4, 0.06, -0.72), 0.8)
	miche(m.lisse, CF(0.44, 0.06, -0.78), 0.7)
	-- Porte de fonte ouverte sur le côté
	local door = CF(1.02, 0.1, -0.6) * tourne(0, 72, 0)
	m.lisse:contour({ P(0, 0), P(1.5, 0), P(1.5, 1.1), P(1.2, 1.6), P(0.75, 1.8), P(0.3, 1.6), P(0, 1.1) }, 0.14, door, C.fer, { arete = 0.04, uni = true })
	m.lisse:tube({ door * V(1.2, 0.6, -0.1), door * V(1.2, 0.8, -0.3), door * V(1.2, 1.1, -0.3), door * V(1.2, 1.3, -0.1) }, 0.09, C.jaune, { pans = 4, uni = true })
end

-- Souche de cheminée et sa mitre, sur le toit
local function souche(m: any)
	Batir.cheminee(m, CFrame.identity, V(1.7, 8.2, 1.7), C.brique, 1)
end

-- Échelle de boulanger pleine de plaques, et longue pelle appuyée
local function echelle(m: any)
	for _, x in { -0.95, 0.95 } do
		for _, z in { -0.7, 0.7 } do
			m.lisse:pave(V(0.16, 4.4, 0.16), CF(x, 2.3, z), C.acier, { uni = true })
			m.lisse:cylindre(0.14, 0.4, CF(x, 0.16, z) * COUCHE, C.encre, 7, { uni = true })
		end
	end
	for k = 0, 4 do
		m.lisse:pave(V(1.95, 0.1, 1.6), CF(0, 0.6 + k * 0.86, 0), clair(C.acier, 0.2), { uni = true })
		for i = 0, 1 do
			if k % 2 == 0 then
				brioche(m.lisse, CF(-0.46 + i * 0.92, 0.65 + k * 0.86, -0.1), 0.62)
			else
				baguette(m.lisse, CF(0, 0.8 + k * 0.86, -0.35 + i * 0.6), 1.7)
			end
		end
	end
	local peel = CF(1.7, 0.1, 0.5) * tourne(7, 0, 5)
	m.lisse:tube({ peel * V(0, 0, 0), peel * V(0, 4.6, 0) }, 0.15, C.boisClair, { pans = 5, uni = true })
	m.lisse:contour({ P(-0.42, 0), P(0.42, 0), P(0.5, 1), P(0, 1.36), P(-0.5, 1) }, 0.08, peel * CF(0, 4.5, 0), C.bois, { uni = true })
end

----------------------------------------------------------------------------------------------------

-- Par allure : hauteur des murs, et baie des rouages { x, y, avancée, taille }
local MURS = { 9.2, 9.4, 11, 12 }
local BAIES = { { -6, 6.5, -0.1, 0.42 }, { -6, 7, -0.3, 0.4 }, { -6, 8.4, -0.8, 0.48 }, { -6, 8.65, -0.4, 0.42 } }

-- Où entre l'eau des tuyaux : au pied du mur, côté allée, face vers -Z (voir Irrigation)
function Boulangerie.eau(_: number): CFrame
	return CF(W / 2, 0, D - 1.4) * CFrame.Angles(0, -math.pi / 2, 0)
end

function Boulangerie.build(model: Instance, base: CFrame, ranks: { [string]: number }, look: number)
	local parts = Bloc.moule(model, "boulangerie:" .. look, base, allures[look], { fondre = FONDRE })
	if parts.verre then
		parts.verre:AddTag("Fenetre")
	end
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
		parts.lumiere:SetAttribute("Toujours", true) -- le feu du four y est aussi
	end
	Bloc.mur(model, V(W, MURS[look] + 3, D), base * CENTRE * CF(0, (MURS[look] + 3) / 2, 0), Enum.Material.Brick)
	Bloc.mur(model, V(11, 2, 1.6), base * CF(-6, 1, -0.8), Enum.Material.Brick)
	Bloc.mur(model, V(6.4, 5, 1.8), base * CF(VITRINE, 2.5, -0.9), Enum.Material.Wood)
	if look <= 2 then
		Bloc.mur(model, V(BUCHER.cols * 0.62, BUCHER.rows * 0.54, 1.4), base * CF(0, BUCHER.rows * 0.27, D + 0.7), Enum.Material.Wood)
	end

	-- Un four allumé et sa cheminée par rang, en plus du premier
	for i = 0, math.min(ranks.ovens or 0, 3) do
		Bloc.moule(model, "boulangerie:four", base * CF(four(i), 1.6, -0.2), bouche, { fondre = TOUT, ombre = false })
		local stack = base * CF(four(i), MURS[look] + 0.5, D / 2 + 2.9)
		Bloc.moule(model, "boulangerie:cheminee", stack, souche, { fondre = TOUT })
		Bloc.fumee(model, stack * CF(0, 9.5, 0), 0.9)
	end
	Bloc.repere(model, "Four", base * CF(four(0), 1.6, -0.2)) -- d'où vient le bruit du feu (voir client/Sons)
	Bloc.moule(model, "boulangerie:echelle", base * CF(-13.1, 0, -1.6) * tourne(0, -16, 0), echelle, { fondre = TOUT })
	Bloc.mur(model, V(2.4, 4.6, 2), base * CF(-13.1, 2.3, -1.6), Enum.Material.Metal)

	Annexes.reserve(model, base * CF(-18.6, 0, 4.4), ranks.input or 0)
	Annexes.sortie(model, base * CF(18.2, 0, 7), ranks.output or 0)
	Annexes.presse(model, base * CF(17.6, 0, -5), ranks.compactor or 0)
	local bay = BAIES[look]
	Annexes.rouages(model, base * CF(bay[1], bay[2], bay[3]), ranks.speed or 0, bay[4])
	Annexes.honneur(model, base * CF(-18, 0, -9.6) * tourne(0, -16, 0), ranks.worker or 0)
end

return Boulangerie
