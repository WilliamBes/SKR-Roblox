-- Outillage : ce qu'on trouve dans un atelier ou une station-service, enseignes comprises, à ajouter à un moule (voir
-- shared/Moule). Chaque objet se donne par cf : au sol ou sur sa planche, au milieu, face vers -Z ; accroché au mur, par
-- son milieu. Servi par le magasin du village (Concession) et le garage des fermes (Garage, Stations).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Roues = require(script.Parent.Roues)

local Outillage = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT

local LAITON = C.jaune:Lerp(C.orange, 0.3)
Outillage.LAITON = LAITON

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

----------------------------------------------------------------------------------------------------
-- Éclairage

-- Suspension d'atelier : câble, abat-jour émaillé et ampoule. at : en haut du câble
function Outillage.suspension(m: any, at: Vector3, drop: number, color: Color3)
	m.lisse:tube({ at, at - V(0, drop, 0) }, 0.08, C.fer, { pans = 3, uni = true, ouvert = true })
	local lamp = CF(at - V(0, drop, 0))
	m.lisse:tour({ { 0.95, -0.55 }, { 0.8, -0.3 }, { 0.3, -0.02 }, { 0.2, 0.2 }, { 0, 0.24 } }, lamp, color, { pans = 10, ouvert = true, uni = true })
	m.lisse:tour({ { 0.93, -0.54 }, { 0.28, -0.04 }, { 0, 0 } }, lamp, C.creme, { pans = 10, ouvert = true, uni = true })
	m.lumiere:boule(V(0.5, 0.5, 0.5), lamp * CF(0, -0.42, 0), C.lampe, "boule", { finesse = 0 })
end

----------------------------------------------------------------------------------------------------
-- Outils

-- Clé plate accrochée au mur
function Outillage.cle(m: any, cf: CFrame, size: number)
	m.lisse:pave(V(0.18, 1.1, 0.08) * size, cf, clair(C.acier, 0.15), { uni = true })
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			m.lisse:pave(V(0.15, 0.32, 0.08) * size, cf * CF(t * 0.14 * size, s * 0.66 * size, 0) * tourne(0, 0, s * t * 18), clair(C.acier, 0.15), { uni = true })
		end
	end
end

-- Panneau d'outils : clés, marteau, scie, équerre et tournevis. 8,6 studs de large, 3,2 de haut
function Outillage.panneau(m: any, cf: CFrame)
	m.bois:pave(V(8.6, 3.2, 0.2), cf, C.boisClair, { arete = 0.05, uni = true })
	for i = 0, 4 do
		Outillage.cle(m, cf * CF(-3.8 + i * 0.62, 0.5 - i * 0.05, -0.16), 1.2 - i * 0.12)
	end
	m.lisse:pave(V(0.16, 1.5, 0.12), cf * CF(-0.1, 0.1, -0.18), C.bois, { uni = true })
	m.lisse:pave(V(0.8, 0.34, 0.26), cf * CF(-0.1, 0.95, -0.2), C.fer, { arete = 0.05, uni = true })
	m.lisse:contour({ P(0, 0), P(2.1, 0.12), P(2.1, 0.34), P(0, 0.72) }, 0.06, cf * CF(0.7, 0.3, -0.16), clair(C.acier, 0.2), { uni = true })
	m.lisse:pave(V(0.5, 0.85, 0.16), cf * CF(0.56, 0.62, -0.18), C.orange, { arete = 0.06, uni = true })
	m.lisse:pave(V(0.16, 1.5, 0.06), cf * CF(3.3, 0.2, -0.16), LAITON, { uni = true })
	m.lisse:pave(V(1, 0.16, 0.06), cf * CF(3.72, -0.5, -0.16), LAITON, { uni = true })
	for i = 0, 6 do
		m.lisse:pave(V(0.13, 0.62 - i * 0.03, 0.1), cf * CF(0.7 + i * 0.32, -0.9, -0.16), choix({ C.rouge, C.jaune, C.bleu }, i), { uni = true })
		m.lisse:pave(V(0.06, 0.4, 0.06), cf * CF(0.7 + i * 0.32, -1.32, -0.16), C.acier, { uni = true })
	end
end

-- Servante à tiroirs sur roulettes
function Outillage.servante(m: any, cf: CFrame, color: Color3?)
	local tint = color or C.rouge
	m.metal:pave(V(1.9, 2.4, 1.3), cf * CF(0, 1.65, 0), tint, { arete = 0.09, uni = true })
	for i = 0, 4 do
		m.metal:carreau(V(1.7, 0.38, 0.1), cf * CF(0, 0.75 + i * 0.44, -0.66), clair(tint, 0.12), { arete = 0.05, uni = true })
		m.metal:pave(V(1, 0.08, 0.1), cf * CF(0, 0.86 + i * 0.44, -0.74), Roues.CHROME, { uni = true })
	end
	for _, x in { -0.7, 0.7 } do
		for _, z in { -0.45, 0.45 } do
			m.metal:cylindre(0.2, 0.44, cf * CF(x, 0.22, z) * COUCHE, C.encre, 7, { uni = true })
		end
	end
	Outillage.cle(m, cf * CF(0.2, 2.92, 0) * tourne(90, 30, 0), 1)
