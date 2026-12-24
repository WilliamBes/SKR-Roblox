-- Le réseau d'eau d'une ferme : la chambre des vannes au pied du réservoir, la conduite qui plonge sous la route, et, autour
-- de chaque parcelle arrosée, un tuyau et ses huit asperseurs (voir shared/Irrigation). Chaque rang mène l'eau à la rangée
-- d'après et change le matériel : piquets de bois et laiton, puis acier et turquoise, puis colonnes dorées et programmateur.
-- Rien n'y arrête le joueur. base : au sol, au centre du réservoir.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Calcul = require(ReplicatedStorage.Shared.Irrigation)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Annexes = require(script.Parent.Annexes)
local Bloc = require(script.Parent.Bloc)
local Plomberie = require(script.Parent.Plomberie)
local Reservoir = require(script.Parent.Reservoir)
local Roues = require(script.Parent.Roues)

local Irrigation = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT
local DEBOUT = CFrame.identity

local bride, vanne, manometre, goutte = Plomberie.bride, Plomberie.vanne, Plomberie.manometre, Plomberie.goutte
local TUYAU = Plomberie.TUYAU
local TOUT = { "bois", "pierre", "metal", "terre", "toit", "mur" }
local DEMI = { "pierre", "metal", "terre", "toit", "mur" } -- garde les veines du bois

local OPTIONS = Config.Irrigation
local SORTIE = Reservoir.SORTIE
local H, GROS = SORTIE.Y, 1.1 -- la conduite principale : hauteur de son axe, diamètre
local R, Y, TETE = OPTIONS.ring, OPTIONS.pipe, OPTIONS.head
local LAITON = C.jaune:Lerp(C.orange, 0.4)
local OR = C.jaune:Lerp(C.orange, 0.12)

-- Matériel de chaque rang : diamètre du tuyau d'une parcelle, couleur des raccords, de la tête et de son bras
local RANGS = {
	{ tuyau = 0.34, raccord = LAITON, tete = LAITON, bras = C.acier },
	{ tuyau = 0.38, raccord = C.turquoise, tete = C.turquoise, bras = C.jaune },
	{ tuyau = 0.42, raccord = OR, tete = OR, bras = C.rouge },
}

local objets: { [string]: (any) -> () } = {}

----------------------------------------------------------------------------------------------------
-- Du réservoir à la route. Origine : la bride de sortie du réservoir, au sol ; l'eau va vers +X

-- Chambre des vannes : collecteur sur ses plots, dans son bac de pierre, avec son manomètre
function objets.chambre(m)
	m.lisse:pave(V(7.4, 0.5, 4.2), CF(3.9, 0.25, 0), clair(C.pierre, 0.05), { arete = 0.12, force = 0.6 })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(7.6, 0.5, 0.6), CF(3.9, 0.6, s * 2), C.pierre, { arete = 0.1 })
	end
	m.lisse:tube({ V(0.1, H, 0), V(8.2, H, 0) }, GROS, TUYAU, { pans = 8, uni = true })
	for _, x in { 1, 7 } do
		m.lisse:pave(V(0.6, 0.7, 1.4), CF(x, 0.7, 0), C.pierre, { arete = 0.08 })
	end
	bride(m, V(7.6, H, 0), COUCHE, GROS)
	manometre(m, CF(0.95, H + 0.4, 0), 0.8)
end

-- Une vanne du collecteur : une par rang de tuyaux
function objets.vanne(m)
	vanne(m, V(0, H, 0), GROS, 0.78)
end

