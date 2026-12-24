-- Les stations du garage : ce qu'on dresse autour d'un véhicule garé. Chacune est faite pour le sien (voir
-- Config.VehicleOrder), du petit quai de recharge du gyropode à l'aérodrome du dirigeable ; « libre » : la place attend.
-- cf : au milieu de la place, sur la dalle, la sortie vers -Z. La place fait 18 studs sur 33 ; devant (z < -5), rien ne gêne
-- la manœuvre. Le véhicule y est posé par Plan.garee ; ce qu'il occupe : Config.Vehicles[sorte].size.
--
-- Ce qui couvre le véhicule (toit, murs hauts) va dans la couche m.toit : l'appareil l'efface pour le joueur qui est
-- dessous (voir client/Abris). Le reste va dans les autres couches.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Decor = require(script.Parent.Decor)
local Etals = require(script.Parent.Etals)
local Jardins = require(script.Parent.Jardins)
local Mobilier = require(script.Parent.Mobilier)
local Outillage = require(script.Parent.Outillage)
local Roues = require(script.Parent.Roues)
local Voirie = require(script.Parent.Voirie)

local Stations = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT
local CHROME = Roues.CHROME
local LAITON = Outillage.LAITON
local UP = Vector3.yAxis
local DEMI_TOUR = tourne(0, 180, 0)

local BOIS = C.boisSombre
local PEINTURE = C.creme
local PLANCHES = { C.boisClair, C.bois, clair(C.bois, 0.08), C.bois:Lerp(C.boisClair, 0.5) }
local PIERRES = { C.pierre, clair(C.pierre, 0.14), sombre(C.pierre, 0.09), C.pierre:Lerp(C.creme, 0.35) }
local FANIONS = { C.rouge, C.jaune, C.bleu, C.feuille, C.orange }

type Station = {
	make: (any) -> (),
	fondre: { string }, -- couches rangées avec m.lisse : une forme et une pièce de moins pour chacune
	murs: { { number } }, -- ce qui arrête le joueur : x0, x1, y0, y1, z0, z1
	-- Objets du jeu posés autour. cote : 1 si le bord extérieur du garage est vers +X, -1 s'il est vers -X
	autour: ((Instance, CFrame, number) -> ())?,
}

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

-- Le même moule, dont toutes les couches vont dans celle qui s'efface
local function couvert(m: any): any
	local toit = m.toit
	return { lisse = toit, bois = toit, pierre = toit, metal = toit, terre = toit, mur = toit, toit = toit, verre = toit }
end

----------------------------------------------------------------------------------------------------
-- Peinture au sol

local function plat(couche: any, x0: number, x1: number, z0: number, z1: number, y: number, color: Color3)
	couche:face({ V(x0, y, z0), V(x1, y, z0), V(x1, y, z1), V(x0, y, z1) }, UP, color)
end

local function disque(m: any, at: Vector3, radius: number, color: Color3, sides: number?)
	m.lisse:tour({ { radius, 0 }, { 0, 0.002 } }, CF(at), color, { pans = sides or 20, ouvert = true, uni = true })
end

local function anneau(m: any, at: Vector3, radius: number, wide: number, color: Color3, sides: number?)
	m.lisse:tour({ { radius, 0 }, { radius - wide, 0.002 } }, CF(at), color, { pans = sides or 20, ouvert = true, uni = true })
end

-- Le tracé de la place, à la taille du véhicule : deux lignes, un fond, et l'équerre de chaque coin avant
local function trace(m: any, half: number, front: number, back: number, color: Color3?)
	local tint = color or PEINTURE
	for _, s in { -1, 1 } do
		plat(m.lisse, s * half - 0.17, s * half + 0.17, front, back, 0.02, tint)
		plat(m.lisse, math.min(s * half, s * (half - 1.5)), math.max(s * half, s * (half - 1.5)), front, front + 0.34, 0.02, tint)
	end
	plat(m.lisse, -half - 0.17, half + 0.17, back - 0.34, back, 0.02, tint)
end

-- Butées de roues, rayées
local function butees(m: any, x: number, z: number)
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			m.lisse:pave(V(0.6, 0.42, 0.62), CF(s * x + (i - 1.5) * 0.58, 0.21, z), if i % 2 == 0 then C.jaune else C.encre, { arete = 0.09, uni = true })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Objets partagés entre stations

-- Suspension d'atelier, au bout d'un câble. at : en haut du câble
local function lampe(parent: Instance, at: CFrame)
	local parts = Bloc.moule(parent, "station:suspension", at, function(m)
		Outillage.suspension(m, Vector3.zero, 1.5, C.sapin)
	end, { ombre = false })
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
end

-- Lanterne accrochée à un poteau, face vers -Z
local function lanterne(parent: Instance, at: CFrame)
	local parts = Bloc.moule(parent, "station:lanterne", at, function(m)
		Batir.lanterne(m, CFrame.identity, 1.1)
	end, { ombre = false, fondre = { "metal" } })
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
end

-- Cône de chantier
local function cone(parent: Instance, at: CFrame)
	Bloc.moule(parent, "station:cone", at, function(m)
		m.lisse:pave(V(1.3, 0.16, 1.3), CF(0, 0.08, 0), C.encre, { arete = 0.05, uni = true })
		m.lisse:tour({ { 0.5, 0.16 }, { 0.38, 0.62, C.creme }, { 0.27, 1.05 }, { 0.13, 1.6 }, { 0, 1.62 } }, CFrame.identity, C.orange, { pans = 9, uni = true })
	end)
end

-- Panneau rond sur son mât, un dessin dedans. cf : au sol
local function mat(m: any, cf: CFrame, height: number, color: Color3, draw: (CFrame) -> ())
	m.lisse:tour({ { 0.5, 0 }, { 0.42, 0.3 }, { 0.13, 0.42 }, { 0.12, height - 0.6 } }, cf, C.fer, { pans = 7, uni = true, ouvert = true })
	local face = cf * CF(0, height, -0.12)
	m.lisse:tour({ { 1.16, 0 }, { 1.16, 0.16, C.creme }, { 0.98, 0.18 }, { 0, 0.18 } }, face * CF(0, 0, 0.1) * DEVANT, C.creme, { pans = 14, uni = true })
	m.lisse:tour({ { 0.98, 0 }, { 0, 0.004 } }, face * CF(0, 0, -0.09) * DEVANT, color, { pans = 14, ouvert = true, uni = true })
	m.lisse:tour({ { 1.16, 0 }, { 0, 0.004 } }, face * CF(0, 0, 0.11) * DEVANT * tourne(180, 0, 0), C.acier, { pans = 14, ouvert = true, uni = true })
	draw(face * CF(0, 0, -0.1))
end

-- Éclair d'un stud de haut
local ECLAIR = { P(0.1, 0.5), P(-0.26, -0.08), P(-0.02, -0.08), P(-0.12, -0.5), P(0.27, 0.1), P(0.03, 0.1), P(0.2, 0.5) }
local function eclair(m: any, cf: CFrame, size: number, color: Color3)
	local points = {}
	for i, p in ECLAIR do
		points[i] = p * size
	end
	m.lisse:contour(points, 0.06, cf * CF(0, 0, -0.03), color, { uni = true })
end

----------------------------------------------------------------------------------------------------
-- Gyropode : quai de recharge sous un toit de panneaux solaires

local function gyropode(m: any)
	local teal, cream = C.turquoise, C.creme
	-- Tapis de recharge, l'éclair devant
	disque(m, V(0, 0.012, 0), 3.7, cream)
	disque(m, V(0, 0.018, 0), 3.4, teal)
	anneau(m, V(0, 0.024, 0), 2.5, 0.24, cream)
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		m.lisse:losange(V(0.34, 0.12, 0.34), CF(math.cos(a) * 2.95, 0.05, math.sin(a) * 2.95), C.jaune, { uni = true })
	end
	-- Estrade de planches derrière
	for i = 0, 6 do
		m.bois:pave(V(12.4 - (i * 5 % 3) * 0.12, 0.34, 0.95), CF(0, 0.17, 4.4 + i), choix(PLANCHES, i * 3), { axe = 1, arete = 0.07, uni = true })
	end
	m.bois:pave(V(12.6, 0.42, 0.2), CF(0, 0.21, 3.86), BOIS, { axe = 1, uni = true })
	-- Deux bras courbes portent le toit
	local pane = CF(0, 8.7, 2.3) * tourne(-10, 0, 0)
	for _, s in { -1, 1 } do
		local x = s * 3.7
		m.lisse:tour({ { 0.7, 0 }, { 0.6, 0.3 }, { 0.34, 0.42 } }, CF(x, 0.34, 9.6), C.fer, { pans = 8, uni = true })
		m.lisse:tube({ V(x, 0.5, 9.6), V(x, 5, 10.1), V(x, 9.2, 8.6), pane * V(x, -0.32, 4.4), pane * V(x, -0.32, -4.9) }, 0.44, cream, { rayon = 1.6, segments = 3, pans = 8, bout = 0.28, uni = true })
	end
	for _, z in { -3.6, 0.4, 4.4 } do
		m.lisse:tube({ pane * V(-4.2, -0.3, z), pane * V(4.2, -0.3, z) }, 0.2, C.acier, { pans = 5, uni = true })
	end
	-- Panneaux : cadre crème, cellules bleu nuit et leur reflet
	m.toit:pave(V(9.6, 0.26, 11.4), pane, cream, { arete = 0.1, uni = true })
	local night = C.bleu:Lerp(C.encre, 0.42)
	for i = 0, 3 do
		for j = 0, 4 do
			local at = pane * CF((i - 1.5) * 2.3, 0.15, (j - 2) * 2.2)
			m.toit:pave(V(2.16, 0.1, 2.06), at, choix({ night, clair(night, 0.05), sombre(night, 0.08) }, i * 2 + j), { arete = 0.04, uni = true })
			local function on(x: number, z: number): Vector3
				return at * V(x, 0.058, z)
			end
			m.toit:face({ on(-0.9, -0.5), on(-0.9, -0.9), on(0.9, 0.3), on(0.9, 0.7) }, pane.UpVector, clair(C.bleu, 0.12))
			for k = -1, 1, 2 do
				m.toit:face({ on(k * 0.36 - 0.025, -1), on(k * 0.36 + 0.025, -1), on(k * 0.36 + 0.025, 1), on(k * 0.36 - 0.025, 1) }, pane.UpVector, C.acier)
			end
		end
	end
	-- La borne : écran, éclair, voyants, et le câble branché sur le gyropode
	local post = CF(0, 0.34, 5.1)
	m.lisse:pave(V(1.7, 0.3, 1.3), post * CF(0, 0.15, 0), C.fer, { arete = 0.08, uni = true })
	m.lisse:pave(V(1.4, 3.7, 1), post * CF(0, 2.1, 0), teal, { arete = 0.2, haut = { 0.88, 0.84 }, force = 0.4 })
	m.lisse:pave(V(1.02, 2.6, 0.12), post * CF(0, 2.3, -0.46), cream, { arete = 0.05, uni = true })
	m.lisse:pave(V(0.8, 1.05, 0.08), post * CF(0, 2.86, -0.52), C.encre, { arete = 0.03, uni = true })
	eclair(m, post * CF(0, 2.86, -0.56), 0.84, C.jaune)
	for i = 0, 2 do
		m.lisse:losange(V(0.17, 0.17, 0.12), post * CF((i - 1) * 0.28, 1.98, -0.54), choix({ C.feuille, C.feuille, C.jaune }, i), { uni = true })
	end
	m.lisse:tour({ { 0.62, 3.9 }, { 0.5, 4.14 }, { 0, 4.2 } }, post, cream, { pans = 8, uni = true })
	m.lisse:pave(V(0.3, 0.5, 0.4), post * CF(0.78, 1.7, -0.1), C.encre, { arete = 0.05, uni = true })
	m.lisse:tube({ post * V(0.86, 1.6, -0.1), post * V(1.5, 0.8, -0.4), V(1.5, 0.1, 3.2), V(0.9, 0.1, 2.4), V(0.5, 0.45, 1.5) }, 0.17, C.encre, { rayon = 0.5, segments = 3, pans = 5, uni = true })
	m.lisse:cylindre(0.5, 0.32, CF(0.48, 0.5, 1.35) * tourne(70, 0, 0), C.orange, 7, { uni = true })
	-- Étagère à casques sous son petit toit
	local shelf = CF(-4.4, 0.34, 8.4)
	for _, x in { -1.5, 1.5 } do
		m.bois:pave(V(0.24, 4.3, 0.24), shelf * CF(x, 2.15, 0), BOIS, { axe = 2, arete = 0.05, uni = true })
	end
	for i = 0, 1 do
		m.bois:pave(V(3.4, 0.16, 1.1), shelf * CF(0, 1.3 + i * 1.35, 0), choix(PLANCHES, i), { axe = 1, uni = true })
	end
	m.bois:pave(V(3.9, 0.2, 1.7), shelf * CF(0, 4.3, -0.1) * tourne(-10, 0, 0), teal, { arete = 0.06, uni = true })
	for i, tint in { C.rouge, C.jaune, C.bleu, cream } do
		Outillage.casque(m, shelf * CF(if i < 4 then (i - 2) * 1.02 else -0.6, if i < 4 then 2.73 else 1.38, 0) * tourne(0, i * 17 - 30, 0), tint)
	end
	-- Panneau de la station
	mat(m, CF(-7.4, 0, -3.4), 5.4, C.bleu, function(face)
		eclair(m, face, 1.3, C.jaune)
	end)