end

-- Compresseur : cuve couchée, moteur et poulie
function Outillage.compresseur(m: any, cf: CFrame)
	m.metal:cylindre(2.6, 1.3, cf * CF(0, 1.3, 0) * COUCHE, C.rouge, 10, { uni = true })
	m.metal:pave(V(1.1, 0.8, 0.8), cf * CF(-0.3, 2.3, 0), C.fer, { arete = 0.1, uni = true })
	m.metal:cylindre(0.24, 1.1, cf * CF(0.8, 2.4, -0.2) * DEVANT, C.encre, 9, { uni = true })
	for _, s in { -1, 1 } do
		m.metal:cylindre(0.3, 0.8, cf * CF(s * 0.9, 0.4, 0.5) * COUCHE, C.encre, 8, { uni = true })
		m.metal:pave(V(0.2, 0.8, 0.2), cf * CF(s * 0.9, 0.4, -0.4), C.fer, { uni = true })
	end
end

-- Petite grue d'atelier, un moteur pendu au crochet
function Outillage.grue(m: any, cf: CFrame)
	m.metal:tube({ cf * V(0, 0.4, 0.9), cf * V(0, 5.4, 0.9), cf * V(0, 6, -1.4) }, 0.4, C.orange, { pans = 5, uni = true })
	m.metal:tube({ cf * V(0, 2.6, 0.7), cf * V(0, 5.3, -0.5) }, 0.26, C.acier, { pans = 5, uni = true })
	for _, s in { -1, 1 } do
		m.metal:tube({ cf * V(0, 0.34, 0.9), cf * V(s * 1.2, 0.3, -1.6) }, 0.32, C.orange, { pans = 4, uni = true })
		m.lisse:cylindre(0.24, 0.5, cf * CF(s * 1.2, 0.25, -1.6) * COUCHE, C.encre, 7, { uni = true })
	end
	m.lisse:tube({ cf * V(0, 6, -1.4), cf * V(0, 4.3, -1.4) }, 0.1, C.fer, { pans = 3, uni = true })
	local engine = cf * CF(0, 3.3, -1.4)
	m.lisse:pave(V(1.2, 1.3, 1.6), engine, C.acier, { arete = 0.12, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.5, 0.6, 1.4), engine * CF(s * 0.62, 0.62, 0) * tourne(0, 0, -s * 28), C.rouge, { arete = 0.08, uni = true })
	end
	m.lisse:cylindre(0.24, 1, engine * CF(0, -0.1, -0.92) * DEVANT, C.encre, 9, { uni = true })
end

----------------------------------------------------------------------------------------------------
-- Pneus, huile et essence

-- Pneu posé à plat
function Outillage.pneu(m: any, cf: CFrame, radius: number)
	m.lisse:tour({ { radius * 0.56, 0.08 }, { radius * 0.9, 0 }, { radius, 0.16 }, { radius, radius * 0.5 }, { radius * 0.9, radius * 0.66 }, { radius * 0.56, radius * 0.58 } }, cf, Roues.GOMME, { pans = 11, boucle = true, uni = true })
end

-- Pile de count pneus, jamais tout à fait d'aplomb
function Outillage.pile(m: any, cf: CFrame, count: number, radius: number)
	for i = 0, count - 1 do
		Outillage.pneu(m, cf * CF((i * 5 % 3 - 1) * 0.08, i * radius * 0.66, (i * 7 % 3 - 1) * 0.08) * tourne(0, i * 13, 0), radius)
	end
end

-- Rayonnage à pneus, deux étages de cinq
function Outillage.rayonnage(m: any, cf: CFrame, color: Color3)
	for _, x in { -2.2, 2.2 } do
		for _, z in { -0.7, 0.7 } do
			m.metal:pave(V(0.2, 5.4, 0.2), cf * CF(x, 2.7, z), color, { uni = true })
		end
	end
	for level = 0, 1 do
		for _, z in { -0.62, 0.62 } do
			m.metal:tube({ cf * V(-2.2, 0.7 + level * 2.6, z), cf * V(2.2, 0.7 + level * 2.6, z) }, 0.2, color, { pans = 4, uni = true })
		end
		for i = 0, 4 do
			Outillage.pneu(m, cf * CF(-1.6 + i * 0.8 - 0.32, 1.72 + level * 2.6, 0) * tourne(0, 0, -90), 1.1 - (i % 2) * 0.06)
		end
	end
end

