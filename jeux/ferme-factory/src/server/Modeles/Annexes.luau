-- Annexes : ce que chaque amélioration dresse à côté d'un bâtiment, le même d'un bâtiment à l'autre. Réserve de matières
-- (coffre, trémie, silos), sortie des caisses (palette, appentis, quai), presse à caisses, rouages de la vitesse, tableau
-- des employés. cf : au sol, au milieu, l'avant vers -Z. Chaque objet est une seule pièce.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Annexes = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT
local CHROME = Roues.CHROME

local LAITON = C.jaune:Lerp(C.orange, 0.3)
local TOLE = clair(C.acier, 0.22)
local PLANCHES = { C.boisClair, C.bois, clair(C.bois, 0.08), C.bois:Lerp(C.boisClair, 0.5) }
local GRAIN = C.paille:Lerp(C.jaune, 0.45)
local TOUT = { "bois", "metal", "pierre", "terre" }

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

----------------------------------------------------------------------------------------------------
-- Morceaux partagés, à ajouter dans un moule

-- Caisse à claire-voie, comme celles du jeu. cf : au milieu de sa base
function Annexes.caisse(m: any, cf: CFrame, size: Vector3, wood: Color3, fill: Color3?)
	local x, y, z = size.X, size.Y, size.Z
	m.lisse:pave(V(x - 0.16, y - 0.1, z - 0.16), cf * CF(0, y / 2 - 0.05, 0), sombre(wood, 0.42), { uni = true })
	for f, face in Batir.faces(x, z, cf) do
		local wide = face[2] :: number
		for i = 0, 2 do
			m.lisse:carreau(V(wide - 0.06, y * 0.27, 0.1), (face[1] :: CFrame) * CF(0, y * (0.17 + i * 0.33), 0.03), Batir.nuance(wood, 0.95 + ((i + f) % 3) * 0.05), { arete = 0.03, uni = true })
		end
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			m.lisse:pave(V(0.2, y, 0.2), cf * CF(sx * (x / 2 - 0.04), y / 2, sz * (z / 2 - 0.04)), sombre(wood, 0.18), { uni = true })
		end
	end
	if fill then
		m.lisse:boule(V(x * 0.94, y * 0.7, z * 0.94), cf * CF(0, y * 0.92, 0), fill, "caillou", { graine = 2, finesse = 0 })
	end
end

-- Sac de toile bien rond, noué. cf : au milieu de sa base ; size : largeur, hauteur, profondeur ; tie : couleur du lien
function Annexes.sac(m: any, cf: CFrame, size: Vector3, color: Color3, tie: Color3?, open: Color3?)
	local x, y, z = size.X, size.Y, size.Z
	-- Coupes de bas en haut : { hauteur, largeur, profondeur }
	local cuts = { { 0, 0.8, 0.8 }, { 0.12, 1, 1 }, { 0.55, 0.98, 0.98 }, { 0.82, 0.66, 0.7 } }
	if open then
		cuts[4] = { 0.9, 0.92, 0.92 }
	end
	local sections = {}
	for i, cut in cuts do
		local a, b, e = cut[2] * x / 2, cut[3] * z / 2, 0.3
		local h = cut[1] * y
		sections[i] = { cf * V(-a, h, -b * (1 - e)), cf * V(-a * (1 - e), h, -b), cf * V(a * (1 - e), h, -b), cf * V(a, h, -b * (1 - e)), cf * V(a, h, b * (1 - e)), cf * V(a * (1 - e), h, b), cf * V(-a * (1 - e), h, b), cf * V(-a, h, b * (1 - e)) }
	end
	m.lisse:peau(sections, color, { boucle = true, bouts = true, force = 0.5 })
	if open then
		m.lisse:boule(V(x * 0.84, y * 0.34, z * 0.84), cf * CF(0, y * 0.9, 0), open, "caillou", { graine = 1, finesse = 0 })
		m.lisse:anneau(math.min(x, z) * 0.45, 0.16, cf * CF(0, y * 0.88, 0), sombre(color, 0.1), 8, 4, { uni = true })
	else
		m.lisse:tour({ { x * 0.2, y * 0.8 }, { x * 0.13, y * 0.9 }, { x * 0.24, y * 1.06 }, { 0, y * 1.02 } }, cf, clair(color, 0.1), { pans = 6, uni = true })
		m.lisse:anneau(x * 0.14, 0.13, cf * CF(0, y * 0.9, 0), tie or C.rouge, 6, 4, { uni = true })
	end
end

-- Pan de clôture d'un enclos, du premier point au second : en rondins, ou peinte (fine), ses piquets coiffés de couleur trim
function Annexes.cloture(m: any, from: Vector3, to: Vector3, fine: boolean, trim: Color3)
	local along = to - from
	local n = math.max(1, math.round(along.Magnitude / 3))
	local face = CFrame.lookAt(from, to) * tourne(0, -90, 0)
	for i = 0, n do
		local foot = CF(from + along * (i / n)) * face.Rotation
		if fine then
			m.lisse:pave(V(0.5, 2.9, 0.5), foot * CF(0, 1.45, 0), C.creme, { arete = 0.07, force = 0.4 })
			m.lisse:pave(V(0.7, 0.2, 0.7), foot * CF(0, 2.95, 0), trim, { uni = true })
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

-- Échelle droite entre deux points, large de wide ; side : vers où regardent les barreaux
function Annexes.echelle(couche: any, from: Vector3, to: Vector3, wide: number, side: Vector3, color: Color3, thick: number?)
	local along = to - from
	local across = along.Unit:Cross(side).Unit
	local t = thick or 0.2
	for _, s in { -1, 1 } do
		couche:tube({ from + across * s * wide / 2, to + across * s * wide / 2 }, t, color, { pans = 4, uni = true })
	end
	local n = math.max(2, math.floor(along.Magnitude / 0.95))
	for i = 1, n do
		local at = from + along * ((i - 0.4) / n)
		couche:tube({ at - across * wide / 2, at + across * wide / 2 }, t * 0.85, clair(color, 0.08), { pans = 4, uni = true, ouvert = true })
	end
end