-- Armoire du programmateur, au dernier rang : son cadran, sa goutte, et le panneau solaire qui la fait marcher. Face vers -Z
function objets.programmateur(m)
	for _, x in { -0.55, 0.55 } do
		m.lisse:pave(V(0.2, 3.1, 0.2), CF(x, 1.55, 0), C.fer, { uni = true })
	end
	local haut = CF(0, 3.7, 0) -- le milieu de l'armoire, au-dessus des volants
	m.lisse:pave(V(1.9, 1.7, 0.8), haut, C.turquoise, { arete = 0.1 })
	m.lisse:pave(V(2.1, 0.16, 1), haut * CF(0, 0.91, 0), sombre(C.turquoise, 0.2), { arete = 0.05, uni = true })
	m.lisse:pave(V(1.56, 1.36, 0.1), haut * CF(0, 0, -0.42), C.creme, { arete = 0.04, uni = true })
	local cadran = haut * CF(-0.3, 0.15, -0.48)
	m.lisse:cylindre(0.12, 0.86, cadran * DEVANT, C.encre, 12, { uni = true })
	m.lisse:cylindre(0.16, 0.66, cadran * DEVANT, C.neige, 12, { uni = true })
	for i, angle in { 0, 118 } do
		m.lisse:pave(V(0.08, if i == 1 then 0.28 else 0.2, 0.05), cadran * CF(0, 0, -0.1) * tourne(0, 0, angle) * CF(0, 0.1, 0), C.rouge, { uni = true })
	end
	goutte(m, haut * CF(0.42, 0.17, -0.5), 0.62)
	for i = -1, 1 do
		m.lisse:cylindre(0.12, 0.2, haut * CF(i * 0.36, -0.49, -0.5) * DEVANT, if i == 0 then C.jaune elseif i < 0 then C.rouge else C.bleu, 8, { uni = true })
	end
	-- Le panneau solaire, tourné vers le ciel
	m.lisse:pave(V(0.18, 0.9, 0.18), haut * CF(0, 1.35, 0.1), C.fer, { uni = true })
	local pan = haut * CF(0, 1.85, 0) * tourne(28, 0, 0)
	m.lisse:pave(V(2.5, 0.12, 1.6), pan, C.acier, { arete = 0.04, uni = true })
	for x = -1, 1 do
		for z = -1, 1, 2 do
			m.lisse:pave(V(0.72, 0.05, 0.66), pan * CF(x * 0.78, 0.07, z * 0.37), if (x + z) % 2 == 0 then C.bleu else clair(C.bleu, 0.12), { uni = true })
		end
	end
end

-- Conduite posée sur ses plots, longue de 1 : étirée à la pose
function objets.conduite(m)
	m.lisse:tube({ V(0, H, 0), V(1, H, 0) }, GROS, TUYAU, { pans = 8, uni = true })
end

-- Bouche où la conduite plonge sous le trottoir et la route : elle arrive de -X
function objets.bouche(m)
	m.lisse:pave(V(2.6, 0.9, 2.8), CF(1.1, 0.45, 0), C.pierre, { arete = 0.14, force = 0.6 })
	m.lisse:pave(V(2.9, 0.3, 3.1), CF(1.1, 0.95, 0), clair(C.pierre, 0.2), { arete = 0.09, uni = true })
	m.lisse:tube({ V(-0.6, H, 0), V(1.1, H, 0), V(1.1, 0.6, 0) }, GROS, TUYAU, { rayon = 0.7, segments = 3, pans = 8, uni = true })
	bride(m, V(-0.5, H, 0), COUCHE, GROS)
	for i = -1, 1 do
		m.lisse:pave(V(0.3, 0.1, 1.9), CF(1.91 + i * 0.36, 1.12, 0), C.fer, { uni = true })
	end
end

----------------------------------------------------------------------------------------------------
-- Autour d'une parcelle. Un côté se dessine le long de X, les cases vers -Z ; il sert aux quatre

-- Le long du tuyau : ses manchons, et les piquets qui le portent
local function ligne(m: any, rang: any, piquet: (number) -> ())
	m.lisse:tube({ V(-R, Y, 0), V(R, Y, 0) }, rang.tuyau, TUYAU, { pans = 7, uni = true })
	for i = -2, 2 do
		if i ~= 0 then
			m.lisse:cylindre(0.55, rang.tuyau * 1.5, CF(i * 7, Y, 0) * COUCHE, rang.raccord, 8, { uni = true })
			piquet(i * 7 + (if i > 0 then 2 else -2))
		end
	end
	-- Les départs vers les deux asperseurs, qui cachent aussi le raccord des coins
	m.lisse:cylindre(0.8, rang.tuyau * 1.6, CF(0, Y, 0) * COUCHE, rang.raccord, 8, { uni = true })
	m.lisse:cylindre(rang.tuyau * 1.9, rang.tuyau * 1.9, CF(R, Y, 0), rang.raccord, 8, { uni = true })
end