-- Tonneau de tôle et son étiquette. turn : où elle est tournée, en degrés
function Outillage.tonneau(m: any, cf: CFrame, color: Color3, turn: number?)
	m.metal:tour({ { 0.84, 0 }, { 0.9, 0.08 }, { 0.84, 0.16 }, { 0.84, 0.95 }, { 0.9, 1.05 }, { 0.84, 1.15 }, { 0.84, 1.95 }, { 0.9, 2.05 }, { 0.84, 2.6 }, { 0.78, 2.66 }, { 0.74, 2.56 }, { 0, 2.56 } }, cf, color, { pans = 10, uni = true })
	m.lisse:pave(V(0.7, 0.7, 0.06), cf * tourne(0, turn or 0, 0) * CF(0, 1.5, -0.86), C.creme, { uni = true })
end

-- Pompe à essence ancienne, coiffée d'un globe, un cadran de chaque côté
function Outillage.pompe(m: any, cf: CFrame, color: Color3?)
	local tint = color or C.rouge
	m.lisse:pave(V(2, 0.4, 1.7), cf * CF(0, 0.2, 0), C.fer, { arete = 0.08, uni = true })
	m.lisse:pave(V(1.7, 3.4, 1.4), cf * CF(0, 2.1, 0), tint, { arete = 0.16, force = 0.4 })
	m.lisse:pave(V(1.5, 1.9, 1.25), cf * CF(0, 4.6, 0), tint, { arete = 0.16, haut = { 0.8, 0.86 }, uni = true })
	m.lisse:pave(V(1.8, 0.24, 1.5), cf * CF(0, 3.74, 0), C.creme, { arete = 0.06, uni = true })
	for _, s in { 0, 180 } do
		local face = cf * tourne(0, s, 0)
		m.lisse:tour({ { 0.6, 0 }, { 0.56, 0.12, C.creme }, { 0, 0.12 } }, face * CF(0, 4.7, -0.56) * DEVANT, LAITON, { pans = 10, uni = true })
		m.lisse:pave(V(0.07, 0.44, 0.05), face * CF(0, 4.7, -0.7) * tourne(0, 0, -40) * CF(0, 0.18, 0), C.encre, { uni = true })
		m.lisse:pave(V(1.1, 0.6, 0.08), face * CF(0, 2.9, -0.7), C.creme, { arete = 0.03, uni = true })
		for i = 0, 2 do
			m.lisse:pave(V(0.24, 0.4, 0.06), face * CF(-0.33 + i * 0.33, 2.9, -0.74), C.encre, { uni = true })
		end
		Roues.epi(m.lisse, face * CF(0, 1.6, -0.74), 1)
	end
	m.lisse:tour({ { 0.4, 0 }, { 0.3, 0.3 } }, cf * CF(0, 5.5, 0), C.creme, { pans = 8, uni = true, ouvert = true })
	m.lumiere:boule(V(1.5, 1.5, 1.5), cf * CF(0, 6.5, 0), C.lampe, "boule", { finesse = 1 })
	m.lisse:tube({ cf * V(0.86, 3.4, 0), cf * V(1.6, 2.6, 0.2), cf * V(1.5, 0.9, 0.5), cf * V(1.1, 1.2, 0.9), cf * V(0.96, 2.4, 0.5) }, 0.2, C.encre, { rayon = 0.4, segments = 2, pans = 5, uni = true })
	m.lisse:pave(V(0.24, 0.9, 0.3), cf * CF(1, 2.6, 0.5) * tourne(24, 0, 0), C.acier, { arete = 0.05, uni = true })
end

-- Présentoir à bidons d'huile, 2,2 studs de large
function Outillage.bidons(m: any, cf: CFrame)
	for i = 0, 4 do
		m.lisse:tour({ { 0.26, 0 }, { 0.26, 0.6 }, { 0.1, 0.78 }, { 0.1, 0.9 }, { 0, 0.9 } }, cf * CF(-0.7 + (i % 3) * 0.7, if i < 3 then 1.16 else 0.2, 0), choix({ C.jaune, C.bleu, C.feuille, C.rouge }, i), { pans = 7, uni = true })
	end
	for k = 0, 1 do
		m.lisse:pave(V(2.2, 0.12, 0.7), cf * CF(0, 0.12 + k * 0.98, 0), C.acier, { uni = true })
	end
	for _, x in { -1.05, 1.05 } do
		m.lisse:pave(V(0.12, 2.1, 0.7), cf * CF(x, 0.9, 0), C.acier, { uni = true })
	end
end

