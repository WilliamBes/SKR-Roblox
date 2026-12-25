-- Le poulailler, sous quatre allures selon la part des améliorations achetées : une cabane sur pilotis, un poulailler de
-- ferme, un grand poulailler à colombages, puis le palais des poules. Chaque branche ajoute ce qu'on achète : poules et
-- poussins dans l'enclos, broyeur, réserve de blé, sortie des caisses, presse, rouages, étoiles de l'éleveur.
-- base : au sol, au centre du bâtiment, façade vers -Z ; l'enclos est devant, jusqu'à 12 studs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Animaux = require(script.Parent.Animaux)
local Annexes = require(script.Parent.Annexes)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Poulailler = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE = Roues.COUCHE

local BLE = C.paille:Lerp(C.jaune, 0.45)
local FONDRE = { "pierre", "metal", "terre", "toit", "mur" }
local TOUT = { "bois", "pierre", "metal", "terre", "toit", "mur" }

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
-- Morceaux propres aux poules

-- Trappe à poules : passage voûté, porte levée et échelle à tasseaux jusqu'au sol. cf : au seuil, sur le mur ; drop : hauteur
local function trappe(m: any, cf: CFrame, width: number, height: number, drop: number, reach: number, frame: Color3)
	local hole = { P(-width / 2, 0), P(width / 2, 0), P(width / 2, height * 0.62), P(width * 0.32, height * 0.92), P(0, height), P(-width * 0.32, height * 0.92), P(-width / 2, height * 0.62) }
	m.lisse:contour(hole, 0.1, cf * CF(0, 0, -0.16), C.encre, { uni = true })
	-- Paille qui dépasse
	for i = 0, 3 do
		m.lisse:losange(V(0.75, 0.3, 0.5), cf * CF(-width * 0.36 + i * width * 0.24, 0.12, -0.28 - (i % 2) * 0.12) * tourne(0, i * 40, 8), C.paille, { uni = true })
	end
	for i = 2, #hole do
		local a, b = hole[i], hole[i % #hole + 1]
		Batir.poutre(m, { a.X, a.Y }, { b.X, b.Y }, 0.34, cf * CF(0, 0, -0.12), frame, 0.42)
	end
	-- Porte à guillotine, levée au-dessus
	m.lisse:pave(V(width * 0.92, height * 0.5, 0.14), cf * CF(0, height * 1.3, -0.2), C.rouge, { arete = 0.05, uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.24, height * 1.55, 0.3), cf * CF(s * (width / 2 + 0.16), height * 0.78, -0.16), frame, { uni = true })
	end
	local top, foot = cf * V(0, -0.05, -0.2), cf * V(0, -drop + 0.1, -reach)
	local ramp = CFrame.lookAt((top + foot) / 2, foot)
	local long = (foot - top).Magnitude
	m.bois:pave(V(width, 0.2, long), ramp, C.boisClair, { axe = 3, uni = true })
	for i = 1, math.floor(long / 0.62) do
		m.bois:pave(V(width, 0.16, 0.2), ramp * CF(0, 0.16, long / 2 - i * 0.62 + 0.2), C.boisSombre, { uni = true })
	end
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.14, 0.34, long), ramp * CF(s * width / 2, 0.08, 0), C.bois, { uni = true })
	end
end