local TIGES: { (any, CFrame) -> () } = {
	-- Un piquet de bois, et le tuyau sanglé dessus
	function(m, at)
		m.lisse:tube({ at * V(0, Y, 0), at * V(0, TETE - 0.15, 0) }, 0.24, TUYAU, { pans = 6, uni = true })
		m.bois:pave(V(0.46, 2.7, 0.4), at * CF(0, 1.35, 0.32), C.boisClair, { arete = 0.08, axe = 2 })
		m.bois:pave(V(0.46, 0.22, 0.4), at * CF(0, 2.8, 0.32), C.bois, { haut = { 0.3, 0.3 }, uni = true })
		for _, y in { 1.5, 2.4 } do
			m.lisse:pave(V(0.54, 0.14, 0.72), at * CF(0, y, 0.17), C.fer, { uni = true })
		end
		m.lisse:cylindre(0.24, 0.42, at * CF(0, TETE - 0.26, 0), LAITON, 8, { uni = true })
	end,
	-- Un poteau d'acier et ses deux jambes de force
	function(m, at)
		m.lisse:cylindre(TETE - 0.2, 0.3, at * CF(0, (TETE - 0.2) / 2, 0), C.acier, 8, { uni = true })
		m.lisse:tour({ { 0.44, 0 }, { 0.4, 0.3 }, { 0.26, 0.42 } }, at, C.fer, { pans = 8, uni = true })
		for _, x in { -1, 1 } do
			m.lisse:tube({ at * V(x * 1.05, Y, 0), at * V(x * 0.1, 2.2, 0) }, 0.13, C.acier, { pans = 5, uni = true })
		end
		m.lisse:cylindre(0.36, 0.46, at * CF(0, 2.2, 0), C.turquoise, 8, { uni = true })
		m.lisse:cylindre(0.3, 0.5, at * CF(0, TETE - 0.26, 0), C.jaune, 8, { uni = true })
	end,
	-- Une colonne turquoise baguée d'or, sur son socle de pierre
	function(m, at)
		m.lisse:tour({ { 0.56, 0 }, { 0.5, 0.42 }, { 0, 0.46 } }, at, clair(C.pierre, 0.1), { pans = 8 })
		m.lisse:tour({ { 0.34, 0.4 }, { 0.3, 0.7 }, { 0.19, TETE - 0.35 } }, at, C.turquoise, { pans = 8 })
		for _, y in { 0.72, 1.7, 2.6 } do
			m.lisse:cylindre(0.16, 0.72 - y * 0.08, at * CF(0, y, 0), OR, 8, { uni = true })
		end
		m.lisse:tour({ { 0.18, TETE - 0.4 }, { 0.34, TETE - 0.22 }, { 0.34, TETE - 0.12 }, { 0, TETE - 0.1 } }, at, OR, { pans = 8, uni = true })
	end,
}