-- Jerrican et son bec
function Outillage.jerrican(m: any, cf: CFrame, color: Color3)
	m.lisse:pave(V(0.62, 1.5, 1.1), cf * CF(0, 0.76, 0), color, { arete = 0.09, uni = true })
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			m.lisse:pave(V(0.06, 1.2, 0.12), cf * CF(s * 0.32, 0.74, 0) * tourne(t * 36, 0, 0), sombre(color, 0.18), { uni = true })
		end
	end
	m.lisse:tube({ cf * V(0, 1.5, -0.3), cf * V(0, 1.82, -0.26), cf * V(0, 1.82, 0.2), cf * V(0, 1.5, 0.26) }, 0.14, sombre(color, 0.2), { pans = 4, uni = true })
	m.lisse:cylindre(0.3, 0.34, cf * CF(0, 1.6, 0.42), C.fer, 7, { uni = true })
end

-- Casque rond, posé
function Outillage.casque(m: any, cf: CFrame, color: Color3)
	m.lisse:tour({ { 0.42, 0.06 }, { 0.46, 0.34 }, { 0.36, 0.66 }, { 0, 0.82 } }, cf, color, { pans = 8, uni = true })
	m.lisse:pave(V(0.66, 0.24, 0.2), cf * CF(0, 0.36, -0.4), C.encre, { arete = 0.05, uni = true })
	m.lisse:pave(V(0.12, 0.1, 0.9), cf * CF(0, 0.82, 0), C.creme, { uni = true })
end

----------------------------------------------------------------------------------------------------
-- Enseignes

-- L'emblème des véhicules : une roue et deux épis. cf : au centre, face vers -Z ; r : rayon de la roue
function Outillage.embleme(m: any, cf: CFrame, r: number)
	local wheel = cf * tourne(90, 0, 0)
	m.lisse:anneau(r * 0.84, r * 0.32, wheel, Roues.GOMME, 14, 6)
	m.lisse:tour({ { r * 0.7, -0.1 }, { r * 0.7, 0.12 }, { r * 0.52, 0.12 }, { r * 0.52, -0.1 } }, wheel, C.creme, { pans = 14, boucle = true, uni = true })
	for i = 0, 5 do
		m.lisse:pave(V(r * 0.15, r * 0.5, 0.16), cf * tourne(0, 0, i * 60) * CF(0, r * 0.34, 0), LAITON, { uni = true })
	end
	m.lisse:tour({ { r * 0.24, -0.12 }, { r * 0.24, 0.16 }, { 0, 0.28 } }, cf * DEVANT, C.jaune, { pans = 8, uni = true })
	for _, s in { -1, 1 } do
		-- Tige courbe et grains, de part et d'autre
		local function at(t: number): Vector3
			local a = math.rad(-62 + t * 118)
			return V(s * math.cos(a) * r * 1.28, math.sin(a) * r * 1.28, 0)
		end
		m.lisse:tube({ cf * at(0), cf * at(0.33), cf * at(0.66), cf * at(1) }, r * 0.07, sombre(C.ble, 0.15), { pans = 4, uni = true })
		for i = 0, 6 do
			local t = 0.3 + i * 0.115
			local point = at(t)
			local angle = math.deg(math.atan2(point.Y, point.X))
			m.lisse:losange(V(r * 0.22, r * 0.42, r * 0.2), cf * CF(point * (1 + (i % 2 - 0.5) * 0.15)) * tourne(0, 0, angle + s * ((i % 2 - 0.5) * 50)), if i % 2 == 0 then C.ble else clair(C.ble, 0.25), { uni = true })
		end
	end
end

-- Panneau d'enseigne : fond rouge, cadre crème, ampoules tout autour. cf : au centre, face vers -Z
function Outillage.enseigne(m: any, cf: CFrame, width: number, height: number)
	local w, h, cut = width / 2, height / 2, 0.5
	local function shape(grow: number): { Vector2 }
		local x, y = w + grow, h + grow
		return { P(-x + cut, -y), P(x - cut, -y), P(x, -y + cut), P(x, y - cut), P(x - cut, y), P(-x + cut, y), P(-x, y - cut), P(-x, -y + cut) }
	end
	m.lisse:contour(shape(0.3), 0.4, cf * CF(0, 0, 0.12), C.creme, { arete = 0.1, uni = true })
	m.lisse:contour(shape(-0.12), 0.4, cf, C.rougeSombre, { arete = 0.06, uni = true })
	local n = math.round(width / 0.95)
	for i = 0, n do
		for _, s in { -1, 1 } do
			m.lumiere:losange(V(0.24, 0.24, 0.24), cf * CF(-w + 0.45 + i * (width - 0.9) / n, s * (h + 0.09), -0.16), C.lampe, { uni = true })
		end
	end
	for i = 1, math.round(height / 0.95) - 1 do
		for _, s in { -1, 1 } do
			m.lumiere:losange(V(0.24, 0.24, 0.24), cf * CF(s * (w + 0.09), -h + i * height / math.round(height / 0.95), -0.16), C.lampe, { uni = true })
		end
	end
end

return Outillage