-- Pondoirs accrochés à un mur : cases garnies de paille et d'œufs sous un couvercle en pente. cf : au bas, sur le mur
local function pondoirs(m: any, cf: CFrame, count: number, wood: Color3, lid: Color3)
	local wide = count * 1.5 + 0.2
	m.bois:pave(V(wide, 0.2, 1.7), cf * CF(0, 0.1, -0.85), wood, { uni = true })
	for i = 0, count do
		m.bois:contour({ P(0, 0), P(1.7, 0), P(1.7, 1.3), P(0, 2.1) }, 0.18, cf * CF(-wide / 2 + 0.1 + i * 1.5, 0.1, 0) * tourne(0, 90, 0), wood, { uni = true })
	end
	for i = 0, count - 1 do
		local x = -wide / 2 + 0.85 + i * 1.5
		m.lisse:boule(V(1.2, 0.7, 1.3), cf * CF(x, 0.42, -0.85), C.paille, "caillou", { graine = i + 1, finesse = 0 })
		for k = 0, i % 2 do
			m.lisse:boule(V(0.36, 0.46, 0.36), cf * CF(x + (k - 0.4) * 0.36, 0.84, -1.05 + k * 0.2), choix({ C.creme, C.boisClair }, i + k), "boule", { finesse = 0 })
		end
		m.bois:pave(V(1.36, 0.5, 0.16), cf * CF(x, 0.4, -1.66), clair(wood, 0.1), { uni = true })
	end
	local slope = math.atan2(0.8, 1.7)
	for i = 0, 2 do
		m.bois:pave(V(wide + 0.4, 0.14, 0.74), cf * CF(0, 1.96, -0.94) * CFrame.Angles(-slope, 0, 0) * CF(0, 0.1 - i * 0.02, 0.66 - i * 0.66), sombre(lid, i * 0.06), { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Les quatre allures. Le bâtiment est centré à z = 4.5, sa façade à 4.5 moins la moitié de sa profondeur

local allures: { (any) -> () } = {}

-- Cabane sur pilotis, en planches de récupération
allures[1] = function(m)
	local w, d, floor, high = 14.4, 9.4, 1.9, 6.3
	local at = CF(0, 0, 4.5)
	local old = C.vieuxBois
	for i, x in { -6.3, 0, 6.3 } do
		for k, z in { -3.9, 3.9 } do
			m.pierre:tour({ { 0.95, 0 }, { 0.8, 0.75 }, { 0.62, 1.35 }, { 0, 1.35 } }, at * CF(x, 0, z) * tourne(0, i * 31 + k * 17, 0), choix({ C.pierre, clair(C.pierre, 0.12), sombre(C.pierre, 0.08) }, i + k), { pans = 7 })
		end
	end
	for _, z in { -3.9, 3.9 } do
		m.bois:pave(V(w + 0.5, 0.5, 0.6), at * CF(0, 1.55, z), C.boisSombre, { axe = 1, arete = 0.08, uni = true })
	end
	m.bois:pave(V(w + 0.3, 0.3, d + 0.3), at * CF(0, floor - 0.12, 0), C.bois, { uni = true })
	local roof = { { 0, 4.1 }, { d / 2 + 1.1, 0 } }
	Batir.noyau(m, w, d, floor, floor + high, roof, at, sombre(old, 0.5))
	local faces = Batir.faces(w, d, at * CF(0, floor, 0))
	for i, face in faces do
		Batir.bardage(m.bois, face[2], high, face[1], old, { graine = i * 2, large = 0.86, sombre = sombre(old, 0.2) })
	end
	Batir.angles(m, w, d, high - 0.35, at, C.boisSombre, 0.6, floor)
	Batir.comble(m, w, d, floor + high, roof, at, C.toit, { rives = C.boisClair, rive = 0.5, pignon = { m.bois, sombre(old, 0.06) }, rangs = 4, large = 1.7, debord = 0.9 })
	local front = faces[1]
	trappe(m, sur(front, -4.4, 0.1), 2.3, 2.7, floor + 0.1, 3.7, C.boisClair)
	-- Fenêtre, son volet de travers
	Batir.fenetre(m, sur(front, 0.2, 3.7), 2, 1.9, { cadre = C.boisClair })
	m.lisse:carreau(V(1.05, 2.1, 0.2), sur(front, 1.95, 3.62) * tourne(0, 0, -7), C.toitClair, { arete = 0.05 })
	m.lisse:carreau(V(1.05, 2.1, 0.2), sur(front, -1.55, 3.7), C.toitClair, { arete = 0.05 })
	-- Planches neuves clouées en travers, fer à cheval
	for i, plank in { { 4.6, 1.3, 3.6, 5 }, { 5.2, 5.1, 2.8, -8 } } do
		m.bois:carreau(V(plank[3], 0.66, 0.2), sur(front, plank[1], plank[2]) * CF(0, 0, -0.14) * tourne(0, 0, plank[4]), choix({ C.boisClair, C.bois }, i), { arete = 0.05, uni = true })
		for _, s in { -1, 1 } do
			m.lisse:losange(V(0.2, 0.2, 0.16), sur(front, plank[1], plank[2]) * tourne(0, 0, plank[4]) * CF(s * plank[3] * 0.42, 0, -0.27), C.fer, { uni = true })
		end
	end
	m.lisse:tour({ { 0.5, -0.07 }, { 0.5, 0.07 }, { 0.32, 0.07 }, { 0.32, -0.07 } }, sur(front, -4.4, 5.9) * CF(0, 0, -0.18) * Roues.DEVANT * tourne(0, 120, 0), C.fer, { pans = 9, de = 0, a = 300, boucle = true, uni = true })
	-- Pondoirs sur un pignon, échelle et porte de la fermière sur l'autre
	pondoirs(m, sur(faces[2], 0, 1), 3, C.bois, C.toitClair)
	Batir.porte(m, sur(faces[4], 0.6, 0), 2.5, 4.4, { bois = C.bois, cadre = C.boisClair })
	Annexes.echelle(m.bois, at * V(-w / 2 - 1.7, 0, -0.6), at * V(-w / 2 - 0.2, floor, -0.6), 2.2, V(-1, 0, 0), C.boisSombre, 0.26)
	Batir.lanterne(m, sur(faces[4], -1.7, 4), 0.8)
	-- Le dos : une fenêtre à volets et deux planches de rechange
	Batir.fenetre(m, sur(faces[3], 1.6, 3.5), 2, 1.9, { cadre = C.boisClair, volets = C.toitClair, fleurs = 4, bac = C.boisClair })
	for i, plank in { { -3.7, 4.7, 2.9, 7 }, { -4.6, 1.7, 2.6, -5 } } do
		m.bois:carreau(V(plank[3], 0.66, 0.2), sur(faces[3], plank[1], plank[2]) * CF(0, 0, -0.14) * tourne(0, 0, plank[4]), choix({ C.boisClair, C.bois }, i), { arete = 0.05, uni = true })
	end
	-- Paille sous le plancher
	m.lisse:boule(V(3.4, 1.4, 2.4), at * CF(3.2, 0.5, -3.2), C.paille, "caillou", { graine = 5, finesse = 0 })
end

-- Poulailler de ferme : soubassement de pierre, planches peintes, toit rouge et lanterneau
allures[2] = function(m)
	local w, d, stone, top = 18, 11, 1.4, 9
	local at = CF(0, 0, 4.5)
	local paint = C.creme:Lerp(C.paille, 0.6)
	local roof = { { 0, 5 }, { d / 2 + 1.2, 0 } }
	Batir.soubassement(m, w, d, stone, at)
	Batir.noyau(m, w, d, stone, top, roof, at, sombre(paint, 0.4))
	local faces = Batir.faces(w, d, at)
	for i, face in faces do
		local cf, wide = face[1] :: CFrame, face[2] :: number
		Batir.planches(m.mur, wide, top - stone, cf * CF(0, stone, 0), paint, { large = 1.2, sombre = sombre(paint, 0.08) })
		for _, y in { stone + 0.25, top - 0.3 } do
			Batir.poutre(m, { -wide / 2, y }, { wide / 2, y }, 0.5, cf, C.boisSombre)
		end
		if i ~= 1 then
			for _, s in { -1, 1 } do
				Batir.poutre(m, { s * (wide / 2 - 0.3), stone + 0.4 }, { s * (wide / 2 - 3), top - 0.5 }, 0.4, cf, C.boisSombre)
			end
		end
	end
	Batir.angles(m, w, d, top - 0.55, at, C.boisSombre, 0.8)
	local ridge = Batir.comble(m, w, d, top, roof, at, C.rouge, { pignon = { m.mur, paint }, rangs = 5, large = 1.6, debord = 1 })
	Annexes.lanterneau(m, at * CF(0, ridge - 0.3, 0), 2.5, C.creme, C.rouge, 1)
	local front = faces[1]
	trappe(m, sur(front, -6, stone + 0.1), 2.4, 2.8, stone + 0.1, 3.6, C.creme)
	Batir.porte(m, sur(front, -2.2, 0), 2.6, 5, { couleur = C.rouge, cintre = true, marche = true, vitre = true })
	Batir.fenetre(m, sur(front, 1.6, 5), 1.9, 2.1, { volets = C.rouge, fleurs = 1 })
	Batir.lanterne(m, sur(front, -4.1, 5.6), 0.9)
	-- Pignons : pondoirs et rosier d'un côté, fenêtres de l'autre
	pondoirs(m, sur(faces[2], 0, 2.4), 4, C.bois, C.rouge)
	Batir.fenetre(m, sur(faces[2], 0, 6.8), 2.4, 1.6, { cadre = C.creme })
	for _, x in { -2.4, 2.4 } do
		Batir.fenetre(m, sur(faces[4], x, 5), 1.9, 2.1, { volets = C.rouge, fleurs = 2 })
	end
	for _, i in { 2, 4 } do
		local gable = sur(faces[i], 0, top + 1.6)
		m.lisse:cylindre(0.2, 1.7, gable * CF(0, 0, -0.1) * Roues.DEVANT, C.creme, 10, { uni = true })
		m.lisse:cylindre(0.24, 1.2, gable * CF(0, 0, -0.12) * Roues.DEVANT, C.encre, 10, { uni = true })
	end
	Batir.lierre(m, { { 5, 1.9, 1.5 }, { 5.2, 3.3, 1.7 }, { 4.6, 4.7, 1.5 }, { 5.3, 6, 1.4 } }, faces[4][1], C.rose)
	-- Le dos : deux fenêtres fleuries, un rosier entre elles
	for _, x in { -3.7, 3.7 } do
		Batir.fenetre(m, sur(faces[3], x, 5), 1.9, 2.1, { volets = C.rouge, fleurs = 3 })
	end
	Batir.lierre(m, { { 0.1, 1.9, 1.5 }, { -0.2, 3.3, 1.6 }, { 0.3, 4.8, 1.5 }, { -0.1, 6.2, 1.3 }, { 0.5, 7.3, 1.1 } }, faces[3][1], C.rose)
end

-- Tourelle à pans d'un poulailler : pierre en bas, enduit et poteaux, trous à pigeons, toit pointu et girouette
local function tourelle(m: any, at: CFrame, radius: number, height: number, roof: Color3, trim: Color3, coq: number)
	local sides = 8
	m.pierre:tour({ { radius + 0.45, 0 }, { radius + 0.3, 1.9 }, { radius, 2.1 } }, at, C.pierre, { pans = sides })
	m.lisse:tour({ { radius, 2 }, { radius, height } }, at, C.creme, { pans = sides, ouvert = true, force = 0.4 })
	local flat = radius * math.cos(math.pi / sides)
	local wide = 2 * radius * math.sin(math.pi / sides)
	for i = 0, sides - 1 do
		local side = at * tourne(0, i * 45 + 22.5, 0)
		m.bois:pave(V(0.4, height - 2, 0.4), side * CF(0, 1 + height / 2, -radius + 0.05), trim, { uni = true })
		local face = at * tourne(0, i * 45, 0) * CF(0, 0, -flat)
		for _, y in { height * 0.5, height - 0.2 } do
			m.bois:pave(V(wide + 0.1, 0.42, 0.34), face * CF(0, y, 0), trim, { uni = true })
		end
		-- Une loge d'envol par pan, avec son perchoir
		m.lisse:contour({ P(-0.42, 0), P(0.42, 0), P(0.42, 0.7), P(0.24, 1.05), P(-0.24, 1.05), P(-0.42, 0.7) }, 0.1, face * CF(0, height - 2.7, -0.05), C.encre, { uni = true })
		m.bois:pave(V(wide * 0.8, 0.16, 0.7), face * CF(0, height - 2.85, -0.3), C.bois, { uni = true })
	end
	for _, y in { height + 0.1 } do
		m.lisse:tour({ { radius + 0.5, y - 0.3 }, { radius + 0.7, y } }, at, C.creme, { pans = sides, uni = true })
	end
	Batir.fleche(m, radius + 0.95, radius * 1.95, sides, at * CF(0, height + 0.1, 0), roof)
	if coq > 0 then
		Annexes.girouette(m, at * CF(0, height + radius * 1.95 + 0.6, 0), coq)
	end
end

-- Grand poulailler à colombages : étage, lucarnes et pigeonnier
allures[3] = function(m)
	local w, d, stone, top = 18.6, 12, 2, 10.2
	local at = CF(0, 0, 4.5)
	Batir.soubassement(m, w, d, stone, at)
	m.mur:pave(V(w, top - stone, d), at * CF(0, (top + stone) / 2, 0), C.creme, { force = 0.4 })
	Batir.angles(m, w, d, top - 0.6, at, C.boisSombre, 0.85)
	local faces = Batir.faces(w, d, at)
	-- Par face : travées à croix de l'étage, et poteaux du bas qui laissent la place à une porte ou à une fenêtre à volets
	local crosses = { { 2, 4 }, { 1, 4 }, { 2, 4, 6 }, { 1, 3 } }
	local open = { { 3 }, {}, { 1, 5 }, { 1 } }
	for i, face in faces do
		local cf, half = face[1] :: CFrame, (face[2] :: number) / 2
		for _, y in { stone + 0.25, 6.1, top - 0.25 } do
			Batir.poutre(m, { -half, y }, { half, y }, 0.52, cf, C.boisSombre)
		end
		local bays = if i % 2 == 1 then 6 else 4
		for k = 1, bays - 1 do
			local x = -half + k * half * 2 / bays
			local free = table.find(open[i], k) ~= nil
			if i ~= 1 or not free then
				Batir.poutre(m, { x, if free then 6.1 else stone }, { x, top }, 0.42, cf, C.boisSombre)
			end
		end
		for _, k in crosses[i] do
			local x0, x1 = -half + (k - 1) * half * 2 / bays + 0.2, -half + k * half * 2 / bays - 0.2
			Batir.poutre(m, { x0, 6.3 }, { x1, top - 0.5 }, 0.32, cf, C.boisSombre)
			Batir.poutre(m, { x1, 6.3 }, { x0, top - 0.5 }, 0.32, cf, C.boisSombre)
		end
	end
	local ridge = Batir.comble(m, w, d, top, { { 0, 6 }, { d / 2 + 1.3, 0 } }, at, C.bleu, { pignon = { m.mur, C.creme }, rangs = 6, large = 1.6, debord = 1 })
	for _, x in { -3.4, 4.4 } do
		Batir.lucarne(m, at * CF(x, top + 0.4, -d / 2 + 0.6), 2.9, 2.5, 3.6, C.creme, C.bleu)
	end
	Annexes.lanterneau(m, at * CF(2, ridge - 0.3, 0), 2.2, C.creme, C.bleu, 0)
	local front = faces[1]
	trappe(m, sur(front, -4.6, stone + 0.1), 2.5, 3, stone + 0.1, 3.9, C.creme)
	Batir.porte(m, sur(front, 0, 0), 3, 5.4, { couleur = C.bleu, cintre = true, marche = true, vitre = true })
	-- Porche à deux poteaux
	for _, x in { -2.3, 2.3 } do
		Batir.poteau(m, sur(front, x, 0) * CF(0, 0, -2.3), 6.3, 0.5, C.boisSombre, { jambes = { if x < 0 then -90 else 90 }, jambe = 1.1 })
	end
	Batir.toit(m, 4.4, { { 0, 1.5 }, { 3.1, 0 } }, sur(front, 0, 6.2) * CF(0, 0, -1) * tourne(0, 90, 0), C.bleu, { rangs = 2, large = 1.1, rive = 0.4 })
	Batir.fenetre(m, sur(front, 7.6, 4.2), 1.8, 2.2, { volets = nil, fleurs = 2, cintre = true })
	Batir.lanterne(m, sur(front, -2.9, 5.4), 1)
	tourelle(m, at * CF(-w / 2, 0, -d / 2 + 1.2), 2.7, 14.6, C.bleu, C.boisSombre, 1)
	pondoirs(m, sur(faces[2], 0, 2.6), 5, C.bois, C.bleu)
	for _, s in { -1, 1 } do
		Batir.fenetre(m, sur(faces[2], s * 1.5, 8), 1.6, 1.6, {})
		-- L'eau des tuyaux arrive sous celle de gauche : pas de fleurs
		Batir.fenetre(m, sur(faces[3], s * 6.2, 4.4), 1.9, 2.2, { volets = C.bleu, fleurs = if s > 0 then 2 else nil })
	end
	Batir.fenetre(m, sur(faces[4], -3, 4.4), 1.9, 2.2, { volets = C.bleu, fleurs = 3 })
	Batir.lierre(m, { { 0.2, 2.7, 1.5 }, { -0.4, 4.1, 1.7 }, { 0.3, 5.5, 1.5 }, { -0.1, 6.9, 1.3 } }, faces[3][1], C.rose)
end

-- Palais des poules : deux tourelles, avant-corps à fronton, œuf d'or et oriflammes
allures[4] = function(m)
	local w, d, stone, top = 18.6, 12, 2.4, 11
	local gold = C.jaune
	local at = CF(0, 0, 4.5)
	Batir.soubassement(m, w, d, stone, at)
	m.mur:pave(V(w, top - stone, d), at * CF(0, (top + stone) / 2, 0), C.creme, { force = 0.4 })
	local faces = Batir.faces(w, d, at)
	for i, face in faces do
		local cf, half = face[1] :: CFrame, (face[2] :: number) / 2
		-- Pilastres, bandeau et corniche
		local bays = if i % 2 == 1 then 5 else 3
		for k = 0, bays do
			local x = -half + k * half * 2 / bays
			if i == 1 then
				continue -- la façade a ses trappes et son avant-corps
			end
			m.pierre:pave(V(0.8, top - 0.9 - stone, 0.5), cf * CF(x, (top - 0.9 + stone) / 2, -0.05), clair(C.pierre, 0.35), { arete = 0.08, uni = true })
			m.lisse:pave(V(1.1, 0.4, 0.7), cf * CF(x, top - 1.6, -0.12), gold, { arete = 0.08, uni = true })
		end
		m.pierre:pave(V(half * 2 + 0.4, 0.45, 0.6), cf * CF(0, 6.7, -0.08), clair(C.pierre, 0.25), { arete = 0.08, uni = true })
		m.pierre:pave(V(half * 2 + 0.9, 0.6, 0.9), cf * CF(0, top - 0.95, -0.1), clair(C.pierre, 0.35), { arete = 0.12, uni = true })
	end
	local ridge = Batir.comble(m, w, d, top, { { 0, 6.2 }, { d / 2 + 1.1, 0 } }, at, C.bleu, { pignon = { m.mur, C.creme }, rangs = 6, large = 1.6, debord = 0.8, faite = gold, noue = { 4.1, 0.8 } })
	-- Crête dorée du faîte
	for i = 0, 8 do
		m.lisse:losange(V(0.5, 0.9, 0.5), at * CF(-w / 2 + 0.6 + i * (w - 1.2) / 8, ridge + 0.75, 0), gold, { uni = true })
	end
	-- Avant-corps : arche d'entrée, balcon et fronton à l'œuf d'or
	local front = faces[1]
	local bay = at * CF(0, 0, -d / 2 - 1)
	m.mur:pave(V(6.6, 12, 2.6), bay * CF(0, 6, 1.2), C.creme, { force = 0.4 })
	for _, x in { -3.2, 3.2 } do
		m.pierre:pave(V(0.95, 12, 0.95), bay * CF(x, 6, 0), clair(C.pierre, 0.3), { arete = 0.12 })
		m.lisse:pave(V(1.3, 0.5, 1.3), bay * CF(x, 12, 0), gold, { arete = 0.1, uni = true })
	end
	Batir.comble(m, 5.6, 6.6, 12, { { 0, 4 }, { 4.1, 0 } }, bay * CF(0, 0, 2.5) * tourne(0, 90, 0), C.bleu, { debord = 0.7, rangs = 3, large = 1.3, rives = gold, rive = 0.5, pignon = { m.mur, C.creme }, faite = gold })
	Batir.porte(m, bay, 3.2, 5.6, { couleur = C.bleu, cintre = true, marche = true, double = true, cadre = gold })
	m.pierre:pave(V(6.4, 0.45, 1.9), bay * CF(0, 7.1, -0.9), clair(C.pierre, 0.25), { arete = 0.1 })
	for _, x in { -2.6, 2.6 } do
		m.pierre:pave(V(0.5, 1.1, 1.3), bay * CF(x, 6.4, -0.6), C.pierre, { haut = { 1, 1.5 }, uni = true })
	end
	Batir.gardeCorps(m, bay * V(-3, 7.3, -1.7), bay * V(3, 7.3, -1.7), 1.3, C.creme)
	for _, x in { -3, 3 } do
		m.bois:pave(V(0.34, 1.75, 0.34), bay * CF(x, 8.1, -1.7), C.creme, { arete = 0.06, uni = true })
	end
	Batir.fenetre(m, bay * CF(0, 9.3, -0.12), 2.2, 2.9, { cintre = true, cadre = gold, appui = false })
	local egg = bay * CF(0, 13.4, -0.35)
	m.lisse:cylindre(0.3, 2.3, egg * CF(0, 0, 0.2) * Roues.DEVANT, C.bleu, 14, { uni = true })
	m.lisse:boule(V(1.25, 1.65, 0.7), egg, gold, "boule", { finesse = 1 })
	-- Couronne au sommet
	local crown = bay * CF(0, 16.55, 0.3)
	m.lisse:tour({ { 0.62, -0.75 }, { 0.62, -0.5 }, { 0.36, -0.36 }, { 0.36, 0 }, { 0, 0 } }, crown, gold, { pans = 8, uni = true }) -- son pied, sur le faîte
	m.lisse:tour({ { 0.62, 0 }, { 0.72, 0.5 }, { 0.5, 0.5 }, { 0.5, 0.1 } }, crown, gold, { pans = 10, uni = true })
	for i = 0, 4 do
		m.lisse:losange(V(0.34, 0.8, 0.34), crown * tourne(0, i * 72, 0) * CF(0, 0.72, -0.58), if i % 2 == 0 then gold else C.rouge, { uni = true })
	end
	for _, s in { -1, 1 } do
		trappe(m, sur(front, s * 5.05, stone + 0.1), 2.3, 2.8, stone + 0.1, 3.9, gold)
		tourelle(m, at * CF(s * w / 2, 0, -d / 2 + 1), 2.5, 15.4, C.bleu, clair(C.pierre, 0.25), if s < 0 then 1 else 0)
		-- Oriflamme sur la face de la tourelle
		local flag = at * CF(s * w / 2, 11.4, -d / 2 + 1 - 2.5 * math.cos(math.pi / 8) - 0.22)
		m.lisse:tube({ flag * V(-0.95, 0.1, -0.1), flag * V(0.95, 0.1, -0.1) }, 0.2, gold, { pans = 5, uni = true })
		m.lisse:contour({ P(-0.78, 0), P(0.78, 0), P(0.78, -4.2), P(0, -3.4), P(-0.78, -4.2) }, 0.1, flag, C.rouge, { uni = true })
		m.lisse:boule(V(0.8, 1.05, 0.2), flag * CF(0, -1.7, -0.06), gold, "boule", { finesse = 0 })
	end
	Batir.fenetre(m, sur(front, -5.05, 8.5), 1.8, 2.2, { cintre = true, cadre = gold })
	pondoirs(m, sur(faces[2], 0.6, 2.9), 5, C.creme, C.bleu)
	-- Fenêtres au milieu des travées, entre les pilastres ; les tourelles prennent la dernière de chaque côté
	for _, x in { 0, 4 } do
		Batir.fenetre(m, sur(faces[2], x, 8.2), 1.7, 1.9, { cintre = true, cadre = gold })
		Batir.fenetre(m, sur(faces[4], -x, 8.2), 1.7, 1.9, { cintre = true, cadre = gold })
		Batir.fenetre(m, sur(faces[4], -x, 4.7), 1.9, 2.4, { cintre = true, fleurs = 3 })
	end
	for k = -2, 2 do
		local x = k * w / 5
		Batir.fenetre(m, sur(faces[3], x, 8.2), 1.7, 1.9, { cintre = true, cadre = gold })
		if k ~= 0 then
			-- L'eau des tuyaux arrive sous la première : pas de fleurs
			Batir.fenetre(m, sur(faces[3], x, 4.7), 1.9, 2.4, { cintre = true, fleurs = if k > -2 then 2 else nil })
		end
	end
	Batir.lierre(m, { { 0.2, 2.9, 1.5 }, { -0.3, 4.2, 1.6 }, { 0.3, 5.5, 1.4 } }, faces[3][1], C.rose)
end

-- Où se pose la baie des rouages : { x, hauteur du milieu, avancée depuis z = 0, taille }
local BAIES = { { 4.9, 5.3, -0.4, 0.6 }, { 6, 5.4, -1.2, 0.6 }, { 5.2, 4.2, -1.7, 0.54 }, { 5.05, 8.8, -1.7, 0.45 } }
-- Emprise des murs : largeur, hauteur, profondeur
local MURS = { V(14.6, 11, 9.6), V(18.4, 13, 11.4), V(19, 15, 12.4), V(19, 16, 12.4) }

-- Où entre l'eau des tuyaux : au pied du mur du fond, côté allée, face vers -Z (voir Irrigation)
function Poulailler.eau(look: number): CFrame
	return CF(MURS[look].X / 2 - 2.4, 0, 4.5 + MURS[look].Z / 2) * CFrame.Angles(0, math.pi, 0)
end

----------------------------------------------------------------------------------------------------
-- L'enclos et ses habitants

local ENCLOS = { x = 10.4, z0 = -11.4, z1 = -1.4 }

-- Sol gratté, mangeoire, abreuvoir et perchoir ; clôture rustique puis peinte
local function enclos(m: any, fine: boolean)
	local X, z0, z1 = ENCLOS.x, ENCLOS.z0, ENCLOS.z1
	local ground = {}
	for i = 0, 15 do
		local angle = i * math.pi / 8
		local reach = 1 + ((i * 7) % 5) * 0.012
		local x, z = math.cos(angle), math.sin(angle)
		local k = 1 / math.max(math.abs(x), math.abs(z)) ^ 0.82
		ground[i + 1] = P(x * k * (X - 0.7) * reach, z * k * ((z1 - z0) / 2 - 0.4) * reach)
	end
	m.lisse:contour(ground, 0.16, CF(0, 0.06, (z0 + z1) / 2) * tourne(90, 0, 0), C.chemin:Lerp(C.paille, 0.35), { uni = true })
	for i = 1, 16 do
		local x, z = ((i * 37) % 19 - 9), z0 + 1 + (i * 23) % 9 * 0.95
		m.lisse:pave(V(0.55 + (i % 3) * 0.2, 0.05, 0.12), CF(x, 0.17, z) * tourne(0, i * 47, 0), if i % 3 == 0 then C.creme else C.paille, { uni = true })
	end
	-- Clôture
	local function pan(from: Vector3, to: Vector3)
		local along = to - from
		local n = math.max(1, math.round(along.Magnitude / 3))
		local face = CFrame.lookAt(from, to) * tourne(0, -90, 0)
		for i = 0, n do
			local foot = CF(from + along * (i / n)) * face.Rotation
			if fine then
				m.lisse:pave(V(0.5, 2.9, 0.5), foot * CF(0, 1.45, 0), C.creme, { arete = 0.07, force = 0.4 })
				m.lisse:pave(V(0.7, 0.2, 0.7), foot * CF(0, 2.95, 0), C.bleu, { uni = true })
				m.lisse:boule(V(0.5, 0.5, 0.5), foot * CF(0, 3.25, 0), C.jaune, "boule", { finesse = 0 })
			else
				m.lisse:tronc(2.7 + (i % 3) * 0.16, 0.5, 0.42, foot * CF(0, 1.35, 0), choix({ C.bois, C.vieuxBois, C.boisClair }, i), 6)
			end
		end
		for _, y in { 0.75, 2.05 } do
			if fine then
				m.lisse:pave(V(along.Magnitude, 0.26, 0.16), CF(from + along / 2) * face.Rotation * CF(0, y, 0.1), C.creme, { uni = true })
			else
				m.lisse:tube({ from + V(0, y + 0.1, 0), from + along * 0.52 + V(0, y - 0.08, 0), to + V(0, y + 0.06, 0) }, 0.28, choix({ C.boisClair, C.bois }, math.floor(y)), { pans = 5, uni = true })
			end
		end
		if fine then
			local count = math.round(along.Magnitude / 0.82)
			for i = 0, count - 1 do
				local foot = CF(from + along * ((i + 0.5) / count)) * face.Rotation
				m.lisse:contour({ P(-0.19, 0.25), P(0.19, 0.25), P(0.19, 2.35), P(0, 2.65), P(-0.19, 2.35) }, 0.12, foot * CF(0, 0, -0.06), if i % 2 == 0 then clair(C.creme, 0.4) else C.creme, { uni = true })
			end
		end
	end
	local a, b, c, e = V(-X, 0, z1), V(-X, 0, z0), V(X, 0, z0), V(X, 0, z1)
	pan(a, b)
	pan(b, c)
	pan(c, e)
	-- Mangeoire pleine de blé
	local trough = CF(5.6, 0, z0 + 2.6) * tourne(0, 12, 0)
	m.lisse:contour({ P(-0.7, 1.1), P(-0.42, 0.35), P(0.42, 0.35), P(0.7, 1.1), P(0.54, 1.1), P(0.34, 0.5), P(-0.34, 0.5), P(-0.54, 1.1) }, 4.2, trough * tourne(0, 90, 0), C.bois, { uni = true })
	m.lisse:pave(V(4, 0.4, 0.9), trough * CF(0, 0.82, 0), BLE, { haut = { 0.95, 0.45 }, uni = true })
	for _, x in { -2.1, 2.1 } do
		m.lisse:pave(V(0.2, 1.4, 1.5), trough * CF(x, 0.7, 0), C.boisSombre, { arete = 0.05, uni = true })
	end
	m.lisse:tube({ trough * V(-2.1, 1.5, 0), trough * V(2.1, 1.5, 0) }, 0.16, C.boisSombre, { pans = 5, uni = true })
	-- Abreuvoir à cloche
	local water = CF(-8.2, 0, z0 + 2.3)
	m.lisse:tour({ { 1.05, 0.1 }, { 1.15, 0.5 }, { 0.98, 0.5 }, { 0.96, 0.34, C.eau }, { 0, 0.34 } }, water, C.rouge, { pans = 10, uni = true })
	m.lisse:tour({ { 0.66, 0.3 }, { 0.66, 1.3 }, { 0.36, 1.8 }, { 0, 1.85 } }, water, clair(C.vitre, 0.2), { pans = 9, uni = true })
	m.lisse:anneau(0.22, 0.1, water * CF(0, 1.95, 0) * COUCHE, C.fer, 6, 3, { uni = true })
	-- Perchoir
	for i = 0, 2 do
		m.lisse:tube({ V(6.4, 0.9 + i * 0.75, -3.6 + i * 0.7), V(9.6, 0.9 + i * 0.75, -3.6 + i * 0.7) }, 0.24, C.boisClair, { pans = 5, uni = true })
	end
	for _, x in { 6.8, 9.2 } do
		m.lisse:tube({ V(x, 0, -4.4), V(x, 2.8, -1.8) }, 0.26, C.bois, { pans = 4, uni = true })
	end
end

-- Broyeur à grain : une meule à bras, puis une machine à trémie et volant
local function meule(m: any)
	m.lisse:tronc(1.5, 2.5, 2.2, CF(0, 0.75, 0), C.tronc, 9)
	m.lisse:cylindre(0.1, 2.1, CF(0, 1.52, 0), C.boisClair, 9, { uni = true })
	m.lisse:tour({ { 1.35, 1.5 }, { 1.35, 2 }, { 0, 2 } }, CFrame.identity, C.pierre, { pans = 12, force = 0.4 })
	m.toit:tour({ { 1.25, 2.06 }, { 1.25, 2.62 }, { 1.05, 2.74 }, { 0.42, 2.74 }, { 0.3, 2.5 }, { 0, 2.5 } }, CFrame.identity, Batir.BLANC, { pans = 12, force = 0.4 })
	m.lisse:tour({ { 0.34, 2.66 }, { 0.7, 3.5 }, { 0.6, 3.5 }, { 0.56, 3.36, BLE }, { 0, 3.5 } }, CFrame.identity, C.boisClair, { pans = 8, uni = true })
	m.lisse:tube({ V(0.95, 2.7, -0.3), V(0.95, 3.7, -0.3) }, 0.22, C.rouge, { pans = 6, uni = true })
	m.lisse:pave(V(0.9, 0.14, 1), CF(0, 1.62, -1.6) * tourne(-14, 0, 0), C.bois, { uni = true })
	m.lisse:tour({ { 0.7, 0 }, { 0.86, 0.9 }, { 0.74, 0.9 }, { 0.7, 0.74, BLE }, { 0, 0.95 } }, CF(0, 0, -2.1), C.boisClair, { pans = 9, uni = true })
	Annexes.sac(m, CF(1.7, 0, 0.9) * tourne(0, 30, 0), V(1.3, 1.6, 1.1), C.paille:Lerp(C.creme, 0.4), C.rouge)
end
local function broyeur(m: any)
	for _, x in { -1.4, 1.4 } do
		for _, z in { -1, 1 } do
			m.lisse:pave(V(0.4, 1.6, 0.4), CF(x, 0.8, z), C.fer, { haut = { 0.8, 0.8 }, uni = true })
		end
	end
	m.lisse:pave(V(3.6, 0.3, 2.8), CF(0, 1.5, 0), C.fer, { arete = 0.08, uni = true })
	m.toit:tour({ { 1.5, 1.6 }, { 1.62, 1.9 }, { 1.62, 3.8 }, { 1.45, 4.1 }, { 0, 4.1 } }, CF(-0.3, 0, 0), Batir.BLANC, { pans = 12, force = 0.5 })
	for _, y in { 2.1, 3.6 } do
		m.lisse:anneau(1.64, 0.18, CF(-0.3, y, 0), C.acier, 12, 4, { uni = true })
	end
	-- Trémie carrée, pleine de blé
	local top = CF(-0.3, 4, 0)
	m.lisse:pave(V(1.4, 1.5, 1.4), top * CF(0, 0.8, 0) * tourne(180, 0, 0), C.jaune, { haut = { 0.72, 0.72 }, uni = true })
	m.lisse:pave(V(2.7, 0.9, 2.7), top * CF(0, 1.5, 0) * tourne(180, 0, 0), C.jaune, { haut = { 0.52, 0.52 }, uni = true })
	m.lisse:pave(V(2.9, 0.3, 2.9), top * CF(0, 2.05, 0), sombre(C.jaune, 0.12), { arete = 0.06, uni = true })
	m.lisse:boule(V(2.4, 1.1, 2.4), top * CF(0, 2.15, 0), BLE, "caillou", { graine = 2, finesse = 0 })
	-- Moteur, courroie et volant
	m.lisse:cylindre(1.5, 1.2, CF(1.5, 2.3, 0.7) * COUCHE, C.rouge, 10, { uni = true })
	for i = 0, 3 do
		m.lisse:cylindre(0.12, 1.34, CF(1.05 + i * 0.3, 2.3, 0.7) * COUCHE, sombre(C.rouge, 0.18), 10, { uni = true })
	end
	m.lisse:anneau(1, 0.26, CF(2.4, 2.6, -0.5) * COUCHE, C.fer, 12, 4, { uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(1.9, 0.16, 0.18), CF(2.4, 2.6, -0.5) * COUCHE * tourne(0, i * 60, 0), C.fer, { uni = true })
	end
	-- Goulotte et sac qui se remplit
	m.lisse:pave(V(0.95, 0.2, 1.6), CF(-0.3, 1.9, -1.9) * tourne(-34, 0, 0), C.acier, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.12, 0.5, 1.6), CF(-0.3 + s * 0.5, 2.05, -1.9) * tourne(-34, 0, 0), C.acier, { uni = true })
	end
	Annexes.sac(m, CF(-0.3, 0, -2.75), V(1.6, 1.5, 1.3), C.paille:Lerp(C.creme, 0.5), nil, BLE)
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

-- Places des poules dans l'enclos : { x, z, tourne }
local PERCHES = { { -3, -8.6, 30 }, { 2.4, -5.2, -50 }, { 5.2, -7.4, 170 }, { -6.6, -7.3, 110 }, { -0.6, -4.2, 200 }, { 8.3, -9.4, 60 }, { -7.6, -4, -20 }, { 1.4, -9.8, -120 }, { 3.4, -8.1, 100 }, { -4.4, -3.4, 80 }, { 8.9, -6.6, -100 }, { -5.2, -9.7, 190 }, { 4.9, -3.4, 20 } }

function Poulailler.build(model: Instance, base: CFrame, ranks: { [string]: number }, look: number)
	eclairer(Bloc.moule(model, "poulailler:" .. look, base, allures[look], { fondre = FONDRE }))
	local walls = MURS[look]
	Bloc.mur(model, walls, base * CF(0, walls.Y / 2, 4.5), Enum.Material.Wood)
	Bloc.moule(model, if look >= 3 then "poulailler:enclosPeint" else "poulailler:enclos", base, function(m)
		enclos(m, look >= 3)
	end, { fondre = TOUT })
	local X, z0, z1 = ENCLOS.x, ENCLOS.z0, ENCLOS.z1
	Bloc.mur(model, V(X * 2 + 0.6, 4, 0.7), base * CF(0, 2, z0), Enum.Material.Wood)
	for _, s in { -1, 1 } do
		Bloc.mur(model, V(0.7, 4, z1 - z0), base * CF(s * X, 2, (z0 + z1) / 2), Enum.Material.Wood)
	end

	local hens = ranks.hens or 0
	for i = 1, math.min(3 + hens, #PERCHES) do
		local spot = PERCHES[i]
		local hen = Animaux.poule(model, base * CF(spot[1], 0.14, spot[2]) * tourne(0, spot[3], 0), i)
		if i == 1 then
			hen:AddTag("Caquet") -- d'où viennent les bruits de poules (voir client/Sons)
		end
	end
	for i = 1, (hens + 1) // 3 do
		Animaux.poussin(model, base * CF(-3.9 + i * 0.9, 0.14, -9.8 + (i % 2) * 0.7) * tourne(0, i * 70, 0))
	end

	-- Broyeur : la meule à bras, puis la machine, chacune grossit à chaque rang et se peint en route
	local grinder = ranks.grinder or 0
	if grinder > 0 then
		local machine = grinder > 5
		local step = (grinder - 1) % 5
		local scale = 1 + step * 0.055
		local at = base * CF(-15.6, 0, -4.6) * tourne(0, -12, 0)
		Bloc.moule(model, if machine then "poulailler:broyeur" else "poulailler:meule", at, if machine then broyeur else meule, {
			fondre = { "bois", "metal", "pierre", "terre" },
			echelle = scale,
			teinte = { toit = if not machine then (if step >= 2 then C.turquoise else clair(C.pierre, 0.1)) elseif step >= 2 then C.jaune else C.turquoise },
		})
		Bloc.mur(model, V(4, 5, 3.6), at * CF(0, 2.5, 0), Enum.Material.Metal)
	end

	Annexes.reserve(model, base * CF(-15.4, 0, 5.2), ranks.input or 0)
	Annexes.sortie(model, base * CF(15.1, 0, 7.4), ranks.output or 0)
	Annexes.presse(model, base * CF(15, 0, -5.4), ranks.compactor or 0)
	local bay = BAIES[look]
	Annexes.rouages(model, base * CF(bay[1], bay[2], bay[3]), ranks.speed or 0, bay[4])
	Annexes.honneur(model, base * CF(-13.2, 0, -11.2) * tourne(0, -14, 0), ranks.worker or 0)
end

return Poulailler