-- Échelle d'acier à crinoline : ses arceaux protègent celui qui grimpe
function Annexes.crinoline(couche: any, from: Vector3, height: number, side: Vector3, color: Color3)
	local to = from + V(0, height, 0)
	Annexes.echelle(couche, from, to, 1.1, side, color, 0.15)
	local across = V(0, 1, 0):Cross(side).Unit
	local hoops = math.max(2, math.floor((height - 2.4) / 1.7))
	local spans: { { Vector3 } } = {}
	for i = 0, hoops do
		local y = 2.4 + i * (height - 2.4) / hoops
		local arc = {}
		for k = 0, 4 do
			local angle = math.rad(k * 45)
			arc[k + 1] = from + V(0, y, 0) + across * math.cos(angle) * 0.68 + side * math.sin(angle) * 1.15
		end
		couche:tube(arc, 0.12, color, { pans = 4, uni = true, ouvert = true })
		spans[i + 1] = arc
	end
	for k = 2, 4 do
		couche:tube({ spans[1][k], spans[#spans][k] }, 0.1, color, { pans = 3, uni = true, ouvert = true })
	end
end

-- Volant de vanne ou de presse. cf : son axe vers +Y
function Annexes.volant(couche: any, cf: CFrame, radius: number, color: Color3)
	couche:anneau(radius, radius * 0.26, cf, color, 10, 4, { uni = true })
	for i = 0, 1 do
		couche:pave(V(radius * 2, radius * 0.16, radius * 0.2), cf * tourne(0, i * 90 + 20, 0), color, { uni = true })
	end
	couche:cylindre(radius * 0.5, radius * 0.5, cf, C.fer, 6, { uni = true })
end

-- Coq découpé dans la tôle, sur sa rose des vents. cf : au pied du mât, le coq regarde vers +X
function Annexes.girouette(m: any, cf: CFrame, scale: number)
	m.lisse:cylindre(2.2 * scale, 0.16 * scale, cf * CF(0, 1.1 * scale, 0), C.fer, 5, { uni = true })
	for i, letter in { 0, 90 } do
		m.lisse:pave(V(2.1, 0.12, 0.12) * scale, cf * CF(0, (1.05 + i * 0.1) * scale, 0) * tourne(0, letter, 0), C.fer, { uni = true })
	end
	m.lisse:boule(V(0.42, 0.42, 0.42) * scale, cf * CF(0, 0.7 * scale, 0), C.jaune, "boule", { finesse = 0 })
	local at = cf * CF(-0.05 * scale, 2.4 * scale, 0) * tourne(0, 18, 0)
	local shape = { P(-1, 0.9), P(-0.75, 0.35), P(-0.45, 0.12), P(-0.2, -0.25), P(0.25, -0.3), P(0.6, 0.1), P(0.62, 0.55), P(0.95, 0.75), P(0.65, 0.95), P(0.45, 1.1), P(0.2, 0.7), P(-0.1, 0.45), P(-0.4, 0.7), P(-0.55, 1.1), P(-0.8, 1.25) }
	for i, point in shape do
		shape[i] = point * scale * 1.15
	end
	m.lisse:contour(shape, 0.16 * scale, at, C.jaune, { uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(0.18, 0.3, 0.18) * scale, at * CF((0.72 - i * 0.2) * scale, (1.2 + (i % 2) * 0.12) * scale, 0), C.rouge, { uni = true })
	end
end

-- Lanterneau : la petite tour d'aération à claire-voie sur le faîte, et son coq. cf : sur le faîte
function Annexes.lanterneau(m: any, cf: CFrame, size: number, wall: Color3, roof: Color3, coq: number)
	m.bois:pave(V(size, size * 0.8, size), cf * CF(0, size * 0.1, 0), wall, { force = 0.3 })
	for _, face in Batir.faces(size, size, cf * CF(0, size * 0.5, 0)) do
		m.lisse:pave(V(size * 0.8, size * 0.62, 0.06), (face[1] :: CFrame) * CF(0, size * 0.34, 0.12), sombre(wall, 0.62), { uni = true })
		for i = 0, 2 do
			m.bois:pave(V(size * 0.8, 0.12, 0.34), (face[1] :: CFrame) * CF(0, size * (0.14 + i * 0.2), 0.1) * tourne(-32, 0, 0), clair(wall, 0.12), { uni = true })
		end
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			m.bois:pave(V(0.32, size * 0.76, 0.32), cf * CF(x * (size / 2 - 0.1), size * 0.84, z * (size / 2 - 0.1)), C.creme, { uni = true })
		end
	end
	m.bois:pave(V(size + 0.8, 0.14, size + 0.8), cf * CF(0, size * 1.22, 0), C.creme, { uni = true })
	Batir.croupe(m, size + 1.1, size + 1.1, size * 0.72, 0.1, cf * CF(0, size * 1.2, 0), roof, { rangs = 2, large = 0.9 })
	if coq > 0 then
		Annexes.girouette(m, cf * CF(0, size * 1.86, 0), coq)
	end
end

----------------------------------------------------------------------------------------------------
-- La réserve de matières

local objets: { [string]: (any) -> () } = {}

-- Coffre à grain, couvercle relevé sur le tas
function objets.coffre(m)
	for _, x in { -1.8, 1.8 } do
		m.lisse:pave(V(0.5, 0.4, 2.9), CF(x, 0.2, 0), C.boisSombre, { arete = 0.08, uni = true })
	end
	local base = CF(0, 0.36, 0)
	m.lisse:pave(V(4.1, 2.1, 2.6), base * CF(0, 1.05, 0), sombre(C.bois, 0.3), { uni = true })
	for _, face in Batir.faces(4.3, 2.8, base) do
		Batir.bardage(m.lisse, (face[2] :: number) - 0.3, 2.3, face[1], C.boisClair, { large = 0.78, graine = 2 })
	end
	for _, x in { -2.1, 2.1 } do
		for _, z in { -1.35, 1.35 } do
			m.lisse:pave(V(0.42, 2.6, 0.42), base * CF(x, 1.3, z), C.boisSombre, { axe = 2, arete = 0.08, force = 0.4 })
		end
	end
	for _, y in { 0.5, 1.85 } do
		m.lisse:pave(V(4.5, 0.16, 0.12), base * CF(0, y, -1.56), C.fer, { uni = true })
	end
	-- Le grain et sa pelle
	m.lisse:boule(V(4, 1.3, 2.4), base * CF(0, 2.35, 0), GRAIN, "caillou", { graine = 3, finesse = 1 })
	m.lisse:tour({ { 0.5, 0 }, { 0.5, 0.9 } }, base * CF(0.9, 2.86, -0.2) * tourne(64, 30, 0), TOLE, { pans = 8, de = 0, a = 200, tranches = false, uni = true })
	m.lisse:tube({ base * V(0.7, 3, 0.1), base * V(0.2, 3.5, 0.8) }, 0.2, C.bois, { pans = 5, uni = true })
	-- Couvercle relevé, en planches, retenu par deux chaînes
	local lid = base * CF(0, 2.6, 1.42) * tourne(-22, 0, 0)
	for i = 0, 3 do
		m.lisse:pave(V(4.6, 0.68, 0.2), lid * CF(0, 0.4 + i * 0.72, 0), choix(PLANCHES, i), { arete = 0.05, uni = true })
	end
	for _, x in { -1.6, 1.6 } do
		m.lisse:pave(V(0.3, 2.8, 0.14), lid * CF(x, 1.46, -0.16), C.fer, { uni = true })
		m.lisse:tube({ lid * V(x * 1.3, 2.4, -0.1), base * V(x * 1.3, 2.5, -0.9) }, 0.09, C.fer, { pans = 3, uni = true, ouvert = true })
	end
	Annexes.sac(m, CF(-2.95, 0, -0.5) * tourne(0, 20, 0), V(1.3, 1.7, 1.1), C.paille:Lerp(C.creme, 0.5), nil, GRAIN)
end

-- Trémie de bois à quatre pieds, son petit toit et sa goulotte
function objets.tremie(m)
	local wood, dark = C.boisClair, C.boisSombre
	for _, x in { -1.9, 1.9 } do
		for _, z in { -1.9, 1.9 } do
			m.lisse:pave(V(0.95, 0.5, 0.95), CF(x, 0.25, z), C.pierre, { arete = 0.12 })
			m.lisse:pave(V(0.5, 10, 0.5), CF(x, 5.2, z), dark, { axe = 2, arete = 0.09, force = 0.5 })
		end
	end
	for turn = 0, 3 do
		local side = tourne(0, turn * 90, 0)
		m.lisse:tube({ side * V(-1.9, 0.8, -1.9), side * V(1.9, 4, -1.9) }, 0.3, C.bois, { pans = 4, uni = true, ouvert = true })
		m.lisse:tube({ side * V(1.9, 0.8, -1.95), side * V(-1.9, 4, -1.95) }, 0.3, C.bois, { pans = 4, uni = true, ouvert = true })
		m.lisse:pave(V(3.9, 0.42, 0.36), side * CF(0, 7.9, -1.95), dark, { axe = 1, arete = 0.07, uni = true })
		-- Pan de la trémie, en trois planches qui se rétrécissent
		for i = 0, 3 do
			local y0, y1 = 4.1 + i * 0.95, 4.1 + (i + 1) * 0.95
			local function half(y: number): number
				return 0.55 + (y - 4.1) / 3.8 * 1.45
			end
			local tint = choix({ wood, sombre(wood, 0.07), clair(wood, 0.06), sombre(wood, 0.12) }, i + turn)
			local a, b = half(y0), half(y1 - 0.04)
			m.lisse:face({ side * V(-a, y0, -a), side * V(a, y0, -a), side * V(b, y1 - 0.04, -b), side * V(-b, y1 - 0.04, -b) }, side:VectorToWorldSpace(V(0, -0.4, -1)), tint)
			m.lisse:face({ side * V(-a, y0, -a + 0.1), side * V(a, y0, -a + 0.1), side * V(b, y1, -b + 0.1), side * V(-b, y1, -b + 0.1) }, side:VectorToWorldSpace(V(0, 0.4, 1)), sombre(wood, 0.3))
			m.lisse:tube({ side * V(-a, y0, -a), side * V(-b, y1, -b) }, 0.26, dark, { pans = 4, uni = true, ouvert = true })
		end
	end
	m.lisse:boule(V(3.4, 1.4, 3.4), CF(0, 7.9, 0), GRAIN, "caillou", { graine = 4, finesse = 1 })
	Batir.toit(m, 5.4, { { 0, 1.7 }, { 2.9, 0 } }, CF(0, 9.9, 0), C.rouge, { rives = C.creme, rive = 0.4, couche = m.lisse, large = 1.1, rangs = 3 })
	for _, x in { -1.9, 1.9 } do
		m.lisse:contour({ P(-2, 0), P(2, 0), P(0, 1.3) }, 0.2, CF(x, 10.1, 0) * tourne(0, 90, 0), wood, { uni = true })
	end
	-- Trappe à glissière et goulotte
	m.lisse:pave(V(1.2, 0.5, 1.2), CF(0, 4, 0), C.fer, { arete = 0.08, uni = true })
	m.lisse:pave(V(1.7, 0.14, 0.7), CF(0.5, 3.86, 0), LAITON, { uni = true })
	m.lisse:tour({ { 0.42, 0 }, { 0.52, 1.5 } }, CF(0, 2.5, -0.35) * tourne(-14, 0, 0), TOLE, { pans = 7, uni = true, ouvert = true })
	-- Le seau plein, dessous
	m.lisse:tour({ { 0.62, 0 }, { 0.82, 1.2, C.fer }, { 0.84, 1.3 }, { 0.7, 1.24, GRAIN }, { 0, 1.5 } }, CF(0, 0, -0.55), C.bois, { pans = 9, force = 0.5 })
	Annexes.echelle(m.lisse, V(2.5, 0, 0.3), V(2.15, 8.6, 0.3), 1.1, V(1, 0, 0), C.bois)
end

-- Silo de tôle ondulée, son échelle à crinoline et sa vis à grain
function objets.silo(m)
	local r = 2.7
	m.lisse:tour({ { r + 0.7, 0 }, { r + 0.6, 0.5 }, { 0, 0.5 } }, CFrame.identity, C.pierre, { pans = 14 })
	local rings = 9
	local profil = {}
	for i = 0, rings - 1 do
		local y = 0.5 + i * 1.1
		table.insert(profil, { r, y, if i == rings - 2 then C.jaune else TOLE })
		table.insert(profil, { r + 0.13, y + 0.45, if i == rings - 2 then C.jaune else clair(TOLE, 0.08) })
		table.insert(profil, { r, y + 1, sombre(TOLE, 0.14) })
	end
	table.insert(profil, { r, 0.5 + rings * 1.1 })
	m.lisse:tour(profil, CFrame.identity, TOLE, { pans = 14, ouvert = true, force = 0.35 })
	-- Montants boulonnés
	for i = 0, 6 do
		local side = tourne(0, i * 360 / 7 + 26, 0)
		m.lisse:pave(V(0.26, rings * 1.1, 0.16), side * CF(0, 0.5 + rings * 0.55, -r - 0.05), sombre(TOLE, 0.1), { uni = true })
	end
	local top = 0.5 + rings * 1.1
	m.lisse:tour({ { r + 0.35, top - 0.05, C.rougeSombre }, { r + 0.35, top + 0.12 }, { r * 0.62, top + 1.05, clair(C.rouge, 0.08) }, { r * 0.6, top + 1.12 }, { 0.66, top + 2, C.rougeSombre }, { 0.62, top + 2.1 } }, CFrame.identity, C.rouge, { pans = 14, uni = true, ouvert = true })
	m.lisse:tour({ { r + 0.35, 0 }, { 0, 0.02 } }, CF(0, top - 0.07, 0) * tourne(180, 0, 0), sombre(C.rouge, 0.4), { pans = 14, uni = true, ouvert = true })
	m.lisse:tour({ { 0.62, top + 1.9 }, { 0.62, top + 2.5 }, { 0.86, top + 2.55 }, { 0.5, top + 2.95 }, { 0, top + 3 } }, CFrame.identity, C.creme, { pans = 8, uni = true })
	-- Porte de visite ronde, à volant
	m.lisse:tour({ { 1, 0 }, { 1, 0.24 }, { 0.8, 0.3 }, { 0, 0.3 } }, CF(0, 2.6, -r - 0.02) * DEVANT, C.fer, { pans = 12, uni = true })
	Annexes.volant(m.lisse, CF(0, 2.6, -r - 0.46) * DEVANT, 0.5, C.rouge)
	-- Hublot de niveau : on voit le grain
	for i = 0, 2 do
		m.lisse:pave(V(0.72, 1.24, 0.1), CF(0, 5 + i * 1.5, -r - 0.1), C.creme, { arete = 0.04, uni = true })
		m.lisse:pave(V(0.5, 1.02, 0.06), CF(0, 5 + i * 1.5, -r - 0.16), if i < 2 then GRAIN else C.vitre, { uni = true })
	end
	Annexes.crinoline(m.lisse, V(r + 0.42, 0.4, 0.4), top + 0.4, V(1, 0, 0), C.fer)
	-- Vis à grain, du pied vers le haut, son moteur au bout
	m.lisse:tube({ V(-1.4, 0.9, -r - 0.9), V(-r - 1.4, top + 1.4, -0.6), V(-0.6, top + 2, 0) }, 0.62, C.orange, { rayon = 1, segments = 3, pans = 7, uni = true })
	m.lisse:pave(V(1.5, 1, 1.1), CF(-1.3, 0.8, -r - 1.1), C.boisClair, { arete = 0.08, haut = { 1.35, 1.35 } })
	m.lisse:pave(V(0.9, 0.7, 0.7), CF(-r - 1.5, top + 1.9, -0.6), C.turquoise, { arete = 0.1, uni = true })
end

----------------------------------------------------------------------------------------------------
-- La sortie des caisses

-- Palette de caisses prêtes à partir
function objets.palette(m)
	for _, z in { -1.7, 0, 1.7 } do
		m.lisse:pave(V(5.2, 0.34, 0.5), CF(0, 0.17, z), C.boisSombre, { uni = true })
	end
	for i = 0, 5 do
		m.lisse:pave(V(0.8, 0.16, 4.1), CF(-2.2 + i * 0.88, 0.42, 0), choix(PLANCHES, i), { arete = 0.04, uni = true })
	end
	for i, spot in { { -1.3, 0.5, -0.95, 0 }, { 1.2, 0.5, -0.9, 4 }, { -1.25, 0.5, 1, -3 }, { 1.25, 0.5, 1, 2 }, { -0.1, 2.05, 0.1, 12 } } do
		Annexes.caisse(m, CF(spot[1], spot[2], spot[3]) * tourne(0, spot[4], 0), V(2.2, 1.5, 1.7), choix({ C.boisClair, C.bois }, i), if i == 5 then nil else choix({ GRAIN, C.creme }, i))
	end
	-- Sangle
	for _, x in { -1.3, 1.25 } do
		m.lisse:tube({ V(x, 0.5, -1.92), V(x, 2.16, -1.86), V(x, 2.16, 1.96), V(x, 0.5, 1.98) }, 0.14, C.rouge, { pans = 4, uni = true, ouvert = true })
	end
end

-- Appentis : deux rayons de caisses à l'abri, un diable à côté
function objets.appentis(m)
	for _, x in { -3.2, 3.2 } do
		for i, z in { -1.7, 1.7 } do
			m.lisse:pave(V(0.95, 0.5, 0.95), CF(x, 0.25, z), C.pierre, { arete = 0.12 })
			m.lisse:pave(V(0.5, if i == 1 then 6.2 else 7.6, 0.5), CF(x, if i == 1 then 3.1 else 3.8, z), C.boisSombre, { axe = 2, arete = 0.08, force = 0.5 })
		end
		m.lisse:tube({ V(x, 0.8, 1.7), V(x, 5.6, -1.6) }, 0.28, C.bois, { pans = 4, uni = true, ouvert = true })
	end
	for level = 0, 1 do
		local y = 1 + level * 2.6
		for i = 0, 2 do
			m.lisse:pave(V(6.8, 0.2, 1.1), CF(0, y, -1.2 + i * 1.2), choix(PLANCHES, i + level), { arete = 0.04, uni = true })
		end
		for i = -1, 1 do
			Annexes.caisse(m, CF(i * 2.1, y + 0.1, -0.2 + (i % 2) * 0.24) * tourne(0, (i * 7 + level * 5) % 9 - 4, 0), V(1.85, 1.35, 1.7), choix({ C.boisClair, C.bois }, i + level + 1), choix({ GRAIN, C.creme, C.orange }, i + level * 2 + 1))
		end
	end
	-- Toit d'un seul pan, en tuiles
	local slope = math.atan2(1.4, 3.4)
	Batir.pan(m.lisse, CF(0, 7.05, 0) * CFrame.Angles(-slope, 0, 0), 5.4, 4, C.rouge, { rangs = 4, large = 1.2 })
	for _, x in { -3.9, 3.9 } do
		m.lisse:pave(V(0.26, 0.5, 5.5), CF(x, 7.08, 0) * CFrame.Angles(-slope, 0, 0), C.creme, { uni = true })
	end
	m.lisse:pave(V(6.9, 0.36, 0.36), CF(0, 6.05, -1.72), C.boisSombre, { axe = 1, arete = 0.07, uni = true })
	-- Diable appuyé contre un poteau
	local truck = CF(4.3, 0.5, -1.2) * tourne(0, -70, 0) * tourne(-14, 0, 0)
	for _, s in { -1, 1 } do
		m.lisse:tube({ truck * V(s * 0.55, 0, 0), truck * V(s * 0.55, 3.8, 0), truck * V(s * 0.55, 4.3, 0.5) }, 0.16, C.rouge, { pans = 5, uni = true })
		m.lisse:cylindre(0.3, 0.9, truck * CF(s * 0.75, 0, 0.3) * COUCHE, C.encre, 9, { uni = true })
		m.lisse:cylindre(0.34, 0.34, truck * CF(s * 0.75, 0, 0.3) * COUCHE, C.jaune, 6, { uni = true })
	end
	for i = 0, 3 do
		m.lisse:pave(V(1.1, 0.12, 0.1), truck * CF(0, 0.6 + i * 0.95, 0), C.rouge, { uni = true })
	end
	m.lisse:pave(V(1.3, 0.1, 0.9), truck * CF(0, -0.2, -0.45), C.acier, { uni = true })
end

-- Tas de bûches entre deux piquets. cf : au sol, au milieu, contre le mur
function Annexes.bucher(couche: any, cf: CFrame, cols: number, rows: number)
	for r = 0, rows - 1 do
		for c = 0, cols - 1 - r % 2 do
			local at = cf * CF(-cols * 0.31 + 0.31 + c * 0.62 + (r % 2) * 0.31, 0.32 + r * 0.54, -0.6) * DEVANT
			couche:tour({ { 0.3, -0.55, C.tronc }, { 0.3, 0.55, clair(C.boisClair, 0.15) }, { 0, 0.56 } }, at * tourne(0, (r * 3 + c) * 40, 0), C.tronc, { pans = 6, uni = true })
		end
	end
	for _, s in { -1, 1 } do
		couche:pave(V(0.2, rows * 0.54 + 0.5, 0.2), cf * CF(s * (cols * 0.31 + 0.12), (rows * 0.54 + 0.5) / 2, -0.6), C.boisSombre, { uni = true })
	end
end

-- Le dos d'un abri, qu'on voit en venant du fond de la ferme : planches et lisses, un rosier en bac sur son treillage et des
-- outils pendus. cf : au pied du mur, face vers -Z ; side : côté du rosier (1 ou -1) ; petals : couleur de ses fleurs
function Annexes.dos(m: any, cf: CFrame, width: number, height: number, color: Color3, side: number, petals: Color3)
	Batir.planches(m.lisse, width, height, cf, color, { large = 1.1 })
	for _, y in { 0.2, height * 0.5, height - 0.2 } do
		m.lisse:pave(V(width, 0.4, 0.24), cf * CF(0, y, -0.1), C.boisSombre, { axe = 1, arete = 0.06, uni = true })
	end
	m.lisse:pave(V(0.4, height - 0.7, 0.2), cf * CF(0, height / 2, -0.08), C.boisSombre, { axe = 2, arete = 0.06, uni = true })
	-- Treillage de lattes et rosier
	local at = cf * CF(side * width / 4, 0, 0)
	local half, tall = width * 0.19, height - 1.1
	for i = 0, 3 do
		m.lisse:pave(V(0.13, tall, 0.08), at * CF((i / 1.5 - 1) * half, 0.45 + tall / 2, -0.27), C.boisClair, { uni = true })
	end
	for i = 0, 4 do
		m.lisse:pave(V(half * 2 + 0.3, 0.13, 0.08), at * CF(0, 0.8 + i * (tall - 0.7) / 4, -0.33), C.boisClair, { uni = true })
	end
	local spots = {}
	for i, spot in { { -0.1, 0.24, 1.5 }, { 0.55, 0.38, 1.3 }, { -0.5, 0.46, 1.4 }, { 0.2, 0.6, 1.4 }, { -0.45, 0.76, 1.2 }, { 0.6, 0.84, 1.1 } } do
		spots[i] = { spot[1] * half, 0.4 + spot[2] * tall, spot[3] }
	end
	Batir.lierre(m, spots, at * CF(0, 0, -0.15), petals, true)
	m.lisse:pave(V(half * 2 + 0.4, 0.7, 0.5), at * CF(0, 0.35, -0.42), C.bois, { arete = 0.07, uni = true })
	m.lisse:pave(V(half * 2 + 0.14, 0.1, 0.3), at * CF(0, 0.7, -0.42), C.terre, { uni = true })
	-- Tringle à crochets : pelle, fourche et corde enroulée
	local rail = cf * CF(-side * width / 4, height - 0.95, -0.2)
	m.lisse:pave(V(width * 0.4, 0.24, 0.16), rail, C.boisClair, { axe = 1, arete = 0.05, uni = true })
	local gap = width * 0.14
	for i = -1, 1 do
		m.lisse:tube({ rail * V(i * gap, 0, -0.05), rail * V(i * gap, -0.06, -0.3), rail * V(i * gap, 0.1, -0.34) }, 0.09, C.fer, { pans = 4, uni = true })
	end
	local long = math.min(3.4, height - 2.6)
	for i = 0, 1 do
		local tool = rail * CF((i - 1) * gap, 0, -0.26) * tourne(0, 0, 2 - i * 4)
		m.lisse:tube({ tool * V(0, 0.35, 0), tool * V(0, -long + 1, 0) }, 0.15, choix({ C.boisClair, C.bois }, i), { pans = 5, uni = true })
		m.lisse:pave(V(0.55, 0.14, 0.14), tool * CF(0, 0.38, 0), C.boisSombre, { arete = 0.04, uni = true })
		if i == 0 then
			m.lisse:contour({ P(-0.36, 0), P(0.36, 0), P(0.36, -0.7), P(0, -1.1), P(-0.36, -0.7) }, 0.08, tool * CF(0, -long + 1.05, 0.02), C.acier, { arete = 0.02, uni = true })
		else
			m.lisse:pave(V(0.7, 0.12, 0.1), tool * CF(0, -long + 0.95, 0), C.fer, { uni = true })
			for k = -1, 1 do
				m.lisse:tube({ tool * V(k * 0.3, -long + 0.95, 0), tool * V(k * 0.3, -long - 0.05, -0.04) }, 0.09, C.fer, { pans = 4, uni = true })
			end
		end
	end
	for i = 0, 1 do
		m.lisse:anneau(0.4 - i * 0.05, 0.13, rail * CF(gap, -0.45 - i * 0.06, -0.2 - i * 0.12) * DEVANT, choix({ C.paille, clair(C.paille, 0.15) }, i), 10, 4, { uni = true })
	end
end

-- Quai de chargement : une estrade, son toit, une potence et sa charge
function objets.quai(m)
	local W, D, DECK = 9, 6.4, 1.5
	Batir.soubassement(m, W, D, DECK - 0.2, CFrame.identity, { saillie = 0, pas = 1.8 })
	for i = 0, 7 do
		m.lisse:pave(V(W / 8 - 0.04, 0.24, D + 0.3), CF(-W / 2 + (i + 0.5) * W / 8, DECK - 0.08, 0), choix(PLANCHES, i), { arete = 0.05, uni = true })
	end
	-- Butoirs rayés
	for i = 0, 5 do
		m.lisse:pave(V(W / 6, 0.5, 0.24), CF(-W / 2 + (i + 0.5) * W / 6, DECK - 0.5, -D / 2 - 0.2), if i % 2 == 0 then C.jaune else C.encre, { uni = true })
	end
	-- Marches
	for i = 0, 2 do
		m.lisse:pave(V(1.3 - i * 0.42, 0.5, 2), CF(-W / 2 - 0.2 - (1.3 - i * 0.42) / 2, 0.25 + i * 0.5, 1.6), choix({ C.pierre, clair(C.pierre, 0.12) }, i), { arete = 0.08 })
	end
	for _, x in { -W / 2 + 0.5, W / 2 - 0.5 } do
		for i, z in { -D / 2 + 0.6, D / 2 - 0.5 } do
			local tall = if i == 1 then 6.4 else 7.6
			m.lisse:pave(V(0.55, tall, 0.55), CF(x, DECK + tall / 2, z), C.boisSombre, { axe = 2, arete = 0.09, uni = true })
		end
	end
	-- Mur du fond et ses rayons pleins
	Batir.planches(m.lisse, W - 0.8, 6, CF(0, DECK, D / 2 - 0.6), C.creme, { large = 1.15, fond = true })
	Annexes.dos(m, CF(0, DECK + 0.05, D / 2 - 0.3) * tourne(0, 180, 0), W - 1.6, 5.95, C.creme, 1, C.rose)
	for level = 0, 1 do
		m.lisse:pave(V(W - 1.4, 0.2, 1.8), CF(0, DECK + 2.1 * level + 0.24, D / 2 - 1.7), C.bois, { arete = 0.05, uni = true })
		for i = 0, 2 do
			Annexes.caisse(m, CF(-2.5 + i * 2.5, DECK + 2.1 * level + 0.34, D / 2 - 1.7) * tourne(0, (i * 7 + level * 4) % 7 - 3, 0), V(2, 1.4, 1.6), choix({ C.boisClair, C.bois, C.boisClair }, i + level), choix({ GRAIN, C.creme, C.orange }, i + level))
		end
	end
	local slope = math.atan2(1.2, D - 1)
	Batir.pan(m.lisse, CF(0, DECK + 7, -0.4) * CFrame.Angles(-slope, 0, 0), D + 2, W / 2 + 0.6, C.bleu, { rangs = 5, large = 1.3 })
	for _, x in { -W / 2 - 0.5, W / 2 + 0.5 } do
		m.lisse:pave(V(0.28, 0.56, D + 2.1), CF(x, DECK + 7.02, -0.4) * CFrame.Angles(-slope, 0, 0), C.creme, { uni = true })
	end
	m.lisse:pave(V(W, 0.42, 0.42), CF(0, DECK + 6.2, -D / 2 + 0.6), C.boisSombre, { axe = 1, arete = 0.07, uni = true })
	-- Potence pivotante, palan et filet de caisses
	local foot = V(W / 2 - 0.6, 0, -D / 2 - 1)
	m.lisse:tour({ { 0.7, 0 }, { 0.7, 0.4 }, { 0.32, 0.5 }, { 0.28, 9.6 } }, CF(foot), C.jaune, { pans = 8, uni = true })
	m.lisse:tube({ foot + V(0, 9.2, 0), foot + V(-0.4, 9.4, -4.4) }, 0.42, C.jaune, { pans = 4, uni = true })
	m.lisse:tube({ foot + V(0, 6.6, 0), foot + V(-0.24, 9.2, -2.6) }, 0.26, C.orange, { pans = 4, uni = true })
	local hook = foot + V(-0.36, 9.2, -4)
	m.lisse:cylindre(0.4, 0.9, CF(hook) * COUCHE, C.fer, 9, { uni = true })
	m.lisse:tube({ hook, hook - V(0, 3.4, 0) }, 0.1, C.fer, { pans = 3, uni = true, ouvert = true })
	local load = CF(hook - V(0, 6.1, 0)) * tourne(0, 24, 0)
	Annexes.caisse(m, load, V(2.1, 1.5, 1.8), C.boisClair, GRAIN)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			m.lisse:tube({ load * V(sx * 1, 1.4, sz * 0.86), hook - V(0, 3.4, 0) }, 0.09, C.boisClair, { pans = 3, uni = true, ouvert = true })
		end
	end
	Batir.lanterne(m, CF(-W / 2 + 0.5, DECK + 4.6, -D / 2 + 0.3), 1.1)
end

----------------------------------------------------------------------------------------------------
-- La presse à caisses

-- Presse à vis, tout en bois
function objets.presse1(m)
	m.lisse:pave(V(4.4, 0.7, 3.2), CF(0, 0.35, 0), C.boisSombre, { arete = 0.14 })
	for _, x in { -1.7, 1.7 } do
		m.lisse:pave(V(0.7, 5.8, 0.8), CF(x, 3.4, 0), C.bois, { axe = 2, arete = 0.12, force = 0.5 })
		m.lisse:tube({ V(x, 1, -0.35), V(x, 2.6, -1.3), V(x, 0.7, -1.3) }, 0.3, C.boisSombre, { pans = 4, uni = true })
	end
	m.lisse:pave(V(4.8, 0.95, 1.1), CF(0, 6.1, 0), C.boisClair, { axe = 1, arete = 0.16, uni = true, bout = sombre(C.boisClair, 0.1) })
	for _, x in { -1.7, 1.7 } do
		m.lisse:pave(V(0.85, 1.1, 1.24), CF(x, 6.1, 0), C.fer, { arete = 0.05, uni = true })
	end
	-- La vis et sa barre
	local screw = {}
	for i = 0, 9 do
		table.insert(screw, { 0.36, 3.6 + i * 0.4 })
		table.insert(screw, { 0.5, 3.8 + i * 0.4 })
	end
	table.insert(screw, { 0.4, 7.8 })
	m.lisse:tour(screw, CFrame.identity, clair(C.boisClair, 0.12), { pans = 8, uni = true })
	m.lisse:tube({ V(-2.1, 7.5, 0.5), V(2.1, 7.5, -0.5) }, 0.3, C.bois, { pans = 5, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:boule(V(0.62, 0.62, 0.62), CF(s * 2.1, 7.5, -s * 0.5), C.rouge, "boule", { finesse = 0 })
	end
	m.lisse:pave(V(2.7, 0.5, 2.3), CF(0, 3.5, 0), C.bois, { arete = 0.1, uni = true })
	Annexes.caisse(m, CF(0, 0.7, 0), V(2.5, 1.9, 2.1), C.boisClair, GRAIN)
end

-- Presse mécanique à volant d'inertie
function objets.presse2(m)
	local body = C.turquoise
	m.lisse:pave(V(4.8, 0.5, 3.8), CF(0, 0.25, 0), C.pierre, { arete = 0.12 })
	-- Bâti en col de cygne
	for _, x in { -1.05, 1.05 } do
		m.lisse:contour({ P(-1.7, 0), P(1.7, 0), P(1.7, 7), P(1.1, 7.6), P(-1.2, 7.4), P(-1.8, 6.6), P(-1.8, 5), P(0.6, 4.6), P(0.6, 1.5), P(-1.7, 1.2) }, 0.7, CF(x, 0.5, 0) * tourne(0, -90, 0), body, { arete = 0.1, force = 0.45 })
	end
	m.lisse:pave(V(1.5, 6, 1.2), CF(0, 3.9, 1.1), sombre(body, 0.12), { uni = true })
	m.lisse:pave(V(1.5, 2, 2.6), CF(0, 6.7, -0.2), sombre(body, 0.06), { uni = true })
	-- Coulisseau et plateau
	m.lisse:cylindre(2, 0.8, CF(0, 4.9, -0.7), CHROME, 9, { uni = true })
	m.lisse:pave(V(2.3, 0.5, 2.1), CF(0, 3.8, -0.7), C.fer, { arete = 0.09, uni = true })
	-- Volant, bielle et carter jaune
	local wheel = CF(1.75, 6.3, 0.2) * COUCHE
	m.lisse:anneau(1.55, 0.44, wheel, C.rouge, 14, 5, { uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(3, 0.24, 0.26), wheel * tourne(0, i * 60, 0), C.rouge, { uni = true })
	end
	m.lisse:cylindre(0.7, 0.8, wheel, LAITON, 8, { uni = true })
	m.lisse:pave(V(0.5, 3.8, 1.3), CF(-1.72, 4.2, 0.9), C.jaune, { arete = 0.1, uni = true })
	for i = 0, 3 do
		m.lisse:pave(V(0.08, 0.3, 1.1), CF(-2, 2.9 + i * 0.85, 0.9) * tourne(28, 0, 0), C.encre, { uni = true })
	end
	-- Table à rouleaux
	for i = 0, 5 do
		m.lisse:cylindre(2, 0.32, CF(0, 0.95, -3.4 + i * 0.62) * COUCHE, C.acier, 7, { uni = true })
	end
	for _, x in { -1.1, 1.1 } do
		m.lisse:pave(V(0.2, 0.44, 4), CF(x, 0.9, -1.9), C.fer, { uni = true })
		m.lisse:pave(V(0.24, 0.8, 0.24), CF(x, 0.4, -3.6), C.fer, { uni = true })
	end
	Annexes.caisse(m, CF(0, 1.12, -0.7), V(2, 1.5, 1.8), C.bois, GRAIN)
end

-- Presse hydraulique dorée : quatre colonnes, un vérin et son pupitre
function objets.presse3(m)
	local gold = C.jaune
	m.lisse:pave(V(5.4, 0.5, 4.4), CF(0, 0.25, 0), C.pierre, { arete = 0.12 })
	m.lisse:pave(V(4.4, 0.9, 3.4), CF(0, 0.9, 0), gold, { arete = 0.14, force = 0.4 })
	for _, x in { -1.75, 1.75 } do
		for _, z in { -1.25, 1.25 } do
			m.lisse:cylindre(5.6, 0.46, CF(x, 4, z), CHROME, 7, { uni = true })
			for _, y in { 1.45, 6.3 } do
				m.lisse:cylindre(0.3, 0.8, CF(x, y, z), C.fer, 6, { uni = true })
			end
		end
	end
	m.lisse:pave(V(4.6, 1.3, 3.6), CF(0, 7.1, 0), gold, { arete = 0.18, uni = true })
	m.lisse:tour({ { 1, 7.7 }, { 1, 9 }, { 1.12, 9.04, C.fer }, { 1.12, 9.3 }, { 0.5, 9.4 }, { 0.4, 9.8 }, { 0, 9.8 } }, CFrame.identity, C.orange, { pans = 10, uni = true })
	m.lisse:cylindre(2.4, 0.86, CF(0, 5.4, 0), CHROME, 9, { uni = true })
	m.lisse:pave(V(4.2, 0.6, 3.1), CF(0, 4.2, 0), C.fer, { arete = 0.1, uni = true })
	-- Bandes d'avertissement
	for i = 0, 6 do
		m.lisse:pave(V(0.42, 0.46, 0.06), CF(-1.8 + i * 0.6, 4.2, -1.57) * tourne(0, 0, 24), if i % 2 == 0 then C.encre else C.jaune, { uni = true })
	end
	Roues.epi(m.lisse, CF(0, 7.1, -1.84), 1.1)
	-- Flexibles et manomètre
	for _, s in { -1, 1 } do
		m.lisse:tube({ V(s * 0.9, 8.5, 0), V(s * 2.6, 8.4, 0.2), V(s * 2.7, 5, 0.6), V(s * 2.3, 1.2, 0.8) }, 0.24, C.encre, { rayon = 0.8, segments = 3, pans = 5, uni = true })
	end
	m.lisse:tour({ { 0.62, 0 }, { 0.6, 0.2, C.creme }, { 0, 0.2 } }, CF(1.35, 7.15, -1.8) * DEVANT, C.fer, { pans = 10, uni = true })
	m.lisse:pave(V(0.08, 0.44, 0.05), CF(1.35, 7.15, -2.04) * tourne(0, 0, 40) * CF(0, 0.18, 0), C.rouge, { uni = true })
	-- Pupitre et ses boutons
	m.lisse:pave(V(0.3, 1.9, 0.3), CF(-3.1, 0.95, -1.5), C.fer, { uni = true })
	m.lisse:pave(V(1.2, 0.8, 0.36), CF(-3.1, 2.2, -1.55) * tourne(30, 0, 0), C.turquoise, { arete = 0.07, uni = true })
	for i = 0, 2 do
		m.lisse:cylindre(0.12, 0.24, CF(-3.1, 2.2, -1.55) * tourne(30, 0, 0) * CF(-0.36 + i * 0.36, 0, -0.2) * DEVANT, choix({ C.rouge, C.feuille, C.jaune }, i), 7, { uni = true })
	end
	Annexes.caisse(m, CF(0, 1.36, 0), V(2.7, 2.1, 2.2), C.boisClair, GRAIN)
end

----------------------------------------------------------------------------------------------------
-- La vitesse et les employés

-- Roue dentée de rayon 1, moulée en blanc : sa couleur vient à la pose. Face vers -Z
function objets.engrenage(m)
	local cf = DEVANT
	local teeth = 11
	m.toit:tour({ { 0.62, -0.13 }, { 0.84, -0.13 }, { 0.84, 0.13 }, { 0.62, 0.13 } }, cf, Batir.BLANC, { pans = 22, boucle = true, uni = true })
	for i = 0, teeth - 1 do
		m.toit:pave(V(0.27, 0.26, 0.24), cf * tourne(0, i * 360 / teeth, 0) * CF(0, 0, -0.93), Batir.BLANC, { haut = { 0.94, 1 }, uni = true })
	end
	for i = 0, 4 do
		m.toit:pave(V(0.16, 0.14, 0.5), cf * tourne(0, i * 72, 0) * CF(0, 0, -0.42), Batir.nuance(Batir.BLANC, 0.86), { uni = true })
	end
	m.toit:tour({ { 0.26, -0.16 }, { 0.26, 0.2 }, { 0.12, 0.22 }, { 0.12, 0.34 }, { 0, 0.34 } }, cf, Batir.nuance(Batir.BLANC, 0.7), { pans = 8, uni = true })
end

-- Baie de la salle des machines, posée sur un mur : les rouages y tournent. Origine : son milieu, sur le mur
function objets.baie(m)
	for i = 0, 5 do
		m.lisse:pave(V(6.8, 0.96, 0.2), CF(0, -2.4 + i * 0.96, -0.12), choix({ sombre(C.bois, 0.42), sombre(C.bois, 0.36), sombre(C.bois, 0.48) }, i), { uni = true })
	end
	for _, y in { -3, 3 } do
		m.lisse:pave(V(7.7, 0.5, 0.7), CF(0, y, -0.32), C.creme, { axe = 1, arete = 0.09, uni = true })
	end
	for _, x in { -3.55, 3.55 } do
		m.lisse:pave(V(0.5, 5.6, 0.62), CF(x, 0, -0.3), C.creme, { axe = 2, arete = 0.09, uni = true })
	end
	for _, x in { -3.55, 3.55 } do
		for _, y in { -3, 3 } do
			m.lisse:cylindre(0.16, 0.34, CF(x, y, -0.68) * DEVANT, C.fer, 6, { uni = true })
		end
	end
	-- Éclair doré sur son écusson
	m.lisse:cylindre(0.2, 1.7, CF(0, 3.05, -0.72) * DEVANT, C.rouge, 10, { uni = true })
	m.lisse:contour({ P(0.14, 0.72), P(-0.42, -0.1), P(-0.04, -0.06), P(-0.16, -0.72), P(0.42, 0.14), P(0.04, 0.1) }, 0.14, CF(0, 3.05, -0.86), C.jaune, { uni = true })
end

-- Tableau d'honneur des employés
function objets.honneur(m)
	for _, x in { -1.5, 1.5 } do
		m.lisse:pave(V(0.36, 4.9, 0.36), CF(x, 2.45, 0.1), C.boisSombre, { axe = 2, arete = 0.06, force = 0.5 })
	end
	for i = 0, 2 do
		m.lisse:pave(V(3.5, 0.92, 0.2), CF(0, 2.2 + i * 0.96, 0), choix({ C.boisClair, clair(C.boisClair, 0.08), sombre(C.boisClair, 0.05) }, i), { arete = 0.05, uni = true })
	end
	for _, y in { 1.66, 4.66 } do
		m.lisse:pave(V(3.8, 0.24, 0.34), CF(0, y, -0.02), C.creme, { arete = 0.05, uni = true })
	end
	Batir.toit(m, 4.4, { { 0, 0.55 }, { 0.8, 0 } }, CF(0, 4.8, 0.05), C.rouge, { rives = C.rougeSombre, rive = 0.24, couche = m.lisse, large = 0.9, rangs = 2 })
	-- La tête de l'employé : chapeau de paille et foulard
	local head = CF(0, 3.74, -0.16)
	m.lisse:pave(V(0.86, 0.8, 0.24), head, C.peau, { arete = 0.08, uni = true })
	m.lisse:pave(V(1.5, 0.14, 0.34), head * CF(0, 0.42, 0), C.paille, { uni = true })
	m.lisse:pave(V(0.86, 0.36, 0.3), head * CF(0, 0.62, 0), C.paille, { arete = 0.06, uni = true })
	m.lisse:pave(V(0.88, 0.1, 0.32), head * CF(0, 0.52, 0), C.rouge, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.1, 0.18, 0.04), head * CF(s * 0.19, 0.06, -0.13), C.encre, { uni = true })
	end
	m.lisse:pave(V(0.4, 0.07, 0.04), head * CF(0, -0.2, -0.13), C.rougeSombre, { uni = true })
end

function objets.etoile(m)
	local points = {}
	for i = 0, 9 do
		local angle, radius = math.rad(90 + i * 36), if i % 2 == 0 then 0.5 else 0.22
		points[i + 1] = P(math.cos(angle) * radius, math.sin(angle) * radius)
	end
	m.lisse:contour(points, 0.14, CFrame.identity, C.jaune, { arete = 0.05, tranche = C.orange, uni = true })
end

----------------------------------------------------------------------------------------------------
-- Pose

local function poser(parent: Instance, name: string, cf: CFrame, scale: number?, ombre: boolean?): { [string]: BasePart }
	return Bloc.moule(parent, "annexe:" .. name, cf, objets[name], { fondre = TOUT, echelle = scale, ombre = ombre })
end

local function obstacle(parent: Instance, cf: CFrame, width: number, height: number, depth: number)
	Bloc.mur(parent, V(width, height, depth), cf * CF(0, height / 2, 0), Enum.Material.Wood)
end

-- Réserve de matières, de plus en plus grande : un coffre, deux, une trémie, un silo, puis un second, plus haut, derrière.
-- Un rang par ligne : le modèle, sa taille, et celle du second
local RESERVES: { { any } } = {
	{ "coffre", 0.88 },
	{ "coffre", 1 },
	{ "coffre", 1, 0.96 },
	{ "coffre", 1, 1.12 },
	{ "tremie", 0.9 },
	{ "tremie", 1 },
	{ "silo", 0.9 },
	{ "silo", 1 },
	{ "silo", 1, 1.08 },
	{ "silo", 1, 1.25 },
}
-- Ce qu'aucun joueur ne traverse : largeur et hauteur ; second : où va le second
local TAS: { [string]: any } = {
	coffre = { large = 4.5, haut = 3, second = CF(0.3, 0, 4.6) * tourne(0, 8, 0) },
	tremie = { large = 4.6, haut = 10 },
	silo = { large = 6, haut = 11, second = CF(0, 0, 8) * tourne(0, 25, 0) },
}
function Annexes.reserve(parent: Instance, cf: CFrame, level: number)
	local reserve = RESERVES[math.min(level, #RESERVES)]
	if not reserve then
		return
	end
	local name = reserve[1]
	local tas = TAS[name]
	for i = 1, #reserve - 1 do
		local at, scale = if i == 1 then cf else cf * tas.second, reserve[i + 1]
		poser(parent, name, at, scale)
		obstacle(parent, at, tas.large * scale, tas.haut * scale, (if name == "coffre" then 3 else tas.large) * scale)
	end
end

-- Ce que la sortie peut garder : une palette de caisses, un appentis, puis un quai et sa potence
function Annexes.sortie(parent: Instance, cf: CFrame, level: number)
	if level <= 0 then
		return
	end
	local parts = poser(parent, if level == 1 then "palette" elseif level == 2 then "appentis" else "quai", cf)
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
	if level == 1 then
		obstacle(parent, cf, 5.2, 3.6, 4.1)
	elseif level == 2 then
		obstacle(parent, cf, 6.9, 7, 4)
	else
		obstacle(parent, cf, 9, 8, 6.6)
		obstacle(parent, cf * CF(3.9, 0, -4.2), 1.4, 9, 1.4)
	end
end

-- Presse à caisses : de bois, de fonte, puis hydraulique, chacune de plus en plus grosse. Un rang par ligne : modèle, taille
local PRESSES = { { 1, 0.94 }, { 1, 1 }, { 1, 1.06 }, { 2, 0.94 }, { 2, 1 }, { 2, 1.06 }, { 3, 0.92 }, { 3, 0.96 }, { 3, 1 }, { 3, 1.04 }, { 3, 1.08 } }
function Annexes.presse(parent: Instance, cf: CFrame, level: number)
	local presse = PRESSES[math.min(level, #PRESSES)]
	if presse then
		poser(parent, "presse" .. presse[1], cf, presse[2])
		obstacle(parent, cf, 4.6, 7, 3.6)
	end
end

-- Les rouages de la vitesse, dans une baie posée sur un mur : ils tournent plus vite à chaque rang, et une roue de plus vient
-- presque à chaque fois, qui entraîne les autres.
-- cf : au milieu de la baie, sur le mur. { x, y, rayon, angle }
local TRAIN = {
	{ -1.75, 0.65, 1.5, 0 },
	{ 0.42, -0.6, 1.02, 16 },
	{ 1.95, 0.8, 1.06, 4 },
	{ -0.05, 1.67, 0.86, 9 },
	{ -2.2, -1.65, 0.82, 20 },
	{ 2.3, -1.35, 0.98, 12 },
}
local TEINTES = { LAITON, C.acier, C.rouge, C.turquoise, C.acier, LAITON }
function Annexes.rouages(parent: Instance, cf: CFrame, level: number, scale: number)
	if level <= 0 then
		return
	end
	poser(parent, "baie", cf, scale, false)
	for i = 1, math.min(math.ceil(level * 0.6), #TRAIN) do
		local gear = TRAIN[i]
		local model = Bloc.model(parent, "Rouage")
		local at = cf * CF(gear[1] * scale, gear[2] * scale, -(0.42 + (i % 2) * 0.16) * scale)
		local parts = Bloc.moule(model, "annexe:engrenage", at * tourne(0, 0, gear[4]), objets.engrenage, {
			fondre = TOUT,
			echelle = gear[3] * scale,
			teinte = { toit = TEINTES[i] },
			ombre = false,
			mobile = true,
		})
		if parts.toit then
			model.PrimaryPart = parts.toit
		end
		-- Une roue sur deux tourne dans l'autre sens, les petites plus vite
		model:SetAttribute("Speed", (if i % 2 == 0 then -1 else 1) * (0.7 + level * 0.15) / gear[3])
		model:AddTag("Helice")
	end
end

-- Tableau d'honneur : une étoile par rang de l'employé, sur deux lignes à partir de six
function Annexes.honneur(parent: Instance, cf: CFrame, stars: number)
	if stars <= 0 then
		return
	end
	poser(parent, "honneur", cf)
	obstacle(parent, cf, 3.8, 5, 0.6)
	local rows = if stars > 5 then 2 else 1
	local top = math.ceil(stars / rows)
	for i = 1, stars do
		local row = if i > top then 1 else 0
		local count, column = if row == 0 then top else stars - top, if row == 0 then i else i - top
		local x = (column - (count + 1) / 2) * math.min(0.86, 3.3 / top)
		local y = if rows == 1 then 2.5 + (i % 2) * 0.1 else 2.84 - row * 0.66
		poser(parent, "etoile", cf * CF(x, y, -0.2), math.min(1, 3.1 / top), false)
	end
end

return Annexes