end

----------------------------------------------------------------------------------------------------
-- Vélo : abri de bois au toit de prairie, arceaux et pied de réparation

-- Arceau à vélo, le long de Z. at : au sol, au milieu
local function arceau(m: any, at: CFrame)
	m.lisse:tube({ at * V(0, 0, -1.3), at * V(0, 2.8, -1.3), at * V(0, 2.8, 1.3), at * V(0, 0, 1.3) }, 0.26, C.acier, { rayon = 0.9, segments = 3, pans = 7, uni = true, ouvert = true })
	for _, s in { -1, 1 } do
		m.lisse:tour({ { 0.34, 0 }, { 0.3, 0.1 }, { 0, 0.12 } }, at * CF(0, 0, s * 1.3), C.fer, { pans = 7, uni = true })
	end
	m.lisse:tube({ at * V(0, 1.4, -1.3), at * V(0, 1.4, 1.3) }, 0.16, C.acier, { pans = 5, uni = true, ouvert = true })
end

local function velo(m: any)
	trace(m, 2.4, -3.4, 8)
	-- Charpente : quatre poteaux, des pannes et des chevrons
	local pane = CF(0, 8.95, 3.2) * tourne(-9, 0, 0)
	local LONG = 13.6
	for _, x in { -5.7, 5.7 } do
		Batir.poteau(m, CF(x, 0, -2), 7.7, 0.72, C.bois, { jambes = { 90, -90 }, jambe = 1.4 })
		Batir.poteau(m, CF(x, 0, 8.4), 9.3, 0.72, C.bois, { jambes = { 90, -90 }, jambe = 1.4 })
	end
	m.bois:pave(V(13.2, 0.6, 0.5), CF(0, 7.95, -2), BOIS, { axe = 1, arete = 0.08, uni = true })
	m.bois:pave(V(13.2, 0.6, 0.5), CF(0, 9.55, 8.4), BOIS, { axe = 1, arete = 0.08, uni = true })
	for i = 0, 4 do
		m.bois:pave(V(0.36, 0.46, LONG - 0.4), pane * CF((i - 2) * 2.8, -0.5, 0), C.bois, { axe = 3, arete = 0.06, uni = true })
	end
	-- Le toit : un pré dans un cadre de planches
	local top = couvert(m)
	m.toit:pave(V(13.4, 0.34, LONG), pane * CF(0, -0.12, 0), C.boisClair, { uni = true })
	for _, s in { -1, 1 } do
		m.toit:pave(V(0.34, 0.95, LONG + 0.3), pane * CF(s * 6.7, 0.12, 0), C.bois, { axe = 3, arete = 0.07, uni = true })
		m.toit:pave(V(13.7, 0.95, 0.34), pane * CF(0, 0.12, s * LONG / 2), C.bois, { axe = 1, arete = 0.07, uni = true })
	end
	m.toit:pave(V(13.1, 0.5, LONG - 0.3), pane * CF(0, 0.28, 0), C.herbe, { uni = true })
	for i = 0, 43 do
		local x, z = ((i * 0.7549 % 1) - 0.5) * 12.4, ((i * 0.5698 % 1) - 0.5) * (LONG - 1.2)
		local size = 0.75 + (i % 4) * 0.2
		m.toit:losange(V(size, size * 0.7, size), pane * CF(x, 0.56, z) * tourne(0, i * 40, 0), choix({ C.feuille, clair(C.herbe, 0.12), sombre(C.feuille, 0.1), C.herbe }, i), { uni = true })
	end
	Jardins.semer(m.toit, 20, function(i: number): Vector3
		return pane * V(((i * 0.7549 + 0.3) % 1 - 0.5) * 11.8, 0.5, ((i * 0.5698 + 0.6) % 1 - 0.5) * (LONG - 1.8))
	end, 4)
	-- Fond en lattes : roues de rechange, outils et casques
	for i = 0, 7 do
		m.toit:pave(V(11.2, 0.52, 0.2), CF(0, 1.5 + i * 0.86, 8.55), choix(PLANCHES, i * 3), { axe = 1, arete = 0.05, uni = true })
	end
	for i, s in { -1, 1 } do
		local hub = CF(s * 3.9, 5.7, 8.22)
		local couche = m.toit
		couche:tour({ { 1.3, -0.12 }, { 1.45, 0 }, { 1.3, 0.12 }, { 1.15, 0 } }, hub * DEVANT, Roues.GOMME, { pans = 14, boucle = true, uni = true })
		couche:tour({ { 1.15, -0.08 }, { 1.15, 0.08 }, { 1.02, 0.08 }, { 1.02, -0.08 } }, hub * DEVANT, CHROME, { pans = 14, boucle = true, uni = true })
		for k = 0, 7 do
			couche:pave(V(0.06, 1.05, 0.06), hub * tourne(0, 0, k * 45 + i * 10) * CF(0, 0.55, 0), C.acier, { uni = true })
		end
		couche:tour({ { 0.2, -0.16 }, { 0.2, 0.16 }, { 0, 0.18 } }, hub * DEVANT, C.acier, { pans = 7, uni = true })
	end
	Outillage.panneau(top, CF(0, 5.3, 8.34))
	-- Arceaux de chaque côté, la place du vélo au milieu
	for _, x in { -4.3, -3, 3, 4.3 } do
		arceau(m, CF(x, 0, 5.4))
	end
	-- Pied de réparation et sa pompe
	local foot = CF(7.5, 0, 0.4)
	m.lisse:tour({ { 0.8, 0 }, { 0.7, 0.24 }, { 0.3, 0.36 } }, foot, C.fer, { pans = 8, uni = true })
	m.lisse:pave(V(0.62, 4.6, 0.5), foot * CF(0, 2.5, 0), C.rouge, { arete = 0.1, uni = true })
	m.lisse:pave(V(0.44, 1.5, 0.1), foot * CF(0, 3.2, -0.26), C.creme, { arete = 0.03, uni = true })
	Outillage.cle(m, foot * CF(0, 3.2, -0.36), 0.72)
	m.lisse:tube({ foot * V(0, 4.7, 0), foot * V(0, 5.1, -0.2), foot * V(0, 5.1, -1.3) }, 0.26, C.rouge, { rayon = 0.3, segments = 2, pans = 6, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.12, 0.5, 0.5), foot * CF(s * 0.16, 4.86, -1.36), C.encre, { arete = 0.04, uni = true })
	end
	for i, tint in { C.jaune, C.bleu, C.orange } do
		local x = (i - 2) * 0.2
		m.lisse:tube({ foot * V(x, 2.2, -0.26), foot * V(x * 1.6, 1.6, -0.6), foot * V(x * 1.4, 1.1, -0.42) }, 0.05, C.fer, { pans = 3, uni = true, ouvert = true })
		m.lisse:pave(V(0.13, 0.5, 0.13), foot * CF(x * 1.4, 0.9, -0.42), tint, { uni = true })
	end
	local pump = CF(7.6, 0, 2.3)
	m.lisse:pave(V(1, 0.14, 0.5), pump * CF(0, 0.07, 0), C.fer, { arete = 0.04, uni = true })
	m.lisse:cylindre(2, 0.34, pump * CF(0, 1.1, 0), C.bleu, 8, { uni = true })
	m.lisse:cylindre(0.7, 0.12, pump * CF(0, 2.4, 0), C.acier, 5, { uni = true })
	m.lisse:tube({ pump * V(-0.6, 2.75, 0), pump * V(0.6, 2.75, 0) }, 0.2, C.encre, { pans = 5, uni = true })
	m.lisse:tube({ pump * V(0.16, 0.3, 0), pump * V(0.8, 0.4, -0.3), pump * V(0.7, 1.6, -0.3), pump * V(0.24, 1.7, -0.1) }, 0.1, C.encre, { rayon = 0.3, segments = 2, pans = 4, uni = true })
	-- Panier d'osier garni, au pied d'un poteau, et bacs fleuris des poteaux
	for _, s in { -1, 1 } do
		Batir.jardiniere(m, CF(s * 5.7, 3.4, -2.36), 2.2, if s > 0 then 2 else 4)
	end
	mat(m, CF(-7.4, 0, -3.4), 5.4, C.sapin, function(face)
		for _, s in { -1, 1 } do
			m.lisse:tour({ { 0.4, 0 }, { 0.28, 0.02 } }, face * CF(s * 0.44, -0.18, 0) * DEVANT, C.creme, { pans = 12, ouvert = true, uni = true })
		end
		for _, bar in { { -0.44, -0.18, -0.16, 0.3 }, { -0.16, 0.3, 0.3, 0.3 }, { 0.3, 0.3, 0.44, -0.18 }, { -0.16, 0.3, 0.02, -0.18 }, { 0.02, -0.18, 0.3, 0.3 }, { 0.3, 0.3, 0.22, 0.52 }, { 0.22, 0.52, 0.46, 0.56 } } do
			m.lisse:tube({ face * V(bar[1], bar[2], -0.02), face * V(bar[3], bar[4], -0.02) }, 0.09, C.creme, { pans = 4, uni = true })
		end
	end)
end

----------------------------------------------------------------------------------------------------
-- Triporteur : un étal de marché, toile rayée et cagettes pleines