for i, rang in RANGS do
	objets["cote" .. i] = function(m)
		ligne(m, rang, function(x)
			if i == 1 then
				m.bois:pave(V(0.28, 1.2, 0.28), CF(x, 0.6, 0.26), C.boisClair, { axe = 2, arete = 0.05 })
				m.lisse:pave(V(0.16, 0.5, 0.62), CF(x, Y, 0.06), C.fer, { uni = true })
			else
				m.lisse:cylindre(Y, 0.16, CF(x, Y / 2, 0), if i == 2 then C.fer else OR, 6, { uni = true })
				m.lisse:cylindre(0.2, rang.tuyau * 1.35, CF(x, Y, 0) * COUCHE, C.fer, 8, { uni = true })
			end
		end)
		TIGES[i](m, CF(0, 0, 0))
		TIGES[i](m, CF(R, 0, 0) * tourne(0, 45, 0))
	end

	-- La tête, qui tourne autour de Y (voir client/Arrosage) : sa buse levée vers -Z, son bras et son contrepoids
	objets["tete" .. i] = function(m)
		local _, pitch = Calcul.jet(Config)
		m.lisse:tour({ { 0.24, -0.16 }, { 0.3, -0.04 }, { 0.3, 0.2 }, { 0.16, 0.4 }, { 0, 0.42 } }, DEBOUT, rang.tete, { pans = 8, uni = true })
		local buse = CF(0, 0.06, 0) * tourne(pitch, 0, 0)
		m.lisse:tour({ { 0.2, 0 }, { 0.13, 0.95 }, { 0.2, 0.96 }, { 0.2, 1.16 }, { 0, 1.16 } }, buse * DEVANT, rang.tete, { pans = 8, uni = true })
		m.lisse:cylindre(0.12, 0.27, buse * CF(0, 0, -1.12) * DEVANT, if i == 3 then C.rouge else C.fer, 8, { uni = true })
		-- Le bras qui bat, au-dessus, et son contrepoids à l'arrière
		m.lisse:pave(V(0.13, 0.12, 1.5), CF(0, 0.5, 0.16) * tourne(8, 0, 0), rang.bras, { uni = true })
		m.lisse:pave(V(0.34, 0.4, 0.3), CF(0, 0.44, 0.88), rang.bras, { arete = 0.06, uni = true })
		m.lisse:pave(V(0.34, 0.26, 0.1), CF(0, 0.62, -0.6) * tourne(-24, 0, 0), rang.bras, { uni = true })
		m.lisse:cylindre(0.2, 0.2, CF(0, 0.52, 0), C.fer, 6, { uni = true })
		if i == 3 then
			-- Une seconde buse, plus courte, dans l'autre sens
			m.lisse:tour({ { 0.13, 0 }, { 0.1, 0.55 }, { 0.15, 0.56 }, { 0, 0.66 } }, CF(0, 0.06, 0) * tourne(pitch, 180, 0) * DEVANT, rang.tete, { pans = 7, uni = true })
		end
	end

	-- Où l'eau sort de terre, au bord de l'allée : regard de pierre, colonne et vanne. La route est vers -X
	objets["entree" .. i] = function(m)
		m.lisse:pave(V(1.06, 0.5, 2.2), CF(0, 0.25, 0), C.pierre, { arete = 0.1 })
		m.lisse:pave(V(0.9, 0.14, 1.9), CF(0, 0.55, 0), clair(C.pierre, 0.2), { arete = 0.05, uni = true })
		m.lisse:cylindre(1.9, 0.62, CF(0, 1.4, 0), TUYAU, 8, { uni = true })
		m.lisse:cylindre(1.1, rang.tuyau * 1.6, CF(0, Y, 0) * DEVANT, rang.raccord, 8, { uni = true })
		m.lisse:cylindre(0.4, 0.86, CF(0, 0.82, 0), Plomberie.BRIDE, 8, { uni = true })
		m.lisse:tour({ { 0.4, 1.7 }, { 0.52, 1.85 }, { 0.52, 2.3 }, { 0.3, 2.5 }, { 0, 2.5 } }, DEBOUT, C.turquoise, { pans = 8, uni = true })
		m.lisse:cylindre(0.4, 0.2, CF(0, 2.62, 0), C.acier, 5, { uni = true })
		Annexes.volant(m.lisse, CF(0, 2.86, 0), 0.66, C.rouge)
		if i >= 2 then
			manometre(m, CF(-0.42, 1.55, 0) * tourne(0, 90, 0), 0.5)
		end
		if i == 3 then
			-- Le petit programmateur de la rangée, sur son mât, face à l'allée
			m.lisse:cylindre(3.3, 0.16, CF(0, 1.65, 0.86), C.fer, 6, { uni = true })
			local boite = CF(0, 2.5, 0.86) * tourne(0, 90, 0)
			m.lisse:pave(V(0.8, 0.86, 0.44), boite, C.turquoise, { arete = 0.07, uni = true })
			m.lisse:pave(V(0.62, 0.66, 0.06), boite * CF(0, 0, -0.23), C.creme, { uni = true })
			goutte(m, boite * CF(0, 0, -0.25), 0.44)
			local pan = CF(0, 3.42, 0.86) * tourne(0, 90, 0) * tourne(28, 0, 0)
			m.lisse:pave(V(1.2, 0.1, 0.86), pan, C.acier, { arete = 0.03, uni = true })
			for x = -1, 1, 2 do
				m.lisse:pave(V(0.5, 0.05, 0.7), pan * CF(x * 0.28, 0.06, 0), C.bleu, { uni = true })
			end
		end
	end
end