local function triporteur(m: any)
	trace(m, 4.6, -4.6, 7)
	local WIDE, FRONT, BACK, TOP = 6.6, -3.2, 9.6, 7.3
	for _, s in { -1, 1 } do
		Batir.poteau(m, CF(s * WIDE, 0, FRONT), TOP + 0.3, 0.6, C.sapin, { jambes = { 90 * -s }, jambe = 1.2 })
		Batir.poteau(m, CF(s * WIDE, 0, BACK), TOP + 0.3, 0.6, C.sapin, { jambes = { 90 * -s }, jambe = 1.2 })
		m.bois:pave(V(0.42, 0.46, BACK - FRONT + 1), CF(s * WIDE, TOP + 0.2, (FRONT + BACK) / 2), C.boisClair, { axe = 3, arete = 0.07, uni = true })
	end
	m.bois:pave(V(WIDE * 2 + 0.8, 0.5, 0.42), CF(0, TOP + 0.24, FRONT), C.boisClair, { axe = 1, arete = 0.07, uni = true })
	m.bois:pave(V(WIDE * 2 + 0.8, 0.5, 0.42), CF(0, TOP + 0.24, BACK), C.boisClair, { axe = 1, arete = 0.07, uni = true })
	-- La toile : deux pans bombés à grandes rayures, un feston devant et derrière
	local middle, ridge = (FRONT + BACK) / 2, 11.2
	local bands, half = 9, WIDE + 0.9
	local wide = half * 2 / bands
	local reach = (BACK - FRONT) / 2 + 1.4
	local path = { { 0, ridge }, { reach * 0.36, ridge - 1.1 }, { reach * 0.72, ridge - 2.55 }, { reach, TOP + 0.1 } }
	for i = 0, bands - 1 do
		local tint = if i % 2 == 0 then C.sapin else C.creme
		local x0, x1 = -half + i * wide, -half + (i + 1) * wide
		for _, s in { -1, 1 } do
			for k = 1, #path - 1 do
				local a, b = path[k], path[k + 1]
				local za, zb = middle + s * a[1], middle + s * b[1]
				local out = V(0, b[1] - a[1], s * (a[2] - b[2]))
				local shade = Batir.nuance(tint, 0.94 + k * 0.03)
				m.toit:face({ V(x0, a[2], za), V(x1, a[2], za), V(x1, b[2], zb), V(x0, b[2], zb) }, out, shade)
				m.toit:face({ V(x0, a[2] - 0.12, za), V(x1, a[2] - 0.12, za), V(x1, b[2] - 0.12, zb), V(x0, b[2] - 0.12, zb) }, -out, Batir.nuance(tint, 0.72))
			end
			m.toit:contour({ P(x0, 0.02), P(x0, -0.5), P(x0 + wide * 0.24, -0.92), P(x1 - wide * 0.24, -0.92), P(x1, -0.5), P(x1, 0.02) }, 0.14, CF(0, TOP + 0.12, middle + s * reach), Batir.nuance(tint, 0.95), { uni = true })
		end
	end
	-- Pignons de toile, une boule dorée à chaque bout du faîte
	for _, s in { -1, 1 } do
		m.toit:boule(V(0.66, 0.66, 0.66), CF(s * half, ridge + 0.26, middle), LAITON, "boule", { finesse = 0 })
		local points = {}
		for k = #path, 1, -1 do
			table.insert(points, V(s * (half - 0.05), path[k][2] - 0.06, middle - path[k][1]))
		end
		for k = 2, #path do
			table.insert(points, V(s * (half - 0.05), path[k][2] - 0.06, middle + path[k][1]))
		end
		m.toit:face(points, V(s, 0, 0), C.creme)
		local inner = {}
		for k, point in points do
			inner[k] = point - V(s * 0.1, 0, 0)
		end
		m.toit:face(inner, V(-s, 0, 0), Batir.nuance(C.creme, 0.75))
	end
	-- Gradins du fond, garnis comme au marché
	for row = 0, 2 do
		local y, z = 0.9 + row * 1.15, 7.4 + row * 0.95
		m.bois:pave(V(11.4, 0.2, 1.5), CF(0, y, z), C.boisClair, { axe = 1, arete = 0.05, uni = true })
		m.bois:pave(V(11.4, 0.36, 0.16), CF(0, y - 0.1, z - 0.76), C.sapin, { axe = 1, arete = 0.04, uni = true })
		for _, x in { -5.5, 0, 5.5 } do
			m.bois:pave(V(0.3, y, 0.3), CF(x, y / 2, z - 0.4), BOIS, { axe = 2, uni = true })
		end
		for i = 0, 3 do
			local goods = choix({ { C.rouge }, { C.orange, "carotte" }, { C.feuille, "chou" }, { C.jaune }, { C.creme }, { C.brique, "pain" }, { C.violet } }, i * 2 + row * 3)
			Etals.cagette(m, CF((i - 1.5) * 2.75, y + 0.1, z) * tourne(-10, 0, 0), 2.4, 1.3, goods[1] :: Color3, goods[2] :: string?)
		end
	end
	-- Table à balance, sacs de grain, ardoise et bidons de lait
	local side = CF(7.6, 0, 2.6)
	m.bois:pave(V(1.7, 0.2, 3.4), side * CF(0, 2.6, 0), C.boisClair, { axe = 3, arete = 0.05, uni = true })
	for _, x in { -0.65, 0.65 } do
		for _, z in { -1.45, 1.45 } do
			m.bois:pave(V(0.24, 2.5, 0.24), side * CF(x, 1.25, z), BOIS, { axe = 2, uni = true })
		end
	end
	m.lisse:pave(V(1.2, 0.5, 1.2), side * CF(0, 2.95, -0.7), C.sapin, { arete = 0.09, uni = true })
	m.lisse:tour({ { 0.7, 0 }, { 0.64, 0.24, C.creme }, { 0, 0.26 } }, side * CF(0, 3.75, -0.95) * DEVANT, C.sapin, { pans = 12, uni = true })
	m.lisse:pave(V(0.06, 0.5, 0.05), side * CF(0, 3.75, -1.24) * tourne(0, 0, 30) * CF(0, 0.2, 0), C.rouge, { uni = true })
	m.lisse:tour({ { 0.2, 3.2 }, { 0.8, 3.35 }, { 0.74, 3.35 }, { 0.2, 3.26 } }, side * CF(0, 0, 0.7), CHROME, { pans = 9, uni = true, ouvert = true })
	for i = 0, 2 do
		m.lisse:boule(V(0.5, 0.48, 0.5), side * CF((i - 1) * 0.36, 3.5, 0.7 + (i % 2) * 0.26), choix({ C.rouge, C.orange, C.rouge }, i), "boule", { finesse = 0 })
	end
	m.lisse:tube({ side * V(0, 2.7, 0.7), side * V(0, 3.24, 0.7) }, 0.16, CHROME, { pans = 5, uni = true })
	Etals.sac(m, side * CF(0.1, 0, 3.1), 1.05, C.ble, C.rouge)
	Etals.sac(m, side * CF(-0.4, 0, 4.9), 0.9, C.paille, C.bleu)
	for i, spot in { { -7.6, 2.2 }, { -7.9, 3.9 } } do
		m.lisse:tour({ { 0.62, 0 }, { 0.66, 0.1 }, { 0.66, 1.5 }, { 0.38, 2 }, { 0.38, 2.26 }, { 0.5, 2.3 }, { 0.5, 2.46 }, { 0, 2.52 } }, CF(spot[1], 0, spot[2]) * tourne(0, i * 24, 0), clair(C.acier, 0.18), { pans = 9, uni = true })
		m.lisse:tube({ V(spot[1] - 0.7, 1.3, spot[2]), V(spot[1] - 0.95, 1.7, spot[2]), V(spot[1] - 0.5, 2, spot[2]) }, 0.12, C.fer, { pans = 4, uni = true })
	end
	Etals.ardoise(m, CF(-7.4, 0, -3.8) * tourne(0, -8, 0), C.jaune)
end

----------------------------------------------------------------------------------------------------
-- Quad : une cabane de rondins, comme au départ d'une piste

-- Rondin d'un bout à l'autre, le bois clair de la coupe aux deux bouts
local function rondin(m: any, from: Vector3, to: Vector3, thick: number, seed: number)
	m.bois:tube({ from, to }, thick, sombre(C.tronc, (seed % 3) * 0.06), { pans = 8, uni = true, ouvert = true })
	for i, ends in { { from, to }, { to, from } } do
		local out = (ends[1] - ends[2]).Unit
		local at = CFrame.lookAt(ends[1], ends[1] + out, if math.abs(out.Y) > 0.9 then Vector3.xAxis else UP) * DEVANT
		m.bois:tour({ { thick * 0.5, -0.02 }, { thick * 0.44, 0.02, C.boisClair }, { thick * 0.26, 0.03, C.bois }, { thick * 0.2, 0.03, C.boisClair }, { 0, 0.04 } }, at, C.tronc, { pans = 8, uni = true, ouvert = true })
	end
end

local function quad(m: any)
	trace(m, 4, -4.8, 7.4, C.jaune)
	local WIDE, FRONT, BACK, EAVE, RIDGE = 6, -3.4, 9.6, 8.5, 13.4
	-- Traces de boue
	for i, spot in { { 0.6, -6.4, 1.5 }, { -1.3, -3.2, 1 }, { 1.7, 5.4, 1.2 }, { -2.2, 1.6, 0.8 } } do
		local ring = {}
		for k = 0, 8 do
			local a = k / 9 * math.pi * 2
			local r = spot[3] * (0.78 + ((k * 5 + i * 3) % 4) * 0.13)
			ring[k + 1] = V(spot[1] + math.cos(a) * r * 1.3, 0.016, spot[2] + math.sin(a) * r)
		end
		m.lisse:face(ring, UP, C.chemin:Lerp(C.pierre, 0.35))
	end
	-- Ossature de rondins
	for _, s in { -1, 1 } do
		for i, z in { FRONT, BACK } do
			rondin(m, V(s * WIDE, 0, z), V(s * WIDE, EAVE, z), 1.05, i + s)
			rondin(m, V(s * WIDE, EAVE - 2.3, z), V(s * (WIDE - 2.1), EAVE - 0.1, z), 0.5, i)
			m.lisse:tour({ { 0.95, 0 }, { 0.86, 0.4 }, { 0.5, 0.52 } }, CF(s * WIDE, 0, z), choix(PIERRES, i + s), { pans = 7, uni = true, ouvert = true })
		end
		rondin(m, V(s * WIDE, EAVE + 0.35, FRONT - 1.8), V(s * WIDE, EAVE + 0.35, BACK + 1.4), 0.9, 2)
	end
	for i, z in { FRONT, BACK } do
		rondin(m, V(-WIDE - 1.5, EAVE + 1, z), V(WIDE + 1.5, EAVE + 1, z), 0.85, i)
		rondin(m, V(0, EAVE + 1.2, z), V(0, RIDGE - 0.6, z), 0.6, i + 1)
	end
	rondin(m, V(0, RIDGE - 0.3, FRONT - 2.4), V(0, RIDGE - 0.3, BACK + 1.8), 0.75, 1)
	-- Arbalétriers croisés de la façade
	for _, s in { -1, 1 } do
		rondin(m, V(s * (WIDE + 1.9), EAVE - 0.5, FRONT - 1.7), V(-s * 1.1, RIDGE + 1, FRONT - 1.7), 0.55, 1 + s)
	end
	-- Toit de bardeaux moussus
	local LONG = BACK - FRONT + 4
	local roof = CF(0, EAVE - 0.35, (FRONT + BACK) / 2 - 0.2) * tourne(0, 90, 0)
	Batir.toit(couvert(m), LONG, { { 0, RIDGE - EAVE + 0.55 }, { WIDE + 2, 0 } }, roof, C.toit:Lerp(C.sapin, 0.22), { large = 1.5, rangs = 6, rives = BOIS, rive = 0.5, faite = BOIS, irregulier = 0.3 })
	local slope = (RIDGE - EAVE + 0.55) / (WIDE + 2)
	-- Coussins de mousse, par grappes
	for i = 0, 27 do
		local clump = i // 4
		local s = if clump % 2 == 0 then 1 else -1
		local x = (0.14 + ((clump * 0.5698 + 0.2) % 1) * 0.76) * (WIDE + 2) + (i % 2) * 0.62
		local z = ((clump * 0.7549 + 0.1) % 1 - 0.5) * (LONG - 3.4) + (i % 4 // 2) * 0.8 + (i % 2) * 0.3
		local size = 1.5 - (i % 4) * 0.22
		m.toit:boule(V(size, 0.5, size * 0.9), CF(s * x, EAVE - 0.1 + (WIDE + 2 - x) * slope, (FRONT + BACK) / 2 - 0.2 + z) * tourne(0, 0, -s * math.deg(math.atan(slope))), choix({ C.feuille, C.sapin:Lerp(C.feuille, 0.5), C.herbe }, clump), "feuillage", { graine = i, finesse = 0 })
	end
	-- Mur du fond : rondins empilés, hauts comme un homme
	for i = 0, 5 do
		rondin(m, V(-WIDE - 0.7, 0.5 + i * 0.84, BACK + (i % 2) * 0.06), V(WIDE + 0.7, 0.5 + i * 0.84, BACK + (i % 2) * 0.06), 0.86, i)
	end
	-- Pneus à crampons, bidons d'essence sur leur étagère
	Outillage.pile(m, CF(-7.7, 0, 2.6), 4, 1.15)
	Outillage.pneu(m, CF(-6.6, 1.2, -0.4) * tourne(0, 0, 74), 1.15)
	local shelf = CF(7.8, 0, 6)
	for _, z in { -1.6, 1.6 } do
		m.bois:pave(V(1.4, 3.6, 0.22), shelf * CF(0, 1.8, z), BOIS, { uni = true })
	end
	for i = 0, 1 do
		m.bois:pave(V(1.4, 0.18, 3.2), shelf * CF(0, 0.5 + i * 1.95, 0), C.boisClair, { axe = 3, uni = true })
		for k = 0, 2 do
			Outillage.jerrican(m, shelf * CF(-0.1, 0.6 + i * 1.95, (k - 1) * 0.95) * tourne(0, 90, 0), choix({ C.rouge, C.sapin, C.rouge, C.jaune }, i + k))
		end
	end
	-- Coin de lavage : tonneau, pompe à bras, tuyau enroulé
	local wash = CF(7.7, 0, -0.6)
	m.bois:tour({ { 0.95, 0 }, { 1.16, 0.9 }, { 1.16, 1.5 }, { 1, 2.3 }, { 0.86, 2.3 }, { 0.84, 1.95 } }, wash, C.bois, { pans = 10, ouvert = true })
	for _, y in { 0.4, 1.95 } do
		m.lisse:tour({ { 1.1, y - 0.1 }, { 1.12, y + 0.1 } }, wash, C.fer, { pans = 10, ouvert = true, uni = true })
	end
	m.lisse:tour({ { 0.86, 1.96 }, { 0, 1.97 } }, wash, C.eau, { pans = 10, ouvert = true, uni = true })
	m.lisse:pave(V(0.4, 2.6, 0.4), wash * CF(0.7, 3.2, 0.5), C.rouge, { arete = 0.08, uni = true })
	m.lisse:tube({ wash * V(0.7, 4.2, 0.4), wash * V(0.3, 4.3, -0.2), wash * V(0.1, 3.5, -0.3) }, 0.26, C.rouge, { rayon = 0.3, segments = 2, pans = 6, uni = true })
	m.lisse:tube({ wash * V(0.7, 4.4, 0.7), wash * V(0.9, 5.2, 1.1), wash * V(0.8, 4.6, 1.7) }, 0.18, C.fer, { pans = 5, uni = true })
	for i = 0, 2 do
		m.lisse:anneau(0.82 - i * 0.1, 0.17, CF(WIDE + 0.62, 5 + i * 0.05, FRONT) * tourne(0, 0, 90), choix({ C.feuille, sombre(C.feuille, 0.12) }, i), 12, 5, { uni = true })
	end
	-- Bûches et leur billot
	for row = 0, 3 do
		for i = 0, 3 - row do
			rondin(m, V(-8.8, 0.36 + row * 0.62, 5.6 + i * 0.72 + row * 0.36), V(-6.9, 0.36 + row * 0.62, 5.6 + i * 0.72 + row * 0.36), 0.7, i + row)
		end
	end
	-- Poteau de piste
	local post = CF(-7.9, 0, -4.4)
	m.bois:pave(V(0.5, 5.6, 0.5), post * CF(0, 2.8, 0), C.bois, { axe = 2, arete = 0.1, uni = true })
	for i, arrow in { { 4.9, 1, C.orange, -8 }, { 3.8, -1, C.jaune, 6 } } do
		local s = arrow[2] :: number
		m.lisse:contour({ P(-1.2 * s, -0.4), P(0.9 * s, -0.4), P(1.5 * s, 0), P(0.9 * s, 0.4), P(-1.2 * s, 0.4) }, 0.16, post * CF(0, arrow[1] :: number, -0.34) * tourne(0, arrow[4] :: number, i * 3 - 5), arrow[3] :: Color3, { arete = 0.05, uni = true })
		for k = -1, 1 do
			local at = post * CF(0, arrow[1] :: number, -0.45) * tourne(0, arrow[4] :: number, i * 3 - 5)
			m.lisse:contour({ P(-0.14, -0.2), P(0.14, 0), P(-0.14, 0.2), P(0, 0.2), P(0.28, 0), P(0, -0.2) }, 0.05, at * CF(k * 0.5, 0, 0) * tourne(0, if s > 0 then 0 else 180, 0), C.creme, { uni = true })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Tracteur : petite grange à foin, fenil et palan au-dessus de la porte

-- Rectangle de planches encadré, barré d'une croix. cf : au pied, au milieu, face vers -Z
local function vantail(m: any, cf: CFrame, width: number, height: number, color: Color3)
	Batir.planches(m.bois, width, height, cf, color, { large = 0.9 })
	local w, h = width / 2 - 0.2, height - 0.25
	local front = cf * CF(0, 0, -0.14)
	for _, bar in { { -w, 0.25, w, 0.25 }, { -w, h, w, h }, { -w, h / 2, w, h / 2 }, { -w, 0.2, -w, h }, { w, 0.2, w, h }, { -w, 0.3, w, h / 2 }, { w, 0.3, -w, h / 2 }, { -w, h / 2, w, h }, { w, h / 2, -w, h } } do
		Batir.poutre(m, { bar[1], bar[2] }, { bar[3], bar[4] }, 0.3, front, C.creme, 0.2)
	end
end

local function tracteur(m: any)
	trace(m, 4.7, -4.4, 14)
	local WIDE, FRONT, BACK, WALL = 6.3, -4.6, 15.4, 9.6
	local red, long, middle = C.rouge:Lerp(C.brique, 0.2), BACK - FRONT, (FRONT + BACK) / 2
	local top = couvert(m)
	local frame = CF(0, 0, middle) * tourne(0, 90, 0)
	local profil = { { 0, 5.6 }, { 4.3, 3.9 }, { 7.5, -0.5 } }
	local under = Batir.sousToit(profil)
	-- Pierres au pied ; murs de planches rouges, dehors et dedans, poteaux et croix crème
	for f, face in Batir.faces(long, WIDE * 2, frame) do
		local cf, width = face[1] :: CFrame, face[2] :: number
		if f == 2 then
			continue -- la porte
		end
		local n = math.round(width / 2)
		for i = 0, n - 1 do
			m.lisse:carreau(V(width / n - 0.05, 0.95 - (i % 3) * 0.05, 0.5), cf * CF(-width / 2 + (i + 0.5) * width / n, 0.48, 0), choix(PIERRES, i * 3 + f), { arete = 0.12, cotes = true, uni = true })
		end
		if f == 4 then
			-- Pignon du fond, jusque sous le toit
			Batir.planches(m.toit, width, 0, cf, red, { haut = function(x: number): number
				return WALL + under(x)
			end, large = 1.3, force = 0.3 })
			m.toit:pave(V(width, WALL, 0.2), cf * CF(0, WALL / 2, 0.36), sombre(red, 0.25), { uni = true })
		else
			Batir.planches(m.toit, width, WALL, cf, red, { large = 1.4, force = 0.4 })
			m.toit:pave(V(width, WALL, 0.2), cf * CF(0, WALL / 2, 0.36), sombre(red, 0.25), { uni = true })
			local bay = width / 3
			for i = 0, 2 do
				local x = -width / 2 + (i + 0.5) * bay
				Batir.poutre(top, { x - bay / 2 + 0.3, 1.2 }, { x + bay / 2 - 0.3, 5 }, 0.4, cf * CF(0, 0, -0.12), C.creme, 0.22)
				Batir.poutre(top, { x + bay / 2 - 0.3, 1.2 }, { x - bay / 2 + 0.3, 5 }, 0.4, cf * CF(0, 0, -0.12), C.creme, 0.22)
			end
			for _, y in { 1.15, 5.15 } do
				Batir.poutre(top, { -width / 2, y }, { width / 2, y }, 0.42, cf * CF(0, 0, -0.14), C.creme, 0.24)
			end
			for i = 0, 3 do
				m.toit:pave(V(0.5, WALL - 0.9, 0.4), cf * CF(-width / 2 + i * bay, WALL / 2 + 0.45, -0.1), C.creme, { axe = 2, arete = 0.07, uni = true })
			end
		end
	end
	-- Façade : le portail, ses jambages, le fenil au-dessus
	local door, lintel = 5.1, 10.3
	local gable = CF(0, 0, FRONT)
	Batir.planches(m.toit, WIDE * 2, 0, gable, red, { y = lintel, haut = function(x: number): number
		return WALL + under(x) - lintel
	end, large = 1.05, force = 0.3 })
	for _, s in { -1, 1 } do
		m.toit:pave(V(WIDE - door, lintel, 0.3), gable * CF(s * (WIDE + door) / 2, lintel / 2, 0.12), red, { uni = true })
		m.lisse:pave(V(0.95, 1.6, 0.95), gable * CF(s * door, 0.8, 0), choix(PIERRES, s + 1), { arete = 0.12, uni = true })
		m.bois:pave(V(0.7, lintel - 1.4, 0.7), gable * CF(s * door, 1.4 + (lintel - 1.4) / 2, -0.05), C.creme, { axe = 2, arete = 0.1, uni = true })
		Batir.poutre(m, { s * door, lintel - 2 }, { s * (door - 2), lintel + 0.05 }, 0.5, gable * CF(0, 0, -0.05), C.creme, 0.6)
		vantail(m, CF(s * (WIDE + 1.35), 0.15, FRONT - 0.42), 2.5, lintel - 0.5, red)
	end
	m.bois:pave(V(WIDE * 2 + 0.7, 0.75, 0.7), gable * CF(0, lintel + 0.3, -0.05), C.creme, { axe = 1, arete = 0.1, uni = true })
	-- Fenil : une ouverture sombre pleine de foin
	m.toit:pave(V(4, 2.9, 0.12), gable * CF(0, lintel + 2.15, -0.1), C.encre, { uni = true })
	for i, spot in { { -0.95, 0.52, 1.9 }, { 0.95, 0.5, 1.9 }, { 0.1, 1.42, 2.1 } } do
		m.toit:pave(V(spot[3], 0.92, 0.8), gable * CF(spot[1], lintel + 0.85 + spot[2], -0.25) * tourne(0, i * 5 - 9, 0), choix({ C.paille, clair(C.paille, 0.12), sombre(C.paille, 0.08) }, i), { arete = 0.14, uni = true })
	end
	for _, s in { -1, 1 } do
		m.toit:pave(V(0.42, 3.3, 0.4), gable * CF(s * 2.1, lintel + 2.2, -0.16), C.creme, { axe = 2, arete = 0.06, uni = true })
	end
	m.toit:pave(V(4.7, 0.42, 0.44), gable * CF(0, lintel + 3.75, -0.16), C.creme, { axe = 1, arete = 0.06, uni = true })
	-- Toit à deux pentes, brun, et sa girouette
	Batir.toit(top, long + 2.2, profil, CF(0, WALL, middle - 0.2) * tourne(0, 90, 0), clair(C.toit, 0.06), { large = 1.7, rangs = 3, rive = 0.6 })
	-- Palan : poutre, poulie, corde et une botte qui monte au fenil
	m.toit:pave(V(0.6, 0.6, 3.4), CF(0, WALL + 5, FRONT - 2.2), BOIS, { axe = 3, arete = 0.08, uni = true })
	m.toit:tour({ { 0.44, -0.14 }, { 0.36, 0 }, { 0.44, 0.14 } }, CF(0, WALL + 4.35, FRONT - 3.2) * COUCHE, C.fer, { pans = 9, uni = true })
	m.toit:tube({ V(0, WALL + 4.4, FRONT - 3.6), V(0, WALL + 3.1, FRONT - 3.6) }, 0.12, C.paille, { pans = 4, uni = true, ouvert = true })
	m.toit:pave(V(2, 1.15, 1.2), CF(0, WALL + 2.2, FRONT - 3.6) * tourne(0, 14, 3), C.paille, { arete = 0.16, uni = true })
	for _, x in { -0.5, 0.5 } do
		m.toit:pave(V(0.12, 1.2, 1.26), CF(0, WALL + 2.2, FRONT - 3.6) * tourne(0, 14, 3) * CF(x, 0, 0), C.boisSombre, { uni = true })
		m.toit:tube({ V(0, WALL + 3.1, FRONT - 3.6), CF(0, WALL + 2.2, FRONT - 3.6) * tourne(0, 14, 3) * V(x, 0.6, 0) }, 0.1, C.paille, { pans = 3, uni = true, ouvert = true })
	end
	local vane = CF(0, WALL + 5.9, middle + 3)
	m.toit:tube({ vane.Position, vane * V(0, 2.6, 0) }, 0.14, C.fer, { pans = 5, uni = true })
	m.toit:tube({ vane * V(-1, 1.2, 0), vane * V(1, 1.2, 0) }, 0.1, C.fer, { pans = 4, uni = true })
	m.toit:contour({ P(-1.1, 0.5), P(-0.6, 0.35), P(-0.1, 0), P(0.4, 0), P(0.7, 0.45), P(0.72, 1), P(1, 1.02), P(0.76, 1.22), P(0.62, 1.42), P(0.36, 1.24), P(0.2, 0.75), P(-0.2, 0.72), P(-0.55, 1.15), P(-1, 1.1) }, 0.12, vane * CF(0, 1.85, 0) * tourne(0, 28, 0), LAITON, { uni = true })
	-- Dedans : paille au sol, bottes au fond, outils au mur
	for i = 0, 39 do
		local at = V(((i * 0.7549 % 1) - 0.5) * 11.4, 0.022, FRONT + 0.4 + (i * 0.5698 % 1) * (long - 1.4))
		local along = tourne(0, i * 53, 0) * V(0.5, 0, 0)
		local across = tourne(0, i * 53, 0) * V(0, 0, 0.055)
		m.lisse:face({ at - along - across, at - along + across, at + along + across, at + along - across }, UP, choix({ C.paille, clair(C.paille, 0.15), sombre(C.paille, 0.12) }, i))
	end
	for _, tool in { { -1.6, "fourche" }, { 0.2, "pelle" }, { 2, "rateau" } } do
		local at = CF(WIDE - 0.42, 0, 2.4 + (tool[1] :: number)) * tourne(0, 90, 0)
		m.toit:cylindre(5, 0.17, at * CF(0, 3.7, 0), C.boisClair, 5, { uni = true })
		if tool[2] == "fourche" then
			for k = -1, 1 do
				m.toit:tube({ at * V(0, 6.1, 0), at * V(k * 0.4, 6.4, 0), at * V(k * 0.4, 7.4, 0) }, 0.1, C.acier, { pans = 4, uni = true })
			end
		elseif tool[2] == "pelle" then
			m.toit:contour({ P(-0.42, 0), P(0.42, 0), P(0.42, 0.8), P(0, 1.2), P(-0.42, 0.8) }, 0.1, at * CF(0, 6.1, 0), C.acier, { uni = true })
		else
			m.toit:pave(V(1.4, 0.14, 0.14), at * CF(0, 6.2, 0), C.boisClair, { uni = true })
			for k = 0, 5 do
				m.toit:pave(V(0.08, 0.42, 0.08), at * CF(-0.6 + k * 0.24, 6.45, 0), C.bois, { uni = true })
			end
		end
	end
	-- Cuve à gazole sur son bâti, dehors
	local tank = CF(7.85, 0, 7.2)
	for _, z in { -1.3, 1.3 } do
		for _, x in { -0.62, 0.62 } do
			m.lisse:tube({ tank * V(x * 1.3, 0, z), tank * V(x, 3.3, z) }, 0.22, C.fer, { pans = 5, uni = true })
		end
		m.lisse:tube({ tank * V(-0.75, 0.9, z), tank * V(0.7, 2.6, z) }, 0.13, C.fer, { pans = 4, uni = true })
		m.lisse:cylindre(0.3, 1.98, tank * CF(0, 4, z * 0.86) * tourne(90, 0, 0), C.creme, 10, { uni = true })
	end
	m.lisse:tour({ { 0.5, -2.1 }, { 0.92, -1.75 }, { 0.92, 1.75 }, { 0.5, 2.1 } }, tank * CF(0, 4, 0) * tourne(90, 0, 0), C.rouge, { pans = 10, uni = true })
	m.lisse:cylindre(0.3, 0.44, tank * CF(0, 5, -0.6), C.fer, 7, { uni = true })
	m.lisse:tube({ tank * V(0.1, 3.4, -2.1), tank * V(0.1, 2.2, -2.5), tank * V(-0.2, 1, -2.3), tank * V(-0.1, 2.1, -1.9) }, 0.16, C.encre, { rayon = 0.4, segments = 3, pans = 5, uni = true })
end

----------------------------------------------------------------------------------------------------
-- Pick-up : station-service des années cinquante, damier et grand auvent arrondi

-- Rectangle aux coins arrondis, à plat : largeur, profondeur, rayon
local function arrondi(width: number, depth: number, radius: number, steps: number): { Vector2 }
	local points = {}
	for i, corner in { { 1, 1, 0 }, { -1, 1, 90 }, { -1, -1, 180 }, { 1, -1, 270 } } do
		for k = 0, steps do
			local a = math.rad(corner[3] + k * 90 / steps)
			table.insert(points, P(corner[1] * (width / 2 - radius) + math.cos(a) * radius, corner[2] * (depth / 2 - radius) + math.sin(a) * radius))
		end
	end
	return points
end

local function pickup(m: any)
	local blue, cream = C.bleu, C.creme
	-- Damier
	for i = 0, 7 do
		for j = 0, 15 do
			local x, z = -5.6 + i * 1.4, -5.6 + j * 1.25
			plat(m.lisse, x, x + 1.4, z, z + 1.25, 0.02, if (i + j) % 2 == 0 then cream else C.goudron:Lerp(C.encre, 0.35))
		end
	end
	for _, s in { -1, 1 } do
		plat(m.lisse, math.min(s * 5.6, s * 5.95), math.max(s * 5.6, s * 5.95), -5.6, 14.4, 0.024, blue)
	end
	plat(m.lisse, -5.95, 5.95, -5.95, -5.6, 0.024, blue)
	-- Auvent : une grande dalle arrondie, filet bleu, caissons lumineux dessous
	local up = CF(0, 10.9, 2.2) * tourne(90, 0, 0)
	for i, layer in { { 0.42, 15.6, 17.4, cream }, { 0, 15.2, 17, blue }, { -0.42, 15.6, 17.4, cream } } do
		m.toit:contour(arrondi(layer[2] :: number, layer[3] :: number, 3.6, 5), if i == 2 then 0.44 else 0.42, up * CF(0, 0, -(layer[1] :: number)), layer[4] :: Color3, { arete = if i == 2 then 0 else 0.1, uni = true })
	end
	for i = 0, 2 do
		for _, s in { -1, 1 } do
			m.toit:pave(V(3.6, 0.12, 2.6), CF(s * 3, 10.22, -3 + i * 5), clair(C.jaune, 0.6), { arete = 0.04, uni = true })
		end
	end
	-- Poteaux en V, bagués de chrome, sur leur îlot
	for _, s in { -1, 1 } do
		for _, z in { -2.6, 7 } do
			for _, t in { -1, 1 } do
				m.lisse:tube({ V(s * 6.7, 0.3, z + t * 0.25), V(s * 6.5, 10.3, z + t * 2) }, 0.5, cream, { bout = 0.36, pans = 8, uni = true, ouvert = true })
			end
			m.lisse:tour({ { 0.78, 0.3 }, { 0.62, 1.5 }, { 0.7, 1.56, CHROME }, { 0.7, 1.8, CHROME }, { 0.5, 1.9, CHROME } }, CF(s * 6.7, 0, z), blue, { pans = 9, uni = true })
		end
		m.lisse:contour(arrondi(2.8, 14, 1.3, 4), 0.32, CF(s * 7.35, 0.16, 2.2) * tourne(90, 0, 0), clair(C.pierre, 0.18), { arete = 0.08, uni = true })
	end
	-- Mur du fond aux bouts ronds : bandes bleues, pavés de verre, vitrine de bidons
	local back = CF(0, 0, 15.1)
	local plan = arrondi(12.6, 1.5, 0.74, 4)
	m.toit:contour(plan, 8.2, back * CF(0, 4.1, 0) * tourne(90, 0, 0), cream, { uni = true })
	for _, band in { { 0.4, 0.8, 1 }, { 2.4, 0.36, 1 }, { 3, 0.2, 1 }, { 8.3, 0.4, 1.02 } } do
		local wide = {}
		for i, p in plan do
			wide[i] = P(p.X * 1.012, p.Y * 1.09)
		end
		m.toit:contour(wide, band[2], back * CF(0, band[1], 0) * tourne(90, 0, 0), blue, { uni = true })
	end
	for i = 0, 11 do
		for j = 0, 3 do
			if math.abs(i - 5.5) > 2 then
				m.toit:carreau(V(0.84, 0.84, 0.14), back * CF((i - 5.5) * 0.94, 4 + j * 0.94, -0.8), choix({ C.vitre, clair(C.vitre, 0.3), clair(C.vitre, 0.15) }, i * 2 + j), { arete = 0.12, uni = true })
			end
		end
	end
	m.toit:pave(V(3.4, 3.7, 0.14), back * CF(0, 5.4, -0.76), C.encre, { uni = true })
	for j = 0, 1 do
		m.toit:pave(V(3.4, 0.14, 0.7), back * CF(0, 3.9 + j * 1.7, -1), CHROME, { uni = true })
		for i = 0, 3 do
			m.toit:tour({ { 0.3, 0 }, { 0.3, 0.8 }, { 0.12, 1 }, { 0.12, 1.14 }, { 0, 1.14 } }, back * CF((i - 1.5) * 0.76, 3.97 + j * 1.7, -1), choix({ C.rouge, C.jaune, C.bleu, C.feuille, C.orange }, i + j * 3), { pans = 7, uni = true })
		end
	end
	-- Enseigne : grande flèche à ampoules et l'emblème
	local top = couvert(m)
	local sign = CF(-4.4, 11.4, 12.6)
	m.toit:pave(V(0.5, 5.6, 0.5), sign * CF(0, 2.3, 0), C.fer, { arete = 0.06, uni = true })
	m.toit:pave(V(0.5, 5.6, 0.5), sign * CF(2.8, 2.3, 0), C.fer, { arete = 0.06, uni = true })
	local arrow = { P(-2.6, 5.9), P(5.6, 5.9), P(7.4, 4.6), P(7.4, 2.2), P(8.5, 2.2), P(6.5, 0.1), P(4.5, 2.2), P(5.6, 2.2), P(5.6, 3.6), P(4.9, 4.1), P(-2.6, 4.1), P(-1.7, 5) }
	m.toit:contour(arrow, 0.5, sign * CF(0, 0.6, 0), C.rouge, { arete = 0.1, uni = true })
	for i, spot in { { -1, 5.55 }, { 0.3, 5.55 }, { 1.6, 5.55 }, { 2.9, 5.55 }, { 4.2, 5.55 }, { 5.4, 5.55 }, { 6.4, 4.9 }, { 6.5, 3.8 }, { 6.5, 2.7 }, { 6.5, 1.6 }, { 6.5, 0.75 }, { -1, 4.45 }, { 0.3, 4.45 }, { 1.6, 4.45 }, { 2.9, 4.45 }, { 4.2, 4.45 } } do
		m.toit:losange(V(0.42, 0.42, 0.36), sign * CF(spot[1], spot[2] + 0.6, -0.3), choix({ C.jaune, clair(C.jaune, 0.4) }, i), { uni = true })
	end
	Outillage.embleme(top, sign * CF(1.4, 8.4, 0), 1.3)
	-- Îlots : pompe et bidons d'un côté, pneus, gonfleur et glacière de l'autre
	Outillage.pompe({ lisse = m.lisse, metal = m.lisse, lumiere = m.lisse }, CF(7.5, 0.3, 2.2) * tourne(0, 90, 0), C.rouge)
	Outillage.bidons(m, CF(7.5, 0.3, 4.6) * tourne(0, 90, 0))
	Outillage.pile(m, CF(-7.5, 0.3, 3.6), 4, 1.1)
	local air = CF(-7.4, 0.3, 0.9)
	m.lisse:pave(V(0.9, 3.2, 0.8), air * CF(0, 1.6, 0), blue, { arete = 0.14, haut = { 0.86, 0.9 }, uni = true })
	m.lisse:tour({ { 0.62, 0 }, { 0.56, 0.2, cream }, { 0, 0.22 } }, air * CF(0.2, 3.7, 0) * tourne(0, 0, -90), CHROME, { pans = 11, uni = true })
	m.lisse:pave(V(0.05, 0.42, 0.06), air * CF(0.46, 3.84, 0.08) * tourne(30, 0, 0), C.rouge, { uni = true })
	m.lisse:tube({ air * V(0.4, 2.4, 0.3), air * V(0.9, 1.4, 0.6), air * V(0.8, 0.5, 0.4), air * V(0.5, 1.8, 0.1) }, 0.13, C.encre, { rayon = 0.4, segments = 3, pans = 5, uni = true })
	-- Glacière à limonades
	local cool = CF(-7.4, 0.3, 6.4) * tourne(0, -90, 0)
	m.lisse:pave(V(2.6, 1.9, 1.5), cool * CF(0, 1.15, 0), C.rouge, { arete = 0.16, uni = true })
	m.lisse:pave(V(2.7, 0.3, 1.6), cool * CF(0, 2.2, 0), cream, { arete = 0.09, uni = true })
	m.lisse:pave(V(2, 0.8, 0.1), cool * CF(0, 1.25, -0.76), cream, { arete = 0.03, uni = true })
	for i = 0, 2 do
		m.lisse:tour({ { 0.13, 0 }, { 0.13, 0.4 }, { 0.05, 0.6 }, { 0.05, 0.78 }, { 0, 0.78 } }, cool * CF((i - 1) * 0.5, 2.36, 0.1), choix({ C.orange, C.feuille, C.jaune }, i), { pans = 6, uni = true })
		m.lisse:losange(V(0.24, 0.24, 0.1), cool * CF((i - 1) * 0.6, 1.25, -0.84), choix({ C.orange, C.jaune, C.rouge }, i), { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Camion : halle de chargement, briques, fermes d'acier et toit en dents de scie

-- Bande rayée jaune et noire, face vers -Z. cf : au milieu
local function rayures(couche: any, cf: CFrame, width: number, height: number)
	couche:pave(V(width, height, 0.2), cf, C.jaune, { uni = true })
	local n = math.round(width / (height * 1.3))
	local step = width / n
	for i = 0, n - 1 do
		local x = -width / 2 + i * step
		couche:face({ cf * V(x + 0.02, -height / 2, -0.11), cf * V(x + step * 0.5, -height / 2, -0.11), cf * V(x + step, height / 2, -0.11), cf * V(x + step * 0.52, height / 2, -0.11) }, cf.LookVector, C.encre)
	end
end

local function camion(m: any)
	trace(m, 5.3, -4.8, 14, C.jaune)
	butees(m, 1.9, 13.95)
	local WIDE, HIGH = 7.4, 10.6
	local ROWS = { -4.4, 5, 14.7 }
	local steel = C.bleu:Lerp(C.encre, 0.3)
	-- Piliers de briques, chaînes de pierre, protections rayées
	for _, s in { -1, 1 } do
		for i, z in ROWS do
			local foot = CF(s * WIDE, 0, z)
			m.lisse:pave(V(1.5, HIGH, 1.5), foot * CF(0, HIGH / 2, 0), C.brique, { axe = 2, arete = 0.1, force = 0.4 })
			for f, face in Batir.faces(1.5, 1.5, foot) do
				local spots = {}
				for k = 0, 8 do
					table.insert(spots, { if (k + f) % 2 == 0 then -0.32 else 0.32, 1.9 + k * 1 })
				end
				Batir.briques(m.lisse, spots, face[1], choix({ C.brique, clair(C.brique, 0.1) }, f + i), Vector2.new(0.72, 0.4))
			end
			m.lisse:pave(V(1.9, 1.1, 1.9), foot * CF(0, 0.55, 0), choix(PIERRES, i + s), { arete = 0.14, uni = true })
			m.lisse:pave(V(1.9, 0.5, 1.9), foot * CF(0, HIGH - 0.1, 0), clair(C.pierre, 0.15), { arete = 0.1, uni = true })
		end
		-- Murets entre les piliers, poutre d'acier au-dessus
		for i = 1, 2 do
			local a, b = ROWS[i] + 0.75, ROWS[i + 1] - 0.75
			m.lisse:pave(V(0.7, 2.3, b - a), CF(s * WIDE, 1.15, (a + b) / 2), sombre(C.brique, 0.05), { uni = true })
			for _, side in { -1, 1 } do
				local wall = CF(s * WIDE + side * 0.35, 0, (a + b) / 2) * tourne(0, -side * 90, 0)
				local spots = {}
				for k = 0, 9 do
					table.insert(spots, { ((k * 0.7549 % 1) - 0.5) * (b - a - 1.2), 0.4 + (k % 4) * 0.5 })
				end
				Batir.briques(m.lisse, spots, wall, choix({ C.brique, clair(C.brique, 0.12) }, i + side), Vector2.new(0.95, 0.4))
			end
			m.lisse:pave(V(1.05, 0.3, b - a + 0.2), CF(s * WIDE, 2.42, (a + b) / 2), clair(C.pierre, 0.12), { axe = 3, arete = 0.07, uni = true })
		end
		for _, part in { { 1, 0.22, 0.42 }, { 0, 0.62, 0.2 }, { -1, 0.22, 0.42 } } do
			m.lisse:pave(V(if part[1] == 0 then 0.24 else 0.9, part[3] :: number + (if part[1] == 0 then 0.4 else -0.2), 21.4), CF(s * WIDE, HIGH + 0.62 + (part[1] :: number) * 0.42, 5.1), steel, { uni = true })
		end
		-- Borne de protection devant
		m.lisse:tour({ { 0.42, 0 }, { 0.42, 0.55, C.encre }, { 0.42, 1.1 }, { 0.42, 1.65, C.encre }, { 0.42, 2.2 }, { 0.42, 2.6 }, { 0.26, 2.86 }, { 0, 2.9 } }, CF(s * (WIDE - 0.2), 0, -6.1), C.jaune, { pans = 9, uni = true })
	end
	-- Fermes d'acier, d'un pilier à l'autre
	for i = 0, 4 do
		local z = -4.4 + i * 4.78
		m.toit:pave(V(WIDE * 2, 0.32, 0.36), CF(0, HIGH + 0.5, z), steel, { axe = 1, uni = true })
		for k = 0, 5 do
			local x = -WIDE + 0.6 + k * (WIDE * 2 - 1.2) / 6
			local next = x + (WIDE * 2 - 1.2) / 6
			m.toit:tube({ V(x, HIGH + 0.5, z), V((x + next) / 2, HIGH + 1.6, z), V(next, HIGH + 0.5, z) }, 0.2, steel, { pans = 4, uni = true, ouvert = true })
		end
	end
	-- Toit : trois dents, une verrière au front de chacune
	local base, tooth, rise = HIGH + 1.5, 7.55, 3
	local half = WIDE + 1
	for i = 0, 2 do
		local z0 = -6.4 + i * tooth
		local z1 = z0 + tooth
		local n = 12
		for k = 0, n - 1 do
			local x0, x1 = -half + k * half * 2 / n, -half + (k + 1) * half * 2 / n
			local out = V(0, tooth, rise)
			m.toit:face({ V(x0 + 0.04, base + rise, z0 + 0.1), V(x1 - 0.04, base + rise, z0 + 0.1), V(x1 - 0.04, base, z1), V(x0 + 0.04, base, z1) }, out, choix({ steel, clair(steel, 0.08) }, k))
			m.toit:face({ V(x0, base + rise - 0.2, z0 + 0.1), V(x1, base + rise - 0.2, z0 + 0.1), V(x1, base - 0.2, z1), V(x0, base - 0.2, z1) }, -out, sombre(steel, 0.35))
			m.toit:pave(V(0.16, 0.14, math.sqrt(tooth * tooth + rise * rise)), CF(x0, base + rise / 2 + 0.05, (z0 + z1) / 2) * tourne(math.deg(math.atan2(rise, tooth)), 0, 0), sombre(steel, 0.12), { uni = true })
		end
		-- Verrière
		local glass = CF(0, base + rise / 2, z0)
		m.toit:pave(V(half * 2 - 0.4, rise - 0.5, 0.12), glass, C.vitre, { uni = true })
		for k = 0, 8 do
			m.toit:pave(V(0.22, rise - 0.3, 0.26), glass * CF(-half + 0.2 + k * (half * 2 - 0.4) / 8, 0, -0.04), C.creme, { uni = true })
		end
		for _, y in { -1, 0, 1 } do
			m.toit:pave(V(half * 2 + 0.1, if y == 0 then 0.16 else 0.34, 0.34), glass * CF(0, y * (rise / 2 - 0.16), -0.05), if y == 0 then C.creme else steel, { uni = true })
		end
		-- Joues de briques
		for _, s in { -1, 1 } do
			m.toit:face({ V(s * (half - 0.1), base - 0.1, z0), V(s * (half - 0.1), base + rise - 0.1, z0), V(s * (half - 0.1), base - 0.1, z1) }, V(s, 0, 0), C.creme)
			m.toit:face({ V(s * (half - 0.25), base - 0.1, z0), V(s * (half - 0.25), base + rise - 0.1, z0), V(s * (half - 0.25), base - 0.1, z1) }, V(-s, 0, 0), sombre(C.creme, 0.2))
		end
	end
	-- Fronton rayé et son horloge
	rayures(m.toit, CF(0, HIGH + 0.62, -6.5), half * 2, 0.95)
	m.toit:tour({ { 1.5, 0 }, { 1.5, 0.24, C.creme }, { 1.24, 0.3 }, { 0, 0.3 } }, CF(0, HIGH + 1.1, -6.6) * DEVANT, steel, { pans = 16, uni = true })
	for i = 0, 11 do
		m.toit:pave(V(0.1, if i % 3 == 0 then 0.3 else 0.16, 0.06), CF(0, HIGH + 1.1, -6.93) * tourne(0, 0, i * 30) * CF(0, 1, 0), C.encre, { uni = true })
	end
	m.toit:pave(V(0.14, 0.66, 0.06), CF(0, HIGH + 1.1, -6.95) * tourne(0, 0, 52) * CF(0, 0.28, 0), C.encre, { uni = true })
	m.toit:pave(V(0.1, 0.95, 0.06), CF(0, HIGH + 1.1, -6.97) * tourne(0, 0, -62) * CF(0, 0.4, 0), C.rouge, { uni = true })
	-- Quai du fond : béton, nez rayé, butoirs, rideau de fer à demi levé
	m.lisse:pave(V(13.2, 2.3, 2), CF(0, 1.15, 15.6), C.pierre:Lerp(C.acier, 0.3), { arete = 0.06, force = 0.4 })
	rayures(m.lisse, CF(0, 2.02, 14.56), 13.2, 0.5)
	for _, x in { -2.6, 2.6 } do
		m.lisse:pave(V(0.8, 1.1, 0.4), CF(x, 1.1, 14.42), C.encre, { arete = 0.1, uni = true })
	end
	m.toit:pave(V(13.2, HIGH - 2, 0.5), CF(0, 2 + (HIGH - 2) / 2, 16.4), C.brique, { uni = true })
	for _, s in { 0, 180 } do
		local spots = {}
		for k = 0, 25 do
			local x = ((k * 0.7549 % 1) - 0.5) * 12
			if math.abs(x) > 3.9 then
				table.insert(spots, { x, 3 + (k * 0.5698 % 1) * 6.8 })
			end
		end
		Batir.briques(m.toit, spots, CF(0, 0, 16.4) * tourne(0, s, 0) * CF(0, 0, -0.25), clair(C.brique, 0.1), Vector2.new(1, 0.42))
	end
	m.toit:pave(V(6.8, 6.6, 0.1), CF(0, 5.6, 16.12), C.encre, { uni = true })
	for i = 0, 5 do
		m.toit:carreau(V(6.6, 0.52, 0.16), CF(0, 8.5 - i * 0.55, 16), if i % 2 == 0 then C.acier else clair(C.acier, 0.15), { arete = 0.06, uni = true })
	end
	m.toit:pave(V(7.4, 0.7, 0.6), CF(0, 9.1, 15.95), steel, { arete = 0.09, uni = true })
	for _, s in { -1, 1 } do
		m.toit:pave(V(0.42, 6.8, 0.34), CF(s * 3.5, 5.5, 16), C.jaune, { arete = 0.05, uni = true })
	end
	-- Sur le quai : palette de sacs, caisses, diable
	for i = 0, 2 do
		m.bois:pave(V(2.6, 0.12, 0.42), CF(-4.8, 2.56, 15.1 + i * 0.52), C.boisClair, { uni = true })
	end
	for i = 0, 5 do
		m.lisse:pave(V(1.2, 0.5, 0.8), CF(-5.45 + (i % 2) * 1.25, 2.86 + i // 2 * 0.48, 15.5) * tourne(0, i * 9 - 20, 0), choix({ C.creme, C.paille:Lerp(C.creme, 0.5) }, i), { arete = 0.18, uni = true })
	end
	local cart = CF(4.3, 2.3, 15.4) * tourne(-14, 0, 0)
	for _, s in { -1, 1 } do
		m.lisse:tube({ cart * V(s * 0.42, 0.3, 0), cart * V(s * 0.42, 3.1, 0), cart * V(s * 0.42, 3.4, 0.4) }, 0.13, C.rouge, { pans = 5, uni = true })
		m.lisse:cylindre(0.16, 0.7, cart * CF(s * 0.56, 0.36, 0.2) * COUCHE, C.encre, 8, { uni = true })
	end
	m.lisse:pave(V(1, 0.1, 0.8), cart * CF(0, 0.08, -0.36), C.rouge, { uni = true })
	for i = 0, 1 do
		m.bois:pave(V(1, 0.95, 0.75), cart * CF(0, 0.62 + i, -0.42), choix({ C.bois, C.boisClair }, i), { arete = 0.06, uni = true })
	end
	m.bois:pave(V(1.3, 1.3, 1.3), CF(5.9, 2.95, 15.5) * tourne(0, 12, 0), C.boisClair, { arete = 0.08, uni = true })
	-- Feu à trois couleurs sur le pilier de droite
	local light = CF(-WIDE + 0.1, 6.6, -5.35)
	m.lisse:pave(V(0.9, 2.3, 0.5), light, C.encre, { arete = 0.1, uni = true })
	for i, tint in { sombre(C.rouge, 0.35), sombre(C.jaune, 0.3), C.feuille } do
		m.lisse:tour({ { 0.27, 0 }, { 0.2, 0.12 }, { 0, 0.16 } }, light * CF(0, 1.35 - i * 0.68, -0.24) * DEVANT, tint, { pans = 8, uni = true })
		m.lisse:tour({ { 0.34, 0 }, { 0.34, 0.34 } }, light * CF(0, 1.35 - i * 0.68, -0.24) * DEVANT, C.encre, { pans = 8, de = 0, a = 180, tranches = false, ouvert = true, uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Dirigeable : un aérodrome à ciel ouvert, grande cible au sol et embarcadère à hauteur du pont

local PONT = 4.45 -- plancher de l'embarcadère, juste sous le pont du dirigeable

local function dirigeable(m: any)
	local sky, cream = C.bleu:Lerp(C.encre, 0.22), C.creme
	-- Cible : anneaux, rose des vents, cœur rouge
	disque(m, V(0, 0.012, 0), 8.7, cream, 28)
	disque(m, V(0, 0.018, 0), 8.2, sky, 28)
	anneau(m, V(0, 0.024, 0), 6.5, 0.4, cream, 28)
	for i = 0, 23 do
		if i % 3 ~= 0 then
			local a = CF(0, 0.026, 0) * tourne(0, i * 15, 0)
			m.lisse:face({ a * V(-0.09, 0, -8), a * V(0.09, 0, -8), a * V(0.09, 0, -7.3), a * V(-0.09, 0, -7.3) }, UP, cream)
		end
	end
	for i = 0, 7 do
		local a = CF(0, 0.03, 0) * tourne(0, i * 45, 0)
		local far = if i % 2 == 0 then 7.9 else 4.6
		m.lisse:face({ V(0, 0.03, 0), a * V(-0.95, 0, -1.8), a * V(0, 0, -far) }, UP, if i % 2 == 0 then cream else C.jaune)
		m.lisse:face({ V(0, 0.03, 0), a * V(0, 0, -far), a * V(0.95, 0, -1.8) }, UP, if i % 2 == 0 then sombre(cream, 0.16) else LAITON)
	end
	disque(m, V(0, 0.036, 0), 1.7, cream, 16)
	disque(m, V(0, 0.042, 0), 1.35, C.rouge, 16)
	-- Anneaux d'amarrage, une glène de corde à chacun
	for i, x in { -7.9, 7.9 } do
		for j, z in { -7.6, 9.4 } do
			m.lisse:pave(V(1, 0.3, 1), CF(x, 0.15, z), choix(PIERRES, i * 2 + j), { arete = 0.09, uni = true })
			m.lisse:anneau(0.34, 0.14, CF(x, 0.6, z) * tourne(0, 0, 90), C.fer, 9, 4, { uni = true })
			for k = 0, 2 do
				m.lisse:anneau(0.78 - k * 0.05, 0.2, CF(x * 0.985, 0.1 + k * 0.17, z + 1.7), choix({ C.paille, sombre(C.paille, 0.12) }, k), 10, 5, { uni = true })
			end
		end
	end
	-- Au fond : sacs de lest, bouteilles de gaz et leur râtelier, abri météo
	for i, spot in { { -2.1, 0, 0 }, { -0.7, 0, 9 }, { 0.75, 0, -6 }, { 2.1, 0, 4 }, { -1.4, 0.72, -5 }, { 0, 0.72, 7 }, { 1.4, 0.72, 0 }, { -0.7, 1.44, 5 }, { 0.7, 1.44, -4 } } do
		local at = CF(spot[1], spot[2] + 0.4, 14.6) * tourne(0, spot[3], 0)
		m.lisse:pave(V(1.34, 0.76, 1), at, choix({ C.paille:Lerp(C.creme, 0.4), C.paille:Lerp(C.pierre, 0.3), C.creme }, i), { arete = 0.24, uni = true })
		m.lisse:pave(V(0.12, 0.8, 1.04), at * CF(0.36, 0, 0), C.rouge, { uni = true })
	end
	local rack = CF(-5.4, 0, 14.6)
	for i = 0, 2 do
		m.lisse:tour({ { 0.42, 0 }, { 0.46, 0.1 }, { 0.46, 2.6 }, { 0.3, 2.95 }, { 0.13, 3.05 }, { 0.13, 3.3 }, { 0, 3.32 } }, rack * CF((i - 1) * 1.02, 0.1, 0), choix({ C.turquoise, C.orange, C.turquoise }, i), { pans = 9, uni = true })
	end
	for _, y in { 0.9, 2.2 } do
		for _, z in { -0.55, 0.55 } do
			m.lisse:pave(V(3.4, 0.16, 0.12), rack * CF(0, y, z), C.fer, { uni = true })
		end
	end
	for _, x in { -1.65, 1.65 } do
		m.lisse:pave(V(0.18, 2.7, 1.3), rack * CF(x, 1.35, 0), C.fer, { arete = 0.05, uni = true })
	end
	local meteo = CF(5.4, 0, 14.6)
	for _, x in { -0.6, 0.6 } do
		for _, z in { -0.45, 0.45 } do
			m.lisse:pave(V(0.16, 2.4, 0.16), meteo * CF(x, 1.2, z), cream, { uni = true })
		end
	end
	m.lisse:pave(V(1.6, 1.5, 1.2), meteo * CF(0, 3.1, 0), cream, { arete = 0.05, uni = true })
	for i = 0, 5 do
		m.lisse:pave(V(1.4, 0.1, 0.1), meteo * CF(0, 2.6 + i * 0.22, -0.63) * tourne(24, 0, 0), sombre(cream, 0.14), { uni = true })
	end
	m.lisse:pave(V(2, 0.2, 1.6), meteo * CF(0, 3.98, 0) * tourne(-8, 0, 0), sky, { arete = 0.05, uni = true })
	m.lisse:cylindre(1.6, 0.12, meteo * CF(0, 4.8, 0), C.fer, 5, { uni = true })
	for i = 0, 2 do
		local arm = meteo * CF(0, 5.6, 0) * tourne(0, i * 120, 0)
		m.lisse:tube({ arm.Position, arm * V(0, 0, -0.9) }, 0.09, C.fer, { pans = 4, uni = true })
		m.lisse:boule(V(0.42, 0.42, 0.42), arm * CF(0, 0, -0.95), C.rouge, "boule", { finesse = 0 })
	end
end

-- Embarcadère : tour d'acier, escalier vers le fond, mât et manche à air. Pareil à gauche et à droite. cf : au sol, sous le
-- milieu de sa plate-forme
local function embarcadere(m: any)
	local steel, cream = C.fer:Lerp(C.bleu, 0.25), C.creme
	local half, long = 1.1, 2.2
	for _, x in { -half, half } do
		for _, z in { -long, long } do
			m.lisse:pave(V(0.3, PONT, 0.3), CF(x, PONT / 2, z), steel, { axe = 2, arete = 0.05, uni = true })
			m.lisse:pave(V(0.66, 0.24, 0.66), CF(x, 0.12, z), C.pierre, { arete = 0.06, uni = true })
		end
		m.lisse:tube({ V(x, 0.4, -long), V(x, PONT - 0.4, long) }, 0.16, steel, { pans = 4, uni = true })
		m.lisse:tube({ V(x, 0.4, long), V(x, PONT - 0.4, -long) }, 0.16, steel, { pans = 4, uni = true })
	end
	for _, z in { -long, long } do
		m.lisse:tube({ V(-half, 0.5, z), V(half, PONT - 0.4, z) }, 0.16, steel, { pans = 4, uni = true })
	end
	for i = 0, 5 do
		m.lisse:pave(V(half * 2 + 0.5, 0.22, 0.78), CF(0, PONT - 0.11, -long + 0.1 + i * (long * 2 - 0.2) / 5), choix(PLANCHES, i * 3), { axe = 1, arete = 0.05, uni = true })
	end
	-- Garde-corps rouges, ouverts au milieu du côté du dirigeable, une chaîne en travers
	for _, x in { -half - 0.1, half + 0.1 } do
		for _, z in { -long, -0.85, 0.85, long } do
			m.lisse:pave(V(0.16, 2, 0.16), CF(x, PONT + 1, z), C.rouge, { uni = true })
			m.lisse:losange(V(0.28, 0.28, 0.28), CF(x, PONT + 2.08, z), LAITON, { uni = true })
		end
		for _, s in { -1, 1 } do
			for _, y in { 0.95, 1.85 } do
				m.lisse:tube({ V(x, PONT + y, s * 0.85), V(x, PONT + y, s * long) }, 0.13, C.rouge, { pans = 5, uni = true })
			end
		end
		m.lisse:tube({ V(x, PONT + 1.7, -0.85), V(x, PONT + 1.35, -0.3), V(x, PONT + 1.35, 0.3), V(x, PONT + 1.7, 0.85) }, 0.09, LAITON, { pans = 4, uni = true })
	end
	for _, y in { 0.95, 1.85 } do
		m.lisse:tube({ V(-half - 0.1, PONT + y, -long), V(half + 0.1, PONT + y, -long) }, 0.13, C.rouge, { pans = 5, uni = true })
	end
	-- Escalier et ses rampes
	local steps, run = 8, 5.4
	for i = 1, steps do
		m.lisse:pave(V(half * 2, 0.16, run / steps + 0.12), CF(0, PONT * (1 - i / (steps + 1)) - 0.08, long + (i - 0.5) * run / steps), choix(PLANCHES, i), { axe = 1, arete = 0.04, uni = true })
	end
	for _, x in { -half - 0.05, half + 0.05 } do
		m.lisse:tube({ V(x, PONT - 0.3, long), V(x, 0.12, long + run) }, 0.3, steel, { pans = 4, uni = true })
		m.lisse:tube({ V(x, PONT + 1.85, long), V(x, 2, long + run - 0.2), V(x, 0.1, long + run - 0.1) }, 0.13, C.rouge, { pans = 5, uni = true })
		m.lisse:pave(V(0.14, 2, 0.14), CF(x, PONT / 2 + 0.95, long + run / 2), C.rouge, { uni = true })
	end
	-- Mât, feu de position, manche à air rayée
	local mast = V(0, 0, -long - 0.5)
	m.lisse:tour({ { 0.5, 0 }, { 0.42, 0.4 }, { 0.2, 0.55 }, { 0.12, 14.6 }, { 0, 14.7 } }, CF(mast), cream, { pans = 7, uni = true })
	for i = 0, 3 do
		m.lisse:tour({ { 0.21 - i * 0.02, 2 + i * 3 }, { 0.2 - i * 0.02, 3.4 + i * 3 } }, CF(mast), C.rouge, { pans = 7, uni = true, ouvert = true })
	end
	m.lisse:boule(V(0.6, 0.6, 0.6), CF(mast + V(0, 14.9, 0)), C.jaune, "boule", { finesse = 0 })
	local sock = CF(mast + V(0, 13.9, 0)) * tourne(0, 0, -78) * CF(0, 0.3, 0)
	m.lisse:anneau(0.78, 0.12, sock, C.fer, 9, 4, { uni = true })
	for i = 0, 4 do
		local bend = sock * CF(0, i * 0.92, i * i * 0.05) * tourne(i * 3, 0, 0)
		m.lisse:tour({ { 0.76 - i * 0.09, 0 }, { 0.68 - i * 0.09, 0.96 } }, bend, if i % 2 == 0 then C.orange else cream, { pans = 9, uni = true, ouvert = true })
		m.lisse:tour({ { 0.6 - i * 0.09, 0.94 }, { 0.68 - i * 0.09, 0 } }, bend, sombre(if i % 2 == 0 then C.orange else cream, 0.3), { pans = 9, uni = true, ouvert = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Place libre : barrière rayée, cônes et matériel bâché en attendant

local function libre(m: any)
	-- Tracé en pointillés
	for i = 0, 7 do
		local z = -4.6 + i * 2.6
		for _, x in { -5.4, 5.4 } do
			plat(m.lisse, x - 0.17, x + 0.17, z, z + 1.5, 0.02, PEINTURE)
		end
	end
	for i = 0, 3 do
		plat(m.lisse, -4.9 + i * 2.6, -3.4 + i * 2.6, 15, 15.34, 0.02, PEINTURE)
	end
	-- Barrière
	for _, x in { -3.9, 3.9 } do
		for _, s in { -1, 1 } do
			m.lisse:tube({ V(x, 0, -5 + s * 1), V(x, 3.1, -5) }, 0.3, C.boisClair, { pans = 4, uni = true })
		end
		m.lisse:pave(V(0.2, 0.2, 1.3), CF(x, 0.8, -5), C.bois, { uni = true })
	end
	for _, y in { 1.7, 2.75 } do
		local n = 9
		for i = 0, n - 1 do
			m.lisse:pave(V(9.6 / n, 0.62, 0.22), CF(-4.8 + (i + 0.5) * 9.6 / n, y, -5.24), if i % 2 == 0 then C.rouge else C.creme, { arete = 0.05, uni = true })
		end
	end
	for _, x in { -3.9, 3.9 } do
		m.lisse:cylindre(0.2, 0.62, CF(x, 3.16, -5.2), C.fer, 8, { uni = true })
		m.lisse:boule(V(0.62, 0.7, 0.62), CF(x, 3.5, -5.2), C.orange, "boule", { finesse = 0 })
	end
	-- Caisses sous une bâche ficelée
	local pile = CF(1, 0, 8.4) * tourne(0, 8, 0)
	for i = 0, 3 do
		m.lisse:pave(V(6.4, 0.16, 0.7), pile * CF(0, 0.34, -1.5 + i), C.boisClair, { uni = true })
	end
	for _, x in { -2.7, 0, 2.7 } do
		m.lisse:pave(V(0.4, 0.26, 4), pile * CF(x, 0.13, 0), C.bois, { uni = true })
	end
	local cloth = C.sapin:Lerp(C.bleu, 0.25)
	local rings = {}
	for i, r in { { 0.42, 3.5, 2.3 }, { 0.5, 3.3, 2.15 }, { 2.6, 3, 1.9 }, { 3.5, 2.5, 1.5 }, { 3.9, 1.1, 0.7 } } do
		local ring = {}
		for k = 0, 15 do
			local a = k / 16 * math.pi * 2
			-- Rectangle arrondi, dont le bas ondule
			local c, s = math.cos(a), math.sin(a)
			local square = 1 / math.max(math.abs(c), math.abs(s)) ^ 0.7
			local wave = if i <= 2 then 1 + (k % 2) * 0.06 else 1
			ring[k + 1] = pile * V(c * r[2] * square * wave, r[1] + (if i > 2 then (k * 5 % 3) * 0.06 else 0), s * r[3] * square * wave)
		end
		rings[i] = ring
	end
	m.lisse:peau(rings, cloth, { boucle = true, bouts = true, force = 0.4 })
	for _, x in { -1.5, 1.5 } do
		m.lisse:tube({ pile * V(x, 0.5, -2.62), pile * V(x, 2.6, -2.36), pile * V(x, 3.62, -1.7), pile * V(x, 3.98, 0), pile * V(x, 3.62, 1.7), pile * V(x, 2.6, 2.36), pile * V(x, 0.5, 2.62) }, 0.13, C.paille, { pans = 4, uni = true })
	end
	-- Pneu, seau et balai oubliés
	Outillage.pneu(m, CF(-4.6, 0, 9.6), 1.15)
	Outillage.pneu(m, CF(-4.4, 0.75, 9.4) * tourne(0, 20, 0), 1.15)
	m.lisse:tour({ { 0.5, 0 }, { 0.68, 1.1 }, { 0.6, 1.1 }, { 0.45, 0.12 }, { 0, 0.12 } }, CF(-3.4, 0, 6.6), C.acier, { pans = 8, uni = true })
	m.lisse:cylindre(4.4, 0.16, CF(-5.4, 2.4, 11.6) * tourne(12, 0, -8), C.boisClair, 5, { uni = true })
	m.lisse:pave(V(1.1, 0.8, 0.3), CF(-5.72, 0.36, 11.16) * tourne(12, 0, -8), C.paille, { haut = { 0.5, 0.7 }, uni = true })
	-- Herbes entre les dalles
	for i = 0, 17 do
		local x, z = ((i * 0.7549 % 1) - 0.5) * 15, -4 + (i * 0.5698 % 1) * 18
		for k = 0, 2 do
			m.lisse:face({ V(x + k * 0.12 - 0.16, 0, z), V(x + k * 0.12 - 0.02, 0, z), V(x + k * 0.2 - 0.2, 0.5 + k * 0.12, z + 0.1) }, V(0, 0.4, -1), choix({ C.feuille, C.herbe, C.sapin }, i + k))
			m.lisse:face({ V(x + k * 0.12 - 0.16, 0, z), V(x + k * 0.12 - 0.02, 0, z), V(x + k * 0.2 - 0.2, 0.5 + k * 0.12, z + 0.1) }, V(0, 0.4, 1), choix({ C.feuille, C.herbe, C.sapin }, i + k))
		end
	end
end

----------------------------------------------------------------------------------------------------

local STATIONS: { [string]: Station } = {
	gyro = {
		make = gyropode,
		fondre = { "metal", "pierre", "bois" },
		murs = {
			{ -6.3, 6.3, 0, 0.34, 3.9, 10.9 },
			{ -0.8, 0.8, 0, 4.4, 4.4, 5.8 },
			{ -6.2, -2.6, 0, 4.6, 7.8, 9.1 },
			{ -4, -3.4, 0, 9, 9.3, 9.9 },
			{ 3.4, 4, 0, 9, 9.3, 9.9 },
		},
		autour = function(parent: Instance, cf: CFrame)
			Mobilier.banc(parent, cf * CF(3.9, 0.34, 8.8), true)
			for _, s in { -1, 1 } do
				Jardins.bac(parent, cf * CF(s * 7.2, 0, 2))
				Jardins.parterre(parent, cf * CF(s * 7.6, 0, 8) * tourne(0, 90, 0), s)
				Jardins.pot(parent, cf * CF(s * 5.4, 0.34, 4.8), 2)
			end
		end,
	},
	bike = {
		make = velo,
		fondre = { "metal", "pierre", "terre" },
		murs = {
			{ -6.1, -5.3, 0, 8, -2.4, -1.6 },
			{ 5.3, 6.1, 0, 8, -2.4, -1.6 },
			{ -6, 6, 0, 8.6, 8, 8.8 },
			{ -4.6, -2.7, 0, 2.8, 4, 6.8 },
			{ 2.7, 4.6, 0, 2.8, 4, 6.8 },
			{ 6.9, 8.2, 0, 4.6, -0.2, 2.8 },
		},
		autour = function(parent: Instance, cf: CFrame)
			for _, s in { -1, 1 } do
				Jardins.parterre(parent, cf * CF(s * 7.7, 0, 6.6) * tourne(0, 90, 0), s)
				lanterne(parent, cf * CF(s * 5.7, 6, -2.38))
			end
			Jardins.pots(parent, cf * CF(-7.5, 0, 0.6))
		end,
	},
	trike = {
		make = triporteur,
		fondre = { "metal", "pierre" },
		murs = {
			{ -7, -6.2, 0, 7.4, -3.6, -2.8 },
			{ 6.2, 7, 0, 7.4, -3.6, -2.8 },
			{ -7, 7, 0, 4, 6.8, 10 },
			{ 6.7, 8.6, 0, 2.7, 0.9, 7 },
			{ -8.6, -6.9, 0, 2.6, 1.5, 4.6 },
			{ -8.6, -6.2, 0, 3, -4.6, -3 },
		},
		autour = function(parent: Instance, cf: CFrame)
			lampe(parent, cf * CF(-3.4, 9.6, 2))
			lampe(parent, cf * CF(3.4, 9.6, 2))
			for _, s in { -1, 1 } do
				Jardins.parterre(parent, cf * CF(s * 5.2, 0, 13) , s)
				Jardins.bac(parent, cf * CF(s * 0, 0, 13.4))
			end
			Jardins.pots(parent, cf * CF(-7.8, 0, 7.4))
		end,
	},
	quad = {
		make = quad,
		fondre = { "metal", "pierre" },
		murs = {
			{ -6.6, -5.4, 0, 8.5, -4, -2.8 },
			{ 5.4, 6.6, 0, 8.5, -4, -2.8 },
			{ -6.8, 6.8, 0, 5.4, 9.1, 10.2 },
			{ -8.9, -6.5, 0, 3, 1.4, 8.4 },
			{ 7, 8.6, 0, 3.7, 4.2, 7.8 },
			{ 6.6, 8.9, 0, 4, -1.8, 0.6 },
			{ -8.2, -7.6, 0, 5.6, -4.7, -4.1 },
		},
		autour = function(parent: Instance, cf: CFrame)
			lampe(parent, cf * CF(0, 12.4, 2.6))
			Decor.barrel(parent, cf * CF(-5.4, 0, 12.4))
			for _, s in { -1, 1 } do
				Jardins.pot(parent, cf * CF(s * 2.6, 0, 13.2), 3)
				Jardins.parterre(parent, cf * CF(s * 6.2, 0, 14.4), s)
			end
		end,
	},
	tractor = {
		make = tracteur,
		fondre = { "metal", "pierre" },
		murs = {
			{ -6.8, -5.9, 0, 9.4, -4.8, 15.6 },
			{ 5.9, 6.8, 0, 9.4, -4.8, 15.6 },
			{ -6.3, 6.3, 0, 9.4, 15, 15.8 },
			{ -6.3, -4.7, 0, 9.4, -5, -4.2 },
			{ 4.7, 6.3, 0, 9.4, -5, -4.2 },
			{ -9, -6.3, 0, 9.4, -5.4, -4.8 },
			{ 6.3, 9, 0, 9.4, -5.4, -4.8 },
			{ 6.9, 8.8, 0, 5, 5, 9.4 },
		},
		autour = function(parent: Instance, cf: CFrame)
			lampe(parent, cf * CF(0, 13.4, 1.5))
			lampe(parent, cf * CF(0, 13.4, 9))
			for i, spot in { { -7.9, 0, 0.6, 90 }, { -7.9, 0, 4.2, 88 }, { -7.9, 1.9, 2.5, 92 }, { -7.9, 0, 12, 90 } } do
				Decor.hayBale(parent, cf * CF(spot[1], spot[2], spot[3]) * tourne(0, spot[4] + i, 0))
			end
			Decor.barrel(parent, cf * CF(7.8, 0, 0.2))
			Decor.barrel(parent, cf * CF(7.9, 0, 2.6) * tourne(0, 50, 0))
		end,
	},
	pickup = {
		make = pickup,
		fondre = { "metal", "pierre", "bois" },
		murs = {
			{ -8.7, -6, 0, 0.32, -4.8, 9.2 },
			{ 6, 8.7, 0, 0.32, -4.8, 9.2 },
			{ -7.3, -6.1, 0, 8, -3.2, -2 },
			{ 6.1, 7.3, 0, 8, -3.2, -2 },
			{ -7.3, -6.1, 0, 8, 6.4, 7.6 },
			{ 6.1, 7.3, 0, 8, 6.4, 7.6 },
			{ 6.6, 8.5, 0, 6, 1.1, 5.7 },
			{ -8.6, -6.4, 0, 3.8, 0.4, 7.7 },
			{ -6.4, 6.4, 0, 8.2, 14.2, 15.9 },
		},
		autour = function(parent: Instance, cf: CFrame)
			for _, s in { -1, 1 } do
				Jardins.pot(parent, cf * CF(s * 7.5, 0.32, -3.9), 2)
				Jardins.bac(parent, cf * CF(s * 7.4, 0, 12.4))
			end
		end,
	},
	truck = {
		make = camion,
		fondre = { "metal", "pierre", "bois" },
		murs = {
			{ -8.3, -6.5, 0, 10, -5.3, -3.5 },
			{ 6.5, 8.3, 0, 10, -5.3, -3.5 },
			{ -7.9, -6.9, 0, 2.6, -3.6, 14.6 },
			{ 6.9, 7.9, 0, 2.6, -3.6, 14.6 },
			{ -8.2, -6.6, 0, 10, 4.2, 5.8 },
			{ 6.6, 8.2, 0, 10, 4.2, 5.8 },
			{ -8.2, 8.2, 0, 2.3, 14.5, 16.5 },
			{ -8.2, 8.2, 2.3, 10, 16, 16.5 },
			{ -7.7, -6.7, 0, 2.9, -6.6, -5.6 },
			{ 6.7, 7.7, 0, 2.9, -6.6, -5.6 },
		},
		autour = function(parent: Instance, cf: CFrame)
			for _, s in { -1, 1 } do
				lampe(parent, cf * CF(s * 3.6, 11, 0.4))
				lampe(parent, cf * CF(s * 3.6, 11, 9.9))
				cone(parent, cf * CF(s * 6, 0, -5.6))
			end
		end,
	},
	airship = {
		make = dirigeable,
		fondre = { "metal", "pierre", "bois" },
		murs = {
			{ -7.2, 7.2, 0, 4.4, 14, 15.4 },
		},
		autour = function(parent: Instance, cf: CFrame, cote: number)
			local tower = cf * CF(cote * 7.6, 0, 0.4)
			Bloc.moule(parent, "station:embarcadere", tower, embarcadere, { fondre = { "metal", "pierre", "bois" } })
			Bloc.mur(parent, V(2.8, PONT, 4.8), tower * CF(0, PONT / 2, 0), Enum.Material.Wood)
			for i = 0, 3 do
				local high = PONT * (0.8 - i * 0.22)
				Bloc.mur(parent, V(2.4, high, 1.36), tower * CF(0, high / 2, 2.9 + i * 1.35), Enum.Material.Wood)
			end
			for _, spot in { { -8.2, -10.4 }, { 8.2, -10.4 }, { -cote * 8.2, 1 }, { -cote * 8.2, 12.4 } } do
				Voirie.borne(parent, cf * V(spot[1], 0, spot[2]))
			end
		end,
	},
	libre = {
		make = libre,
		fondre = { "metal", "pierre", "bois" },
		murs = {
			{ -4.9, 4.9, 0, 3.2, -5.5, -4.6 },
			{ -2.6, 4.6, 0, 3.8, 6, 10.8 },
			{ -5.8, -3.4, 0, 1.4, 8.4, 10.8 },
		},
		autour = function(parent: Instance, cf: CFrame)
			for _, s in { -1, 1 } do
				cone(parent, cf * CF(s * 6.4, 0, -5.4))
				cone(parent, cf * CF(s * 6.2, 0, 15))
			end
		end,
	},
}

-- La station d'une sorte de véhicule ; "" : place libre. cote : 1 si le bord extérieur du garage est vers +X, sinon -1
function Stations.build(parent: Instance, cf: CFrame, kind: string, cote: number): Model
	local model = Bloc.model(parent, "Station")
	local name = if STATIONS[kind] then kind else "libre"
	model:SetAttribute("Sorte", name)
	local station = STATIONS[name]
	if not station then
		return model
	end
	local parts = Bloc.moule(model, "station:" .. name, cf, station.make, { fondre = station.fondre })
	if parts.toit then
		parts.toit:AddTag("Abri")
	end
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
	for _, box in station.murs do
		local x0, x1, y0, y1, z0, z1 = table.unpack(box)
		Bloc.mur(model, V(x1 - x0, y1 - y0, z1 - z0), cf * CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
	end
	if station.autour then
		station.autour(model, cf, cote)
	end
	return model
end

return Stations