-- D'une parcelle à sa voisine, au-dessus des deux cadres : le tuyau, son plot de pierre et sa vanne. Le long de X
function objets.pont(m)
	local half = (Config.Farm.parcels[2][1] - Config.Farm.parcels[1][1]) / 2 - R
	m.lisse:tube({ V(-half, Y, 0), V(half, Y, 0) }, 0.42, TUYAU, { pans = 7, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:cylindre(1, 0.62, CF(s * half, Y, 0) * DEVANT, C.turquoise, 8, { uni = true })
	end
	m.lisse:pave(V(0.9, 0.62, 1), CF(0, 0.31, 0), C.pierre, { arete = 0.1 })
	vanne(m, V(0, Y, 0), 0.5, 0.42)
end

-- L'eau qui entre dans un bâtiment : elle sort de terre dans un regard, passe une vanne et traverse le mur. Le mur est en z = 0
function objets.branchement(m)
	m.lisse:pave(V(1.9, 0.5, 1.7), CF(0, 0.25, -1.75), C.pierre, { arete = 0.12 })
	m.lisse:pave(V(1.6, 0.16, 1.4), CF(0, 0.55, -1.75), clair(C.pierre, 0.2), { arete = 0.05, uni = true })
	m.lisse:tube({ V(0, 0.3, -1.75), V(0, 2.5, -1.75), V(0, 2.5, 0.5) }, 0.62, TUYAU, { rayon = 0.6, segments = 3, pans = 8, uni = true })
	bride(m, V(0, 1.3, -1.75), DEBOUT, 0.62)
	bride(m, V(0, 2.5, -0.62), DEVANT, 0.62)
	m.lisse:cylindre(0.2, 1.25, CF(0, 2.5, -0.1) * DEVANT, Plomberie.BRIDE, 10, { uni = true })
	-- La vanne, sur le montant, son volant face au joueur
	m.lisse:cylindre(0.8, 0.86, CF(0, 0.98, -1.75), C.turquoise, 8, { uni = true })
	m.lisse:cylindre(0.7, 0.2, CF(0, 0.98, -2.3) * DEVANT, C.acier, 5, { uni = true })
	Annexes.volant(m.lisse, CF(0, 0.98, -2.62) * DEVANT, 0.58, C.rouge)
end

----------------------------------------------------------------------------------------------------
-- Pose

local function poser(parent: Instance, name: string, cf: CFrame, options: { [string]: any }?): { [string]: BasePart }
	local settings: { [string]: any } = if options then table.clone(options) else {}
	settings.fondre = settings.fondre or TOUT
	return Bloc.moule(parent, "irrigation:" .. name, cf, objets[name], settings)
end

-- rank : rang des tuyaux ; count : parcelles arrosées, dans l'ordre d'achat
function Irrigation.build(model: Instance, base: CFrame, rank: number, count: number)
	local farm = Config.Farm
	local tank = farm.buildings.tank.at
	local ferme = base * CF(-tank[1], 0, -tank[2])
	local depart = base * CF(SORTIE.X, 0, SORTIE.Z)
	poser(model, "chambre", depart)
	for i = 1, rank do
		poser(model, "vanne", depart * CF(1 + i * 1.75, 0, 0))
	end
	if rank >= #RANGS then
		poser(model, "programmateur", depart * CF(4.5, 0.5, 1.55))
	end
	-- Jusqu'au bord du trottoir
	local from, to = 7.9, -farm.laneWidth / 2 - farm.sidewalk - 3.2 - tank[1] - SORTIE.X
	poser(model, "conduite", depart * CF(from, 0, 0), { etire = V(to - from, 1, 1) })
	poser(model, "bouche", depart * CF(to, 0, 0))

	local heads = Calcul.asperseurs(Config)
	for p = 1, count do
		local spot, before = farm.parcels[p], farm.parcels[p - 1]
		local centre = ferme * CF(spot[1], 0, spot[2])
		local ring = Bloc.model(model, "Arrosage" .. p)
		ring.WorldPivot = centre
		if before and before[2] == spot[2] then
			poser(ring, "pont", centre * CF((before[1] - spot[1]) / 2, 0, OPTIONS.entry))
		else
			poser(ring, "entree" .. rank, centre * CF(-R, 0, OPTIONS.entry))
		end
		for side = 0, 3 do
			poser(ring, "cote" .. rank, centre * tourne(0, side * 90, 0) * CF(0, 0, R), { fondre = if rank == 1 then DEMI else TOUT, ombre = false })
		end
		for i, head in heads do
			local parts = poser(ring, "tete" .. rank, centre * CF(head.x, TETE, head.z) * tourne(0, head.turn, 0), { ombre = false, mobile = true })
			if parts.lisse then
				parts.lisse.Name = "Tete" .. i
			end
		end
		ring:AddTag("Arrosage")
	end
end

-- cf : au pied du mur que l'eau traverse, face vers -Z
function Irrigation.branchement(model: Instance, cf: CFrame)
	poser(model, "branchement", cf)
end

return Irrigation
