-- Le magasin de véhicules du village : une concession de campagne. Au milieu, sous un grand porche, le comptoir du vendeur ;
-- à gauche en arrivant (+X), le hall d'exposition vitré ; à droite (-X), l'atelier ouvert ; devant, le parc et la pompe à
-- essence ; au-dessus du toit flotte le dirigeable. Tous les véhicules de Config.VehicleOrder y sont exposés, chacun avec
-- son étiquette. base : au sol, au centre du lieu, façade vers -Z ; la route arrive en face du comptoir.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Icone = require(ReplicatedStorage.Shared.Icone)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Jardins = require(script.Parent.Jardins)
local Marquage = require(script.Parent.Marquage)
local Personnage = require(script.Parent.Personnage)
local Roues = require(script.Parent.Roues)
local Vehicules = require(script.Parent.Vehicules)
local Voirie = require(script.Parent.Voirie)

local Concession = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT
local UP = Vector3.yAxis

local SOL = Config.Ground.road -- dessus du parc
local F = 0.5 -- plancher du bâtiment
local AVANT, DOS = 3.5, 20 -- façade et mur du fond
local MILIEU = (AVANT + DOS) / 2
local COTE = 24 -- demi-largeur du bâtiment
local PORCHE = 8.5 -- demi-largeur du porche
local SEUIL = -2.6 -- devant du porche
local MURS = 9.8 -- haut des murs
local BAIE = 8.4 -- haut des ouvertures
local FOND = 9.6 -- mur derrière le vendeur

local BOIS = C.boisSombre -- charpente
local PLANCHES = C.creme:Lerp(C.jaune, 0.1) -- bardage peint
local ENDUIT = clair(C.creme, 0.3) -- murs du dedans
local ROUGE = C.rouge
local TOIT = C.bleu:Lerp(C.encre, 0.32):Lerp(C.pierre, 0.14)
local LAITON = C.jaune:Lerp(C.orange, 0.3)
local PIERRES = { C.pierre, clair(C.pierre, 0.14), sombre(C.pierre, 0.09), C.pierre:Lerp(C.creme, 0.35) }
local FANIONS = { C.rouge, C.jaune, C.bleu, C.feuille, C.orange }
local DEMI_TOUR = tourne(0, 180, 0)

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

-- Contour rond ou ovale, à n côtés
local function ovale(width: number, height: number, n: number): { Vector2 }
	local points = {}
	for i = 0, n - 1 do
		local a = i * math.pi * 2 / n
		points[i + 1] = P(math.cos(a) * width / 2, math.sin(a) * height / 2)
	end
	return points
end

-- Rectangle posé à plat, vu du dessus
local function plat(couche: any, x0: number, x1: number, z0: number, z1: number, y: number, color: Color3)
	couche:face({ V(x0, y, z0), V(x1, y, z0), V(x1, y, z1), V(x0, y, z1) }, UP, color)
end

----------------------------------------------------------------------------------------------------
-- Gros œuvre

-- Grosses pierres au pied d'un mur. cf : au pied, au milieu, face vers -Z
local function pierres(m: any, width: number, height: number, cf: CFrame, seed: number)
	local n = math.max(1, math.round(width / 1.9))
	for i = 0, n - 1 do
		m.pierre:carreau(V(width / n - 0.05, height - (i * 5 % 3) * 0.04, 0.5), cf * CF(-width / 2 + (i + 0.5) * width / n, height / 2, 0), choix(PIERRES, i * 3 + seed), { arete = 0.12, cotes = true, force = 0.7 })
	end
end

-- Pan de mur : pierres au pied, bardage dehors, enduit et lambris dedans. cf : au pied, au milieu, dehors vers -Z
local function pan(m: any, width: number, cf: CFrame, seed: number)
	pierres(m, width, 1.5, cf * CF(0, 0, -0.1), seed)
	Batir.bardage(m.mur, width, MURS - 1.45, cf, PLANCHES, { y = 1.45, graine = seed })
	m.mur:pave(V(width, MURS, 0.3), cf * CF(0, MURS / 2, 0.34), ENDUIT, { force = 0.3 })
	Batir.planches(m.bois, width, 2.6, cf * CF(0, 0, 0.62) * DEMI_TOUR, C.boisClair, { large = 1 })
	m.bois:pave(V(width, 0.24, 0.3), cf * CF(0, 2.7, 0.62), BOIS, { axe = 1, uni = true })
end

-- Vitrine : allège de pierre, cadre crème, un grand carreau et quatre petits au-dessus. cf : au pied, au milieu de la baie
local function vitrine(m: any, width: number, cf: CFrame, seed: number)
	pierres(m, width, 1.25, cf * CF(0, 0, -0.1), seed)
	m.pierre:pave(V(width, 1.2, 0.5), cf * CF(0, 0.6, 0.25), sombre(C.pierre, 0.1), { uni = true })
	m.bois:pave(V(width, 0.26, 1.1), cf * CF(0, 1.38, 0), C.creme, { axe = 1, arete = 0.07, uni = true })
	local low, high, bar = 1.5, BAIE, 6.7
	m.verre:pave(V(width - 0.3, high - low, 0.12), cf * CF(0, (low + high) / 2, 0.05), C.vitre, { uni = true })
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.32, high - low, 0.42), cf * CF(s * (width / 2 - 0.16), (low + high) / 2, 0.05), C.creme, { axe = 2, arete = 0.06, uni = true })
	end
	for _, y in { bar, high - 0.14 } do
		m.bois:pave(V(width - 0.5, 0.24, 0.36), cf * CF(0, y, 0.05), C.creme, { axe = 1, arete = 0.05, uni = true })
	end
	local n = math.round(width / 1.25)
	for i = 1, n - 1 do
		m.bois:pave(V(0.14, high - bar - 0.2, 0.26), cf * CF(-width / 2 + i * width / n, (high + bar) / 2, 0.05), C.creme, { uni = true })
	end
end

-- Poteau de la charpente, du sol au haut des murs
local function montant(m: any, x: number, z: number, thick: number?)
	local t = thick or 0.8
	m.bois:pave(V(t, MURS - F - 0.5, t), CF(x, (MURS + F - 0.5) / 2, z), BOIS, { axe = 2, arete = 0.12, force = 0.5 })
	m.pierre:pave(V(t + 0.4, 0.5, t + 0.4), CF(x, F + 0.2, z), C.pierre, { arete = 0.09 })
end

local function ossature(m: any)
	-- Dalle du bâtiment et parvis du porche
	Batir.soubassement(m, COTE * 2, DOS - AVANT, F, CF(0, 0, MILIEU), { saillie = 0.45, pas = 2.6 })
	m.pierre:pave(V(PORCHE * 2 + 1.6, F, AVANT - SEUIL + 1), CF(0, F / 2, (AVANT + SEUIL) / 2 - 0.4), sombre(C.pierre, 0.15), { arete = 0.09, uni = true })
	for i = 0, 6 do
		for k = 0, 2 do
			local w, d = 18.4 / 7, 2.2
			m.pierre:carreau(V(w - 0.06, d - 0.06, 0.1), CF(-9.2 + (i + 0.5) * w, F + 0.03, SEUIL + 0.3 + k * d) * tourne(90, 0, 0), if (i * 2 + k * 3) % 5 == 0 then C.brique:Lerp(C.creme, 0.2) else choix(PIERRES, i * 3 + k * 5 + 1), { arete = 0.04, uni = true })
		end
	end

	-- Mur du fond, murs des deux bouts
	for i, x in { -18, -6, 6, 18 } do
		pan(m, 12, CF(x, 0, DOS) * DEMI_TOUR, i)
	end
	for i, x in { -18.5, 0, 18.5 } do
		Batir.fenetre(m, CF(x, 5.6, DOS) * DEMI_TOUR, 3.2, 3, { carreaux = { 3, 2 }, fleurs = i * 2 })
	end
	Batir.porte(m, CF(9.4, F, DOS) * DEMI_TOUR, 3, 6.4, { bois = ROUGE, saillie = 0.4, vitre = true, marche = true })
	for _, s in { -1, 1 } do
		-- Repère de ce mur : dehors vers -Z, son X va de la façade vers le fond (à droite) ou l'inverse
		local wall = CF(s * COTE, 0, MILIEU) * tourne(0, -90 * s, 0)
		for _, t in { -1, 1 } do
			pan(m, 4.7, wall * CF(t * 5.9, 0, 0), s + t + 3)
			montant(m, s * COTE, MILIEU + t * 3.6)
			montant(m, s * COTE, MILIEU + t * 8.25)
		end
		vitrine(m, 6.5, wall, 2)
		m.mur:pave(V(6.6, MURS - BAIE, 0.6), wall * CF(0, (MURS + BAIE) / 2, 0.2), PLANCHES, { uni = true })
	end

	-- Hall : deux vitrines et une double porte ouverte
	for i, x in { 8.9, 13.7, 18.8 } do
		montant(m, x, AVANT, if i == 1 then 1 else 0.7)
	end
	vitrine(m, 4.1, CF(11.4, 0, AVANT), 1)
	vitrine(m, 4.5, CF(21.4, 0, AVANT), 4)
	m.bois:pave(V(5.1, 0.12, 1.1), CF(16.25, F + 0.02, AVANT), BOIS, { arete = 0.04, uni = true })
	for _, s in { -1, 1 } do
		local leaf = CF(16.25 + s * 2.2, F, AVANT - 0.3) * tourne(0, s * 78, 0) * CF(-s * 1.1, 0, 0)
		m.bois:pave(V(2.15, 1.9, 0.24), leaf * CF(0, 1.05, 0), ROUGE, { arete = 0.06, uni = true })
		m.bois:carreau(V(1.4, 1.1, 0.1), leaf * CF(0, 1.05, -0.12), clair(ROUGE, 0.15), { arete = 0.08, uni = true })
		m.bois:carreau(V(1.4, 1.1, 0.1), leaf * CF(0, 1.05, 0.12) * DEMI_TOUR, clair(ROUGE, 0.15), { arete = 0.08, uni = true })
		m.verre:pave(V(1.8, 4.9, 0.08), leaf * CF(0, 4.6, 0), C.vitre, { uni = true })
		for _, t in { -1, 1 } do
			m.bois:pave(V(0.24, 7.4, 0.28), leaf * CF(t * 0.98, 3.75, 0), C.creme, { axe = 2, uni = true })
			m.metal:tube({ leaf * V(-s * 0.72, 2.6, t * 0.32), leaf * V(-s * 0.72, 4, t * 0.32) }, 0.13, LAITON, { pans = 5, uni = true })
		end
		for _, y in { 2.1, 4.6, 7.2 } do
			m.bois:pave(V(1.8, 0.24, 0.26), leaf * CF(0, y, 0), C.creme, { axe = 1, uni = true })
		end
	end

	-- Atelier : une grande baie et le tambour de son rideau
	for _, x in { -8.9, -10.7, -22.3 } do
		montant(m, x, AVANT, if x == -8.9 then 1 else 0.7)
	end
	pan(m, 1.1, CF(-9.75, 0, AVANT), 2)
	pan(m, 1, CF(-23.2, 0, AVANT), 3)
	m.metal:carreau(V(11, 0.6, 0.2), CF(-16.5, BAIE - 0.2, AVANT + 0.4), ROUGE, { arete = 0.1, cotes = true, uni = true })
	m.metal:cylindre(11.4, 1.5, CF(-16.5, BAIE + 0.35, AVANT + 1.2) * COUCHE, sombre(ROUGE, 0.15), 8, { uni = true })
	for _, x in { -22, -11 } do
		m.metal:pave(V(0.26, BAIE - F, 0.34), CF(x, (BAIE + F) / 2, AVANT + 0.45), C.acier, { uni = true })
	end

	-- Linteaux et bandeau au-dessus des baies
	for _, s in { -1, 1 } do
		local x, w = s * (COTE + PORCHE) / 2, COTE - PORCHE
		m.bois:pave(V(w + 0.6, 0.7, 0.9), CF(x, BAIE + 0.35, AVANT), BOIS, { axe = 1, arete = 0.12, force = 0.4 })
		m.mur:pave(V(w, MURS - BAIE - 0.9, 0.4), CF(x, (MURS + BAIE + 0.3) / 2, AVANT + 0.1), PLANCHES, { uni = true })
		-- Refend entre l'accueil et l'aile, percé d'un passage
		m.mur:pave(V(0.5, MURS, DOS - 9), CF(s * PORCHE, MURS / 2, (DOS + 9) / 2), ENDUIT, { force = 0.3 })
		m.mur:pave(V(0.5, MURS - 8, 9 - AVANT), CF(s * PORCHE, (MURS + 8) / 2, (AVANT + 9) / 2), ENDUIT, { uni = true })
		m.bois:pave(V(0.8, 0.5, 9.4 - AVANT), CF(s * PORCHE, 7.95, (AVANT + 9) / 2), BOIS, { axe = 3, arete = 0.08, uni = true })
		m.bois:pave(V(0.8, 7.6, 0.5), CF(s * PORCHE, F + 3.8, 9.1), BOIS, { axe = 2, arete = 0.08, uni = true })
	end

	-- Porche : poteaux de pierre et de bois, poutres, jambes de force, plafond
	for _, s in { -1, 1 } do
		local x = s * 8.1
		m.pierre:pave(V(1.9, 2.4, 1.9), CF(x, F + 1.2, SEUIL + 0.5), C.pierre, { arete = 0.16, force = 0.6 })
		for f, face in Batir.faces(1.9, 1.9, CF(x, F, SEUIL + 0.5)) do
			Batir.briques(m.pierre, { { -0.36, 0.5 }, { 0.36, 1.02 }, { -0.3, 1.56 }, { 0.32, 2.06 } }, face[1] :: CFrame, choix(PIERRES, f), Vector2.new(0.9, 0.44))
		end
		m.pierre:pave(V(2.3, 0.34, 2.3), CF(x, F + 2.5, SEUIL + 0.5), clair(C.pierre, 0.2), { arete = 0.1 })
		Batir.poteau(m, CF(x, F + 2.6, SEUIL + 0.5), MURS - F - 2, 1, BOIS, { socle = false, jambes = { s * 90, 0, 180 }, jambe = 1.7 })
		m.bois:pave(V(0.9, 0.9, AVANT - SEUIL + 0.8), CF(x, MURS + 0.4, (AVANT + SEUIL) / 2), BOIS, { axe = 3, arete = 0.12, uni = true })
	end
	m.bois:pave(V(17, 1, 0.9), CF(0, MURS + 0.4, SEUIL + 0.5), BOIS, { axe = 1, arete = 0.14, uni = true })
	m.bois:face({ V(-8.4, MURS + 0.2, SEUIL), V(8.4, MURS + 0.2, SEUIL), V(8.4, MURS + 0.2, FOND), V(-8.4, MURS + 0.2, FOND) }, -UP, C.boisClair)
	for i = 0, 4 do
		m.bois:pave(V(17, 0.4, 0.5), CF(0, MURS + 0.05, -0.4 + i * 2.3), C.bois, { axe = 1, uni = true })
	end
end

local function toiture(m: any)
	Batir.comble(m, COTE * 2, DOS - AVANT, MURS, { { 0, 5.8 }, { 9.6, 0 } }, CF(0, 0, MILIEU), Batir.BLANC, { debord = 1, large = 1.8, rangs = 6, noue = { 10, 1.3 }, pignon = { m.mur, PLANCHES }, planche = 1.4 })
	Batir.comble(m, 13.4, 17, MURS + 0.8, { { 0, 7.4 }, { 9.9, 0 } }, CF(0, 0, SEUIL + 6.9) * tourne(0, 90, 0), Batir.BLANC, { debord = 0.9, large = 1.7, rangs = 6, rive = 0.8, pignon = { m.mur, PLANCHES }, planche = 1.4 })
	-- Lucarnes de l'étage, une par aile
	for _, x in { -16.4, 16.4 } do
		Batir.lucarne(m, CF(x, MURS + 1.5, AVANT + 1.2), 3.4, 2.4, 4, PLANCHES, Batir.BLANC)
	end
	-- Cheminée du poêle de l'atelier
	Batir.cheminee(m, CF(-20.4, 11, 15), V(1.7, 5.4, 1.7), C.brique, 2)
end

----------------------------------------------------------------------------------------------------
-- Enseigne et accueil

-- L'emblème de la maison : une roue et deux épis. cf : au centre, face vers -Z ; r : rayon de la roue
local function embleme(m: any, cf: CFrame, r: number)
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

-- Panneau de l'enseigne : fond rouge, cadre crème, ampoules tout autour. cf : au centre, face vers -Z
local function panneau(m: any, cf: CFrame, width: number, height: number)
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

local ENSEIGNE = { 12.4, 2.5, 10.9 } -- largeur, hauteur et altitude du panneau au-dessus du porche

local function enseigne(m: any)
	panneau(m, CF(0, ENSEIGNE[3], SEUIL - 0.65), ENSEIGNE[1], ENSEIGNE[2])
	for _, s in { -1, 1 } do
		-- Col de cygne et son abat-jour, au-dessus du panneau
		local x = s * 4.1
		m.metal:tube({ V(x, 13.1, SEUIL), V(x, 13.8, SEUIL - 0.7), V(x, 13.7, SEUIL - 1.7), V(x, 13.1, SEUIL - 2) }, 0.16, C.fer, { pans = 5, uni = true })
		m.metal:tour({ { 0.62, -0.42 }, { 0.42, -0.1 }, { 0.14, 0.12 }, { 0, 0.14 } }, CF(x, 13, SEUIL - 2.05) * tourne(-18, 0, 0), C.sapin, { pans = 8, ouvert = true, uni = true })
		m.lumiere:losange(V(0.42, 0.42, 0.42), CF(x, 12.7, SEUIL - 1.98), C.lampe, { uni = true })
	end
	embleme(m, CF(0, 14.35, SEUIL - 0.4), 1.62)
	-- Lanternes des poteaux
	for _, s in { -1, 1 } do
		Batir.lanterne(m, CF(s * 8.1, 6.6, SEUIL - 0.02), 1.2)
	end
end

-- Trousseau pendu à un clou : anneau, clé et son étiquette de couleur
local function cle(m: any, cf: CFrame, color: Color3)
	m.lisse:losange(V(0.14, 0.14, 0.2), cf, LAITON, { uni = true })
	m.lisse:pave(V(0.3, 0.42, 0.07), cf * CF(0, -0.36, -0.06), color, { arete = 0.02, uni = true })
	m.lisse:pave(V(0.09, 0.4, 0.05), cf * CF(0.08, -0.76, -0.06), clair(C.acier, 0.25), { uni = true })
end

-- Coupe gagnée à la foire
local function coupe(m: any, cf: CFrame, size: number)
	m.lisse:pave(V(0.6, 0.3, 0.6) * size, cf * CF(0, 0.15 * size, 0), C.boisSombre, { arete = 0.05, uni = true })
	m.lisse:tour({ { 0.22 * size, 0.3 * size }, { 0.08 * size, 0.46 * size }, { 0.08 * size, 0.62 * size }, { 0.36 * size, 0.86 * size }, { 0.42 * size, 1.3 * size }, { 0.34 * size, 1.3 * size }, { 0, 0.95 * size } }, cf, LAITON, { pans = 8, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:tube({ cf * (V(s * 0.38, 1.2, 0) * size), cf * (V(s * 0.66, 1.14, 0) * size), cf * (V(s * 0.6, 0.86, 0) * size), cf * (V(s * 0.3, 0.8, 0) * size) }, 0.08 * size, LAITON, { pans = 4, uni = true })
	end
end

-- Suspension d'atelier : câble, abat-jour émaillé et ampoule. at : en haut du câble
local function suspension(m: any, at: Vector3, drop: number, color: Color3)
	m.lisse:tube({ at, at - V(0, drop, 0) }, 0.08, C.fer, { pans = 3, uni = true, ouvert = true })
	local lamp = CF(at - V(0, drop, 0))
	m.lisse:tour({ { 0.95, -0.55 }, { 0.8, -0.3 }, { 0.3, -0.02 }, { 0.2, 0.2 }, { 0, 0.24 } }, lamp, color, { pans = 10, ouvert = true, uni = true })
	m.lisse:tour({ { 0.93, -0.54 }, { 0.28, -0.04 }, { 0, 0 } }, lamp, C.creme, { pans = 10, ouvert = true, uni = true })
	m.lumiere:boule(V(0.5, 0.5, 0.5), lamp * CF(0, -0.42, 0), C.lampe, "boule", { finesse = 0 })
end

local COMPTOIR = { 9.4, 3.3, 3.9 } -- largeur, hauteur au-dessus du plancher, et sa place

local function accueil(m: any)
	-- Comptoir : caissons, corniche, plateau bordé de laiton et repose-pieds
	local w, h, z = COMPTOIR[1], COMPTOIR[2], COMPTOIR[3]
	m.bois:pave(V(w - 0.5, h, 1.7), CF(0, F + h / 2, z), C.bois, { uni = true, force = 0.6 })
	m.bois:pave(V(w + 0.1, 0.5, 2.1), CF(0, F + 0.25, z), BOIS, { arete = 0.09, uni = true })
	for i = 0, 3 do
		local x = -w / 2 + 0.2 + (i + 0.5) * (w - 0.4) / 4
		local wide = (w - 0.4) / 4 - 0.34
		m.bois:carreau(V(wide, 2.1, 0.24), CF(x, F + 1.72, z - 0.96), ROUGE, { arete = 0.16, uni = true })
		m.bois:carreau(V(wide - 0.6, 1.5, 0.14), CF(x, F + 1.72, z - 1.08), clair(ROUGE, 0.14), { arete = 0.05, uni = true })
	end
	for i = 0, 4 do
		m.bois:pave(V(0.3, 2.5, 0.34), CF(-w / 2 + 0.2 + i * (w - 0.4) / 4, F + 1.75, z - 0.94), BOIS, { axe = 2, arete = 0.05, uni = true })
	end
	m.bois:pave(V(w + 0.9, 0.36, 2.7), CF(0, F + h + 0.06, z - 0.05), C.boisClair, { axe = 1, arete = 0.11, uni = true })
	m.lisse:pave(V(w + 0.96, 0.12, 0.1), CF(0, F + h + 0.02, z - 1.42), LAITON, { uni = true })
	m.lisse:tube({ V(-w / 2, F + 0.72, z - 1.5), V(w / 2, F + 0.72, z - 1.5) }, 0.2, LAITON, { pans = 6, uni = true })
	for _, x in { -w / 2 + 0.4, 0, w / 2 - 0.4 } do
		m.lisse:tube({ V(x, F + 0.72, z - 1.5), V(x, F + 0.5, z - 0.9) }, 0.14, LAITON, { pans = 4, uni = true, ouvert = true })
	end

	-- Dessus : sonnette, registre ouvert, camion miniature sur son socle, lampe de bureau
	local top = CF(0, F + h + 0.24, z)
	m.lisse:tour({ { 0.34, 0 }, { 0.34, 0.1 }, { 0.28, 0.12 }, { 0.24, 0.3 }, { 0, 0.4 } }, top * CF(1.3, 0, -0.75), LAITON, { pans = 9, uni = true })
	m.lisse:losange(V(0.14, 0.2, 0.14), top * CF(1.3, 0.46, -0.75), C.fer, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.95, 0.14, 1.25), top * CF(-1.2 + s * 0.48, 0.12, -0.3) * tourne(0, 0, s * 6), C.creme, { arete = 0.03, uni = true })
		for i = 0, 3 do
			m.lisse:pave(V(0.62, 0.02, 0.07), top * CF(-1.2 + s * 0.48, 0.2 + s * 0, -0.7 + i * 0.24) * tourne(0, 0, s * 6), C.cuir, { uni = true })
		end
	end
	m.lisse:pave(V(2.1, 0.08, 1.4), top * CF(-1.2, 0.03, -0.3), ROUGE, { uni = true })
	m.lisse:tube({ top * V(-0.35, 0.18, -0.75), top * V(-0.05, 0.62, -0.5) }, 0.1, C.bleu, { pans = 4, uni = true })
	m.bois:pave(V(2.5, 0.22, 1.2), top * CF(3.3, 0.11, -0.25) * tourne(0, 14, 0), BOIS, { arete = 0.06, uni = true })
	do
		-- Le camion miniature
		local toy = top * CF(3.3, 0.22, -0.25) * tourne(0, 104, 0)
		m.lisse:pave(V(0.72, 0.62, 0.62), toy * CF(0, 0.52, -0.62), ROUGE, { arete = 0.1, haut = { 0.86, 0.8 }, uni = true })
		m.lisse:pave(V(0.62, 0.26, 0.5), toy * CF(0, 0.62, -0.68), C.vitre, { uni = true })
		m.lisse:pave(V(0.76, 0.16, 1.9), toy * CF(0, 0.22, -0.02), C.fer, { uni = true })
		m.lisse:pave(V(0.78, 0.6, 1.1), toy * CF(0, 0.56, 0.36), C.creme, { arete = 0.04, uni = true })
		for _, at in { -0.62, 0.62 } do
			m.lisse:cylindre(0.92, 0.42, toy * CF(0, 0.2, at) * COUCHE, Roues.GOMME, 8, { uni = true })
		end
	end
	m.lisse:tour({ { 0.4, 0 }, { 0.4, 0.12 }, { 0, 0.16 } }, top * CF(-3.6, 0, 0.1), C.sapin, { pans = 8, uni = true })
	m.lisse:tube({ top * V(-3.6, 0.1, 0.1), top * V(-3.7, 0.9, 0.25), top * V(-3.5, 1.5, -0.2) }, 0.1, LAITON, { pans = 4, uni = true })
	m.lisse:tour({ { 0.5, -0.3 }, { 0.32, 0.02 }, { 0, 0.12 } }, top * CF(-3.45, 1.5, -0.35) * tourne(16, 0, 0), C.sapin, { pans = 8, ouvert = true, uni = true })
	m.lumiere:losange(V(0.4, 0.3, 0.4), top * CF(-3.42, 1.3, -0.4), C.lampe, { uni = true })

	-- Mur du fond : lambris, tableau des clés au milieu, coupes d'un côté, horloge et diplôme de l'autre
	local wall = CF(0, F, FOND)
	m.mur:pave(V(PORCHE * 2, MURS - F, 0.4), wall * CF(0, (MURS - F) / 2, 0.2), ENDUIT, { force = 0.3 })
	Batir.planches(m.bois, PORCHE * 2, 3.2, wall * CF(0, 0, -0.1), C.bois, { large = 1.05 })
	m.bois:pave(V(PORCHE * 2, 0.26, 0.44), wall * CF(0, 3.3, -0.12), BOIS, { axe = 1, arete = 0.06, uni = true })
	m.bois:pave(V(6.4, 3, 0.24), wall * CF(0, 6.3, -0.14), BOIS, { arete = 0.08, uni = true })
	m.bois:pave(V(5.9, 2.5, 0.2), wall * CF(0, 6.3, -0.2), C.boisClair, { uni = true })
	for row = 0, 1 do
		for i = 0, 7 do
			if (i * 3 + row * 5) % 7 ~= 2 then
				cle(m, wall * CF(-2.45 + i * 0.7, 7.2 - row * 1.15, -0.34), choix({ C.rouge, C.jaune, C.bleu, C.feuille, C.orange, C.creme }, i * 5 + row * 2))
			end
		end
	end
	for k = 0, 1 do
		m.bois:pave(V(3.8, 0.2, 1), wall * CF(5.9, 4.6 + k * 1.9, -0.5), C.boisClair, { axe = 1, arete = 0.05, uni = true })
		for _, s in { -1, 1 } do
			m.bois:pave(V(0.18, 0.7, 0.7), wall * CF(5.9 + s * 1.5, 4.2 + k * 1.9, -0.4), BOIS, { uni = true })
		end
	end
	coupe(m, wall * CF(4.8, 4.7, -0.55), 0.95)
	coupe(m, wall * CF(6.9, 4.7, -0.55), 0.8)
	coupe(m, wall * CF(5.8, 6.6, -0.55), 1.15)
	-- Casques, sur l'étagère du haut et entre les coupes
	for i, spot in { { 5.85, 4.7, C.bleu }, { 7.15, 6.6, C.rouge }, { 4.55, 6.6, C.jaune } } do
		local at = wall * CF(spot[1] :: number, spot[2] :: number, -0.55) * tourne(0, i * 20 - 40, 0)
		m.lisse:tour({ { 0.42, 0.06 }, { 0.46, 0.34 }, { 0.36, 0.66 }, { 0, 0.82 } }, at, spot[3] :: Color3, { pans = 8, uni = true })
		m.lisse:pave(V(0.66, 0.24, 0.2), at * CF(0, 0.36, -0.4), C.encre, { arete = 0.05, uni = true })
		m.lisse:pave(V(0.12, 0.1, 0.9), at * CF(0, 0.82, 0), C.creme, { uni = true })
	end
	-- Horloge à dix heures dix, diplôme encadré
	local clock = wall * CF(-5.8, 7, -0.1)
	m.lisse:tour({ { 1.05, -0.1 }, { 1.05, 0.2 }, { 0.88, 0.24, C.creme }, { 0, 0.2 } }, clock * DEVANT, BOIS, { pans = 12, uni = true })
	for _, hand in { { 60, 0.42 }, { -60, 0.62 } } do
		m.lisse:pave(V(0.09, hand[2], 0.05), clock * CF(0, 0, -0.26) * tourne(0, 0, -hand[1]) * CF(0, hand[2] / 2, 0), C.encre, { uni = true })
	end
	for i = 0, 3 do
		m.lisse:pave(V(0.1, 0.2, 0.05), clock * tourne(0, 0, i * 90) * CF(0, 0.7, -0.24), ROUGE, { uni = true })
	end
	m.bois:pave(V(2.2, 1.6, 0.16), wall * CF(-5.8, 4.7, -0.14), LAITON, { arete = 0.05, uni = true })
	m.lisse:pave(V(1.9, 1.3, 0.1), wall * CF(-5.8, 4.7, -0.2), C.creme, { uni = true })
	for i, width in { 1.1, 1.4, 0.9 } do
		m.lisse:pave(V(width, 0.08, 0.04), wall * CF(-5.8, 5.1 - i * 0.24, -0.26), if i == 1 then ROUGE else C.cuir, { uni = true })
	end
	m.lisse:tour({ { 0.2, 0 }, { 0, 0.05 } }, wall * CF(-5.2, 4.32, -0.25) * DEVANT, ROUGE, { pans = 8, uni = true, ouvert = true })

	for _, x in { -3.1, 3.1 } do
		suspension(m, V(x, MURS, z - 0.4), 1.6, C.sapin)
	end
end

----------------------------------------------------------------------------------------------------
-- Hall d'exposition

local ESTRADE = { 16.3, 13, 4.7, 0.7 } -- x, z, rayon et hauteur de l'estrade tournante

-- Affiche encadrée. cf : au centre, face vers -Z ; dessin(at) : ce qui est peint dessus, at(x, y) sur une grille de -1 à 1
local function affiche(m: any, cf: CFrame, width: number, height: number, sky: Color3, dessin: (((number, number, number?) -> CFrame), number, number) -> ())
	m.bois:pave(V(width + 0.4, height + 0.4, 0.2), cf, BOIS, { arete = 0.06, uni = true })
	m.lisse:pave(V(width, height, 0.1), cf * CF(0, 0, -0.1), sky, { uni = true })
	m.lisse:pave(V(width, height * 0.2, 0.06), cf * CF(0, -height * 0.4, -0.15), C.creme, { uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(width * (if i == 1 then 0.34 else 0.12), 0.12, 0.04), cf * CF((i - 1) * width * 0.3, -height * 0.4, -0.2), if i == 1 then ROUGE else C.cuir, { uni = true })
	end
	dessin(function(x: number, y: number, z: number?): CFrame
		return cf * CF(x * width / 2, y * height / 2, -0.17 - (z or 0) * 0.03)
	end, width, height)
end

local function hall(m: any)
	-- Damier du sol
	local x0, x1, z0, z1 = PORCHE + 0.3, COTE - 0.4, AVANT + 0.3, DOS - 0.5
	local columns, rows = 8, 8
	for i = 0, columns - 1 do
		for k = 0, rows - 1 do
			local a, b = x0 + (x1 - x0) * i / columns, x0 + (x1 - x0) * (i + 1) / columns
			local c, d = z0 + (z1 - z0) * k / rows, z0 + (z1 - z0) * (k + 1) / rows
			plat(m.lisse, a, b, c, d, F + 0.04, if (i + k) % 2 == 0 then C.creme else C.turquoise:Lerp(C.creme, 0.25))
		end
	end
	-- Estrade ronde : jupe rouge, bord de laiton, ampoules, plateau rayé en soleil
	local stage = CF(ESTRADE[1], F, ESTRADE[2])
	local r, h = ESTRADE[3], ESTRADE[4]
	m.lisse:tour({ { r + 0.15, 0 }, { r + 0.15, 0.2 }, { r, 0.24, ROUGE }, { r, h - 0.14 }, { r + 0.1, h - 0.1, LAITON }, { r + 0.1, h }, { r - 0.3, h } }, stage, BOIS, { pans = 24, ouvert = true, uni = true })
	for i = 0, 23 do
		local a, b = math.rad(i * 15), math.rad(i * 15 + 15)
		m.lisse:face({ stage * V(0, h, 0), stage * V(math.cos(a) * (r - 0.2), h, math.sin(a) * (r - 0.2)), stage * V(math.cos(b) * (r - 0.2), h, math.sin(b) * (r - 0.2)) }, UP, if i % 2 == 0 then C.creme else C.paille)
		m.lumiere:losange(V(0.2, 0.2, 0.2), stage * CF(math.cos(a) * (r + 0.06), h * 0.52, math.sin(a) * (r + 0.06)), C.lampe, { uni = true })
	end
	-- Poteaux de laiton et cordon, devant l'estrade
	local posts = {}
	for i = 0, 4 do
		local a = math.rad(-150 + i * 30)
		local foot = stage * V(math.cos(a) * (r + 1.1), 0, math.sin(a) * (r + 1.1))
		posts[i + 1] = foot
		m.lisse:tour({ { 0.42, 0 }, { 0.36, 0.12 }, { 0.1, 0.2 }, { 0.1, 2.3 }, { 0.22, 2.4 }, { 0.2, 2.62 }, { 0, 2.72 } }, CF(foot), LAITON, { pans = 7, uni = true })
	end
	for i = 1, 4 do
		if i ~= 2 then
			local a, b = posts[i] + V(0, 2.3, 0), posts[i + 1] + V(0, 2.3, 0)
			m.lisse:tube({ a, a:Lerp(b, 0.25) - V(0, 0.42, 0), a:Lerp(b, 0.5) - V(0, 0.58, 0), a:Lerp(b, 0.75) - V(0, 0.42, 0), b }, 0.2, C.rougeSombre, { pans = 5, uni = true, ouvert = true })
		end
	end
	-- Petits socles du vélo et du gyropode, dans les vitrines
	for i, spot in { { 11.6, 7, 3.1 }, { 21.2, 6.6, 1.9 } } do
		m.bois:tour({ { spot[3], 0 }, { spot[3], 0.22 }, { spot[3] - 0.12, 0.34 }, { 0, 0.34 } }, CF(spot[1], F, spot[2]), if i == 1 then C.boisClair else C.bois, { pans = 12, uni = true })
	end

	-- Affiches au mur du fond : les montagnes et le dirigeable, le tracteur au champ, la grand-route
	local back = CF(0, F, DOS - 0.75)
	affiche(m, back * CF(11.6, 6.2, 0), 3.4, 4, C.bleuClair, function(at, w, hh)
		m.lisse:contour({ P(-w / 2, -0.6), P(-0.9, 0.7), P(-0.3, 0), P(0.5, 1), P(w / 2, -0.6) }, 0.05, at(0, -0.12), C.violet:Lerp(C.bleu, 0.5), { uni = true })
		m.lisse:contour({ P(-0.36, 0.44), P(0.5, 1.02), P(1.1, 0.24), P(0.7, 0.4), P(0.4, 0.2), P(0.1, 0.5) }, 0.05, at(0, -0.12, 1), C.neige, { uni = true })
		m.lisse:contour(ovale(0.78, 0.36, 10), 0.05, at(-0.3, 0.56, 1), ROUGE, { uni = true })
		m.lisse:pave(V(0.4, 0.16, 0.05), at(-0.3, 0.3, 1), C.bois, { uni = true })
	end)
	affiche(m, back * CF(16.3, 6.6, 0), 4.4, 4.6, C.jaune:Lerp(C.creme, 0.35), function(at, w, hh)
		m.lisse:contour(ovale(0.95, 0.95, 12), 0.05, at(0.34, 0.24), C.orange, { uni = true })
		m.lisse:contour({ P(-w / 2, 0), P(-0.8, 0.5), P(0.6, 0.3), P(w / 2, 0.62), P(w / 2, -0.7), P(-w / 2, -0.7) }, 0.05, at(0, -0.26, 1), C.feuille, { uni = true })
		for i = 0, 5 do
			m.lisse:pave(V(0.12, 0.9, 0.05), at(-0.75 + i * 0.3, -0.42, 2) * tourne(0, 0, 40 - i * 16), C.sapin, { uni = true })
		end
		m.lisse:pave(V(1.2, 0.5, 0.05), at(-0.05, -0.12, 3), ROUGE, { arete = 0.02, uni = true })
		m.lisse:pave(V(0.55, 0.7, 0.05), at(0.16, 0.08, 3), ROUGE, { arete = 0.02, uni = true })
		m.lisse:pave(V(0.36, 0.36, 0.05), at(0.16, 0.14, 4), C.vitre, { uni = true })
		m.lisse:contour(ovale(0.42, 0.42, 9), 0.05, at(0.18, -0.3, 4), Roues.GOMME, { uni = true })
		m.lisse:contour(ovale(0.26, 0.26, 8), 0.05, at(-0.24, -0.34, 4), Roues.GOMME, { uni = true })
	end)
	affiche(m, back * CF(21, 6.2, 0), 3.4, 4, C.orange:Lerp(C.rose, 0.4), function(at, w, hh)
		m.lisse:contour(ovale(0.55, 0.55, 10), 0.05, at(0, 0.2), C.jaune, { uni = true })
		m.lisse:contour({ P(-w / 2, 0.1), P(w / 2, 0.1), P(w / 2, -0.95), P(-w / 2, -0.95) }, 0.05, at(0, -0.16, 1), C.sapin, { uni = true })
		m.lisse:contour({ P(-0.12, 0.1), P(0.12, 0.1), P(0.95, -0.95), P(-0.95, -0.95) }, 0.05, at(0, -0.16, 2), C.goudron, { uni = true })
		for i = 0, 2 do
			m.lisse:pave(V(0.05 + i * 0.05, 0.14 + i * 0.07, 0.05), at(0, -0.16 - i * 0.17, 3), C.creme, { uni = true })
		end
	end)

	-- Banquette de cuir contre le refend, guéridon et ses revues, plante verte
	local seat = CF(PORCHE + 1.1, F, 14.6) * tourne(0, -90, 0)
	m.bois:pave(V(5, 0.6, 1.5), seat * CF(0, 0.45, 0), BOIS, { arete = 0.08, uni = true })
	for i = 0, 2 do
		m.lisse:pave(V(1.58, 0.5, 1.5), seat * CF((i - 1) * 1.62, 1, -0.05), ROUGE, { arete = 0.14, uni = true })
		m.lisse:pave(V(1.58, 1.5, 0.45), seat * CF((i - 1) * 1.62, 1.9, 0.6) * tourne(8, 0, 0), clair(ROUGE, 0.06), { arete = 0.14, uni = true })
	end
	m.bois:tour({ { 0.7, 0 }, { 0.3, 0.16 }, { 0.14, 0.4 }, { 0.14, 1.7 }, { 1, 1.8 }, { 1, 2 }, { 0, 2 } }, CF(PORCHE + 1.5, F, 10.6), C.boisClair, { pans = 9, uni = true })
	for i, color in { C.bleu, C.jaune } do
		m.lisse:pave(V(0.8, 0.06, 1), CF(PORCHE + 1.4, F + 1.98 + i * 0.07, 10.6) * tourne(0, i * 26, 0), color, { uni = true })
	end
	m.lisse:tour({ { 0.62, 0 }, { 0.8, 1.1 }, { 0.9, 1.1 }, { 0.9, 1.3 }, { 0, 1.2, C.terre } }, CF(22.4, F, 18.2), C.brique, { pans = 9, uni = true })
	for i = 0, 6 do
		local a = i * 0.9
		local tip = CF(22.4, F + 1.2, 18.2) * V(math.cos(a) * 1, 2 + (i % 3) * 0.5, math.sin(a) * 0.9)
		m.lisse:tube({ V(22.4, F + 1.2, 18.2), V(22.4, F + 1.2, 18.2):Lerp(tip, 0.6) + V(0, 0.4, 0), tip }, 0.1, C.sapin, { pans = 3, uni = true, ouvert = true })
		m.lisse:losange(V(0.6, 1.3, 0.24), CF(tip) * tourne(0, -math.deg(a), 0) * tourne(0, 0, -34), if i % 2 == 0 then C.feuille else C.sapin, { uni = true })
	end
	for _, spot in { { 12.4, 8 }, { 20.4, 8 }, { 16.3, 14.5 } } do
		suspension(m, V(spot[1], MURS + 0.8, spot[2]), 2, ROUGE)
	end
end

----------------------------------------------------------------------------------------------------
-- Atelier

local PONT = { -16.6, 11.6, 2.9 } -- x, z du pont élévateur, et hauteur où il lève le quad

-- Clé plate accrochée au mur. cf : au milieu, face vers -Z
local function clePlate(m: any, cf: CFrame, size: number)
	m.lisse:pave(V(0.18, 1.1, 0.08) * size, cf, clair(C.acier, 0.15), { uni = true })
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			m.lisse:pave(V(0.15, 0.32, 0.08) * size, cf * CF(t * 0.14 * size, s * 0.66 * size, 0) * tourne(0, 0, s * t * 18), clair(C.acier, 0.15), { uni = true })
		end
	end
end

-- Pneu posé à plat. cf : au sol
local function pneu(m: any, cf: CFrame, radius: number)
	m.lisse:tour({ { radius * 0.56, 0.08 }, { radius * 0.9, 0 }, { radius, 0.16 }, { radius, radius * 0.5 }, { radius * 0.9, radius * 0.66 }, { radius * 0.56, radius * 0.58 } }, cf, Roues.GOMME, { pans = 11, boucle = true, uni = true })
end

local function atelier(m: any)
	-- Sol de béton : dalle claire, taches d'huile, seuil rayé
	plat(m.lisse, -COTE + 0.4, -PORCHE - 0.3, AVANT + 0.3, DOS - 0.5, F + 0.03, C.pierre:Lerp(C.acier, 0.4))
	for _, spot in { { -14, 8, 1.1 }, { -18.7, 9.4, 0.7 }, { -20.6, 13, 0.9 } } do
		m.lisse:tour({ { spot[3], 0 }, { 0, 0.01 } }, CF(spot[1], F + 0.045, spot[2]), sombre(C.pierre, 0.35), { pans = 9, ouvert = true, uni = true })
	end
	for i = 0, 10 do
		m.lisse:face({ V(-22 + i, F + 0.06, AVANT - 0.4), V(-21.5 + i, F + 0.06, AVANT - 0.4), V(-21 + i, F + 0.06, AVANT + 0.4), V(-21.5 + i, F + 0.06, AVANT + 0.4) }, UP, C.jaune)
		m.lisse:face({ V(-21.5 + i, F + 0.06, AVANT - 0.4), V(-21 + i, F + 0.06, AVANT - 0.4), V(-20.5 + i, F + 0.06, AVANT + 0.4), V(-21 + i, F + 0.06, AVANT + 0.4) }, UP, C.encre)
	end
	-- Pont élévateur à deux colonnes
	local lift = CF(PONT[1], F, PONT[2])
	for _, s in { -1, 1 } do
		m.metal:pave(V(1.3, 0.24, 1.8), lift * CF(s * 3.6, 0.12, 0), C.fer, { arete = 0.05, uni = true })
		m.metal:pave(V(0.8, 7.6, 0.9), lift * CF(s * 3.6, 3.9, 0), C.jaune, { arete = 0.12, force = 0.4 })
		m.metal:pave(V(0.2, 7, 0.4), lift * CF(s * 3.16, 3.8, 0), C.fer, { uni = true })
		m.metal:pave(V(0.6, 0.9, 1.1), lift * CF(s * 3.1, PONT[3] - 0.2, 0), C.fer, { arete = 0.08, uni = true })
		for _, t in { -1, 1 } do
			m.metal:tube({ lift * V(s * 3, PONT[3] - 0.3, t * 0.3), lift * V(s * 1.4, PONT[3] - 0.3, t * 1.7) }, 0.3, C.acier, { pans = 5, uni = true })
			m.lisse:cylindre(0.24, 0.6, lift * CF(s * 1.4, PONT[3] - 0.05, t * 1.7), C.encre, 7, { uni = true })
		end
		m.lisse:pave(V(0.5, 0.7, 0.1), lift * CF(s * 3.6, 4.4, -0.5), C.fer, { arete = 0.03, uni = true })
		m.lumiere:losange(V(0.2, 0.2, 0.14), lift * CF(s * 3.6, 4.55, -0.56), if s < 0 then C.feuille else ROUGE, { uni = true })
	end
	m.metal:pave(V(8, 0.6, 0.8), lift * CF(0, 7.9, 0), C.jaune, { arete = 0.12, uni = true })

	-- Établi sous la fenêtre : étau, bidon, boîte ouverte, moteur en pièces ; au mur, le panneau d'outils
	local bench = CF(-16.4, F, DOS - 1.8)
	m.bois:pave(V(9.6, 0.4, 2.2), bench * CF(0, 3.1, 0), C.boisClair, { axe = 1, arete = 0.1, uni = true })
	m.bois:pave(V(9, 0.24, 1.8), bench * CF(0, 1, 0), C.bois, { uni = true })
	for _, x in { -4.4, 0, 4.4 } do
		for _, z in { -0.8, 0.8 } do
			m.bois:pave(V(0.4, 3, 0.4), bench * CF(x, 1.5, z), BOIS, { axe = 2, arete = 0.06, uni = true })
		end
	end
	for i, box in { { -3, ROUGE, 1.5 }, { -1.1, C.bleu, 1.2 }, { 2.4, C.sapin, 1.7 } } do
		m.lisse:pave(V(box[3] :: number, 0.9, 1.1), bench * CF(box[1] :: number, 1.6, 0) * tourne(0, i * 7 - 12, 0), box[2] :: Color3, { arete = 0.07, uni = true })
	end
	local on = bench * CF(0, 3.3, 0)
	m.metal:pave(V(0.8, 0.5, 0.8), on * CF(-3.6, 0.25, -0.5), C.bleu, { arete = 0.08, uni = true })
	m.metal:pave(V(0.9, 0.5, 0.34), on * CF(-3.6, 0.7, -0.75), C.bleu, { arete = 0.06, uni = true })
	m.metal:pave(V(0.9, 0.5, 0.34), on * CF(-3.6, 0.7, -0.2), C.bleu, { arete = 0.06, uni = true })
	m.metal:tube({ on * V(-3.6, 0.6, -1.3), on * V(-3.6, 0.6, -0.8) }, 0.16, C.acier, { pans = 5, uni = true })
	m.metal:tube({ on * V(-4.05, 0.6, -1.3), on * V(-3.15, 0.6, -1.3) }, 0.1, C.acier, { pans = 4, uni = true })
	m.lisse:tour({ { 0.4, 0 }, { 0.4, 0.7 }, { 0.14, 0.9 }, { 0.14, 1.1 }, { 0, 1.12 } }, on * CF(-2.1, 0, 0.2), C.jaune, { pans = 8, uni = true })
	m.lisse:pave(V(1.9, 0.9, 1.1), on * CF(0.6, 0.45, -0.1), C.acier, { arete = 0.09, uni = true })
	for i = 0, 3 do
		m.lisse:cylindre(0.4, 0.36, on * CF(-0.1 + i * 0.46, 1.06, -0.1), C.fer, 7, { uni = true })
	end
	m.lisse:tour({ { 0.34, 0 }, { 0.4, 0.62 }, { 0.32, 0.62 }, { 0.26, 0.1 }, { 0, 0.1 } }, on * CF(2.6, 0, -0.4), ROUGE, { pans = 8, uni = true })
	for i = 0, 2 do
		m.lisse:tube({ on * V(2.5 + i * 0.1, 0.1, -0.4), on * V(2.3 + i * 0.28, 1.05, -0.5 + i * 0.12) }, 0.09, choix({ C.boisClair, C.jaune, C.acier }, i), { pans = 4, uni = true })
	end
	m.lisse:pave(V(1.1, 0.5, 0.7), on * CF(4, 0.25, 0), C.brique, { arete = 0.05, uni = true })
	local board = CF(-16.4, F + 6.2, DOS - 0.8)
	m.bois:pave(V(8.6, 3.2, 0.2), board, C.boisClair, { arete = 0.05, uni = true })
	for i = 0, 4 do
		clePlate(m, board * CF(-3.8 + i * 0.62, 0.5 - i * 0.05, -0.16), 1.2 - i * 0.12)
	end
	-- Marteau, scie, équerre, serre-joint
	m.lisse:pave(V(0.16, 1.5, 0.12), board * CF(-0.1, 0.1, -0.18), C.bois, { uni = true })
	m.lisse:pave(V(0.8, 0.34, 0.26), board * CF(-0.1, 0.95, -0.2), C.fer, { arete = 0.05, uni = true })
	m.lisse:contour({ P(0, 0), P(2.1, 0.12), P(2.1, 0.34), P(0, 0.72) }, 0.06, board * CF(0.7, 0.3, -0.16), clair(C.acier, 0.2), { uni = true })
	m.lisse:pave(V(0.5, 0.85, 0.16), board * CF(0.56, 0.62, -0.18), C.orange, { arete = 0.06, uni = true })
	m.lisse:pave(V(0.16, 1.5, 0.06), board * CF(3.3, 0.2, -0.16), LAITON, { uni = true })
	m.lisse:pave(V(1, 0.16, 0.06), board * CF(3.72, -0.5, -0.16), LAITON, { uni = true })
	for i = 0, 6 do
		m.lisse:pave(V(0.13, 0.62 - i * 0.03, 0.1), board * CF(0.7 + i * 0.32, -0.9, -0.16), choix({ ROUGE, C.jaune, C.bleu }, i), { uni = true })
		m.lisse:pave(V(0.06, 0.4, 0.06), board * CF(0.7 + i * 0.32, -1.32, -0.16), C.acier, { uni = true })
	end
	-- Rayonnage à pneus contre le mur du bout
	local rack = CF(-COTE + 1.5, F, 16.6) * tourne(0, -90, 0)
	for _, x in { -2.2, 2.2 } do
		for _, z in { -0.7, 0.7 } do
			m.metal:pave(V(0.2, 5.4, 0.2), rack * CF(x, 2.7, z), C.bleu, { uni = true })
		end
	end
	for level = 0, 1 do
		for _, z in { -0.62, 0.62 } do
			m.metal:tube({ rack * V(-2.2, 0.7 + level * 2.6, z), rack * V(2.2, 0.7 + level * 2.6, z) }, 0.2, C.bleu, { pans = 4, uni = true })
		end
		for i = 0, 4 do
			pneu(m, rack * CF(-1.6 + i * 0.8 - 0.32, 1.72 + level * 2.6, 0) * tourne(0, 0, -90), 1.1 - (i % 2) * 0.06)
		end
	end
	-- Servante d'atelier, tonneau d'huile et ses bidons, compresseur, chandelle et moteur pendu à la grue
	local cart = CF(-11.4, F, 7.6) * tourne(0, 24, 0)
	m.metal:pave(V(1.9, 2.4, 1.3), cart * CF(0, 1.65, 0), ROUGE, { arete = 0.09, uni = true })
	for i = 0, 4 do
		m.metal:carreau(V(1.7, 0.38, 0.1), cart * CF(0, 0.75 + i * 0.44, -0.66), clair(ROUGE, 0.12), { arete = 0.05, uni = true })
		m.metal:pave(V(1, 0.08, 0.1), cart * CF(0, 0.86 + i * 0.44, -0.74), Roues.CHROME, { uni = true })
	end
	for _, x in { -0.7, 0.7 } do
		for _, z in { -0.45, 0.45 } do
			m.metal:cylindre(0.2, 0.44, cart * CF(x, 0.22, z) * COUCHE, C.encre, 7, { uni = true })
		end
	end
	clePlate(m, cart * CF(0.2, 2.92, 0) * tourne(90, 30, 0), 1)
	for i, spot in { { -9.8, 12.2, C.bleu }, { -9.9, 14.4, C.orange } } do
		local at = CF(spot[1] :: number, F, spot[2] :: number)
		m.metal:tour({ { 0.84, 0 }, { 0.9, 0.08 }, { 0.84, 0.16 }, { 0.84, 0.95 }, { 0.9, 1.05 }, { 0.84, 1.15 }, { 0.84, 1.95 }, { 0.9, 2.05 }, { 0.84, 2.6 }, { 0.78, 2.66 }, { 0.74, 2.56 }, { 0, 2.56 } }, at, spot[3] :: Color3, { pans = 10, uni = true })
		m.lisse:pave(V(0.7, 0.7, 0.06), at * tourne(0, 90 - i * 14, 0) * CF(0, 1.5, -0.86), C.creme, { uni = true })
	end
	local pump = CF(-22.2, F, 11.8) * tourne(0, -90, 0)
	m.metal:cylindre(2.6, 1.3, pump * CF(0, 1.3, 0) * COUCHE, ROUGE, 10, { uni = true })
	m.metal:pave(V(1.1, 0.8, 0.8), pump * CF(-0.3, 2.3, 0), C.fer, { arete = 0.1, uni = true })
	m.metal:cylindre(0.24, 1.1, pump * CF(0.8, 2.4, -0.2) * DEVANT, C.encre, 9, { uni = true })
	for _, s in { -1, 1 } do
		m.metal:cylindre(0.3, 0.8, pump * CF(s * 0.9, 0.4, 0.5) * COUCHE, C.encre, 8, { uni = true })
		m.metal:pave(V(0.2, 0.8, 0.2), pump * CF(s * 0.9, 0.4, -0.4), C.fer, { uni = true })
	end
	local crane = CF(-21.2, F, 7.4) * tourne(0, -36, 0)
	m.metal:tube({ crane * V(0, 0.4, 0.9), crane * V(0, 5.4, 0.9), crane * V(0, 6, -1.4) }, 0.4, C.orange, { pans = 5, uni = true })
	m.metal:tube({ crane * V(0, 2.6, 0.7), crane * V(0, 5.3, -0.5) }, 0.26, C.acier, { pans = 5, uni = true })
	for _, s in { -1, 1 } do
		m.metal:tube({ crane * V(0, 0.34, 0.9), crane * V(s * 1.2, 0.3, -1.6) }, 0.32, C.orange, { pans = 4, uni = true })
		m.lisse:cylindre(0.24, 0.5, crane * CF(s * 1.2, 0.25, -1.6) * COUCHE, C.encre, 7, { uni = true })
	end
	m.lisse:tube({ crane * V(0, 6, -1.4), crane * V(0, 4.3, -1.4) }, 0.1, C.fer, { pans = 3, uni = true })
	local engine = crane * CF(0, 3.3, -1.4)
	m.lisse:pave(V(1.2, 1.3, 1.6), engine, C.acier, { arete = 0.12, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.5, 0.6, 1.4), engine * CF(s * 0.62, 0.62, 0) * tourne(0, 0, -s * 28), ROUGE, { arete = 0.08, uni = true })
	end
	m.lisse:cylindre(0.24, 1, engine * CF(0, -0.1, -0.92) * DEVANT, C.encre, 9, { uni = true })
	for _, spot in { { -12.6, 7 }, { -20.4, 15.6 } } do
		suspension(m, V(spot[1], MURS + 0.8, spot[2]), 2, C.sapin)
	end
end

----------------------------------------------------------------------------------------------------
-- Parc : goudron marqué, oriflammes, pompe à essence, totem au bord de la route

local BORD = 26 -- demi-largeur du parc
local ROUTE = -25 -- où arrive la route
-- Places du parc : x de leur milieu. À gauche en arrivant, celle de l'allée est à la pompe et au totem
local PLACES = { -21.4, -13.5, 13.5, 21.4 }
local PLACE_LARGE = 7.8
local TOTEM = CF(13.4, 0, -22.8)
local POMPE = CF(13.5, 0, -10)

-- Oriflamme : mât et voile, d'une seule couleur, un rond clair au milieu. cf : au sol, la voile vers +X
local function oriflamme(m: any, cf: CFrame, color: Color3)
	m.lisse:tour({ { 0.62, 0 }, { 0.5, 0.3 }, { 0.16, 0.42 }, { 0.12, 12.2 }, { 0.26, 12.4 }, { 0, 12.8 } }, cf, C.creme, { pans = 6, uni = true, ouvert = true })
	m.lisse:contour({ P(0.12, 3), P(1.5, 3.6), P(2.05, 5.4), P(2.1, 8), P(1.7, 10.2), P(0.9, 11.6), P(0.12, 12) }, 0.12, cf, color, { uni = true })
	m.lisse:contour(ovale(1.1, 1.1, 10), 0.18, cf * CF(1.02, 7.3, 0), C.creme, { uni = true })
	m.lisse:contour(ovale(0.5, 0.5, 8), 0.24, cf * CF(1.02, 7.3, 0), color, { uni = true })
end

local function parc(m: any)
	-- Goudron aux teintes inégales
	local columns, rows = 13, 7
	local grid = {}
	for r = 0, rows do
		grid[r + 1] = {}
		for c = 0, columns do
			local edge = r == 0 or c == 0 or c == columns
			local wear = ((c * 7 + r * 11) % 5 - 2) * 0.025
			local color = if wear > 0 then clair(C.goudron, wear) else sombre(C.goudron, -wear)
			grid[r + 1][c + 1] = { V(-BORD + c * BORD * 2 / columns, SOL, ROUTE + r * (AVANT - ROUTE) / rows), if edge then sombre(C.goudron, 0.1) else color }
		end
	end
	m.lisse:nappe(grid, CFrame.identity)
	-- Lignes des places
	local paint, white = SOL + 0.02, clair(C.creme, 0.2)
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			local x = s * (9.6 + i * PLACE_LARGE)
			plat(m.lisse, x - 0.14, x + 0.14, -22, -3, paint, white)
		end
		plat(m.lisse, math.min(s * 9.46, s * 25.34), math.max(s * 9.46, s * 25.34), -3.14, -2.86, paint, white)
	end
	-- Deux flèches sur l'allée, qui mènent au comptoir
	for i = 0, 1 do
		local z = -19 + i * 7
		m.lisse:face({ V(-0.3, paint, z - 1.6), V(0.3, paint, z - 1.6), V(0.3, paint, z + 0.4), V(-0.3, paint, z + 0.4) }, UP, C.jaune)
		m.lisse:face({ V(-1.1, paint, z + 0.4), V(1.1, paint, z + 0.4), V(0, paint, z + 1.9) }, UP, C.jaune)
	end

	for _, s in { -1, 1 } do
		for i, z in { -23.6, -14.6, -5.6 } do
			oriflamme(m, CF(s * 25.3, 0, z) * tourne(0, -90, 0), choix(if s < 0 then { C.jaune, C.rouge, C.bleu } else { C.bleu, C.feuille, C.rouge }, i - 1))
		end
	end
	-- Fanions, du porche au bout du parc
	for _, s in { -1, 1 } do
		Batir.fanions(m, V(s * 9.8, 9.7, SEUIL - 0.8), V(s * 25.3, 12.2, -23.6), 1.2, FANIONS, 18)
	end

	-- Amarres du dirigeable, nouées aux anneaux du faîte
	for _, rope in { { V(-19, 15.6, MILIEU), V(-11.6, 18.6, 13) }, { V(17, 15.6, MILIEU), V(8, 18.6, 13) }, { V(-19, 9.4, DOS + 1), V(-11.6, 18.6, 18) }, { V(17, 9.4, DOS + 1), V(8, 18.6, 18) } } do
		local a, b = rope[1], rope[2]
		m.lisse:tube({ a, a:Lerp(b, 0.5) - V(0, 0.5, 0), b }, 0.16, C.paille, { pans = 4, uni = true })
		m.lisse:anneau(0.3, 0.12, CF(a) * tourne(90, 0, 0), C.fer, 8, 4, { uni = true })
	end

	-- Totem : deux poteaux, un panneau et l'emblème au sommet, un bac fleuri au pied
	for _, x in { -2.3, 2.3 } do
		m.bois:pave(V(0.6, 11.6, 0.6), TOTEM * CF(x, 5.8, 0.4), BOIS, { axe = 2, arete = 0.1, force = 0.4 })
	end
	panneau(m, TOTEM * CF(0, 8.9, 0), 5.6, 3)
	embleme(m, TOTEM * CF(0, 12.4, 0.2), 1.5)
	m.pierre:pave(V(6.4, 1.1, 2), TOTEM * CF(0, 0.55, 0.4), C.pierre, { arete = 0.12, force = 0.6 })
	m.lisse:pave(V(5.9, 0.2, 1.5), TOTEM * CF(0, 1.05, 0.4), C.terre, { uni = true })
	Jardins.semer(m.lisse, 14, function(i: number): Vector3
		return TOTEM * V(-2.6 + i * 0.4, 1.1, 0.4 + (i % 3 - 1) * 0.45)
	end, 3)

	-- Îlot de la pompe : bordure, pompe ancienne à globe, bidons d'huile, seau et raclette
	m.pierre:pave(V(3, 0.4, 6.4), POMPE * CF(0, 0.3, 0), clair(C.pierre, 0.2), { arete = 0.12, force = 0.5 })
	local pump = POMPE * CF(0, 0.5, -0.4) * tourne(0, 90, 0)
	m.lisse:pave(V(2, 0.4, 1.7), pump * CF(0, 0.2, 0), C.fer, { arete = 0.08, uni = true })
	m.lisse:pave(V(1.7, 3.4, 1.4), pump * CF(0, 2.1, 0), ROUGE, { arete = 0.16, force = 0.4 })
	m.lisse:pave(V(1.5, 1.9, 1.25), pump * CF(0, 4.6, 0), ROUGE, { arete = 0.16, haut = { 0.8, 0.86 }, uni = true })
	m.lisse:pave(V(1.8, 0.24, 1.5), pump * CF(0, 3.74, 0), C.creme, { arete = 0.06, uni = true })
	for _, s in { 0, 180 } do
		local face = pump * tourne(0, s, 0)
		m.lisse:tour({ { 0.6, 0 }, { 0.56, 0.12, C.creme }, { 0, 0.12 } }, face * CF(0, 4.7, -0.56) * DEVANT, LAITON, { pans = 10, uni = true })
		m.lisse:pave(V(0.07, 0.44, 0.05), face * CF(0, 4.7, -0.7) * tourne(0, 0, -40) * CF(0, 0.18, 0), C.encre, { uni = true })
		m.lisse:pave(V(1.1, 0.6, 0.08), face * CF(0, 2.9, -0.7), C.creme, { arete = 0.03, uni = true })
		for i = 0, 2 do
			m.lisse:pave(V(0.24, 0.4, 0.06), face * CF(-0.33 + i * 0.33, 2.9, -0.74), C.encre, { uni = true })
		end
		Roues.epi(m.lisse, face * CF(0, 1.6, -0.74), 1)
	end
	m.lisse:tour({ { 0.4, 0 }, { 0.3, 0.3 } }, pump * CF(0, 5.5, 0), C.creme, { pans = 8, uni = true, ouvert = true })
	m.lumiere:boule(V(1.5, 1.5, 1.5), pump * CF(0, 6.5, 0), C.lampe, "boule", { finesse = 1 })
	m.lisse:tube({ pump * V(0.86, 3.4, 0), pump * V(1.6, 2.6, 0.2), pump * V(1.5, 0.9, 0.5), pump * V(1.1, 1.2, 0.9), pump * V(0.96, 2.4, 0.5) }, 0.2, C.encre, { rayon = 0.4, segments = 2, pans = 5, uni = true })
	m.lisse:pave(V(0.24, 0.9, 0.3), pump * CF(1, 2.6, 0.5) * tourne(24, 0, 0), C.acier, { arete = 0.05, uni = true })
	for i = 0, 4 do
		m.lisse:tour({ { 0.26, 0 }, { 0.26, 0.6 }, { 0.1, 0.78 }, { 0.1, 0.9 }, { 0, 0.9 } }, POMPE * CF(-0.7 + (i % 3) * 0.7, if i < 3 then 1.66 else 0.7, 1.9), choix({ C.jaune, C.bleu, C.feuille, ROUGE }, i), { pans = 7, uni = true })
	end
	for k = 0, 1 do
		m.lisse:pave(V(2.2, 0.12, 0.7), POMPE * CF(0, 0.62 + k * 0.98, 1.9), C.acier, { uni = true })
	end
	for _, x in { -1.05, 1.05 } do
		m.lisse:pave(V(0.12, 2.1, 0.7), POMPE * CF(x, 1.4, 1.9), C.acier, { uni = true })
	end
	m.lisse:tour({ { 0.34, 0 }, { 0.46, 0.8 }, { 0.4, 0.8 }, { 0, 0.7, C.eau } }, POMPE * CF(0.7, 0.5, -2.3), C.bleu, { pans = 8, uni = true })
	m.lisse:tube({ POMPE * V(0.8, 0.9, -2.3), POMPE * V(0.4, 2.4, -2) }, 0.1, C.boisClair, { pans = 4, uni = true })

	-- Pneus empilés au coin de l'atelier
	for i, spot in { { -25, 1.6, 0 }, { -25.1, 1.5, 0.74 }, { -24.9, 1.7, 1.48 }, { -25, -0.8, 0 }, { -24.9, -0.7, 0.74 } } do
		pneu(m, CF(spot[1], SOL + spot[3], spot[2]) * tourne(0, i * 13, 0), 1.12)
	end
end

----------------------------------------------------------------------------------------------------
-- Étiquettes et assemblage

-- Où est exposé chaque véhicule, au sol ; tag : son pupitre ; box : largeur, hauteur, de l'avant à l'arrière, ce qui arrête
-- le joueur
type Stand = { at: CFrame, tag: CFrame, box: { number }? }
local EXPOSES: { [string]: Stand } = {
	gyro = { at = CF(21.2, F + 0.34, 6.6) * tourne(0, -20, 0), tag = CF(19.3, F, 5.1) * tourne(0, 20, 0), box = { 3.6, 3, -1.8, 1.8 } },
	bike = { at = CF(11.6, F + 0.34, 7.2) * tourne(0, 50, 0), tag = CF(13.6, F, 5.2) * tourne(0, -20, 0), box = { 2, 3, -2.8, 2.8 } },
	trike = { at = CF(ESTRADE[1], F + ESTRADE[4], ESTRADE[2]) * tourne(0, 28, 0), tag = CF(ESTRADE[1] + 1.6, F, ESTRADE[2] - 6.3) * tourne(0, 8, 0), box = { 5, 3, -3.4, 3.6 } },
	quad = { at = CF(PONT[1], F + PONT[3], PONT[2] - 0.3), tag = CF(-20.6, F, 4.9) * tourne(0, 12, 0) },
	tractor = { at = CF(PLACES[4], SOL, -13.2), tag = CF(PLACES[4] - 3, SOL, -20.6) * tourne(0, 14, 0), box = { 7, 5, -6.4, 11.1 } },
	pickup = { at = CF(PLACES[2], SOL, -14.4), tag = CF(PLACES[2] + 4.1, SOL, -22.8) * tourne(0, -14, 0), box = { 7, 5, -6.9, 11.2 } },
	truck = { at = CF(PLACES[1], SOL, -15), tag = CF(PLACES[1] + 4, SOL, -22.4) * tourne(0, -10, 0), box = { 7.6, 6, -5.2, 11.4 } },
	airship = { at = CF(-4.75, 15.6, 15.6) * tourne(0, 90, 0), tag = CF(7.4, F, -1) * tourne(0, -24, 0) },
}

-- Pupitre et son étiquette : le véhicule, ce qu'il porte et son prix. On peut l'ouvrir au menu du vendeur.
local PLAQUE = Vector2.new(3.1, 1.7)
local function etiquette(parent: Instance, cf: CFrame, kind: string)
	Bloc.moule(parent, "concession:pupitre", cf, function(m)
		m.lisse:tour({ { 0.7, 0 }, { 0.6, 0.16 }, { 0.14, 0.3 }, { 0.12, 2.5 } }, CFrame.identity, C.fer, { pans = 8, uni = true, ouvert = true })
		m.bois:pave(V(PLAQUE.X + 0.36, PLAQUE.Y + 0.36, 0.2), CF(0, 2.95, 0) * tourne(-32, 0, 0), BOIS, { arete = 0.07, uni = true })
	end)
	local plate = Bloc.ghost(Bloc.part(parent, V(PLAQUE.X, PLAQUE.Y, 0.06), cf * CF(0, 2.95, 0) * tourne(-32, 0, 0) * CF(0, 0, -0.12), C.creme))
	plate.Name = "Etiquette"
	-- De là aussi, on ouvre le menu du vendeur, sur ce véhicule (voir client/MagasinVehicules)
	local press = Bloc.prompt(plate, "name_" .. kind, "Vehicules")
	press.MaxActivationDistance = 7
	press:SetAttribute("Icon", Config.Vehicles[kind].icon)
	press:SetAttribute("Vehicule", kind)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 1
	gui.MaxDistance = 110
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local side = 76
	Icone.draw(gui, Config.Vehicles[kind].icon, { position = UDim2.fromOffset(side / 2 + 5, PLAQUE.Y * 25), size = UDim2.fromOffset(side, side), pixels = side })
	local function line(y: number, text: string, color: Color3, left: number, width: number)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.Position = UDim2.fromOffset(left, y)
		label.Size = UDim2.fromOffset(width, 34)
		label.Text = text
		label.TextColor3 = color
		label.TextScaled = true
		label.Parent = gui
	end
	line(6, "$" .. Format.number(Config.Vehicles[kind].price), ROUGE, side + 8, 66)
	line(46, tostring(Config.Vehicles[kind].slots), C.encre, side + 6, 34)
	Icone.draw(gui, "📦", { position = UDim2.fromOffset(side + 58, 62), size = UDim2.fromOffset(34, 34), pixels = 34 })
	gui.Parent = plate
end

-- Ce qui arrête le joueur et les véhicules : sols, murs, poteaux, mobilier. Renvoie le comptoir.
local function obstacles(model: Instance, base: CFrame): Part
	local function mur(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, material: Enum.Material?): Part
		return Bloc.mur(model, V(x1 - x0, y1 - y0, z1 - z0), base * CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), material)
	end
	mur(-BORD, BORD, SOL - 1, SOL, ROUTE, AVANT)
	mur(-COTE - 0.4, COTE + 0.4, F - 1, F, AVANT - 0.4, DOS + 0.4)
	mur(-9.3, 9.3, F - 1, F, SEUIL - 0.7, AVANT)
	mur(-COTE - 0.4, COTE + 0.4, F, MURS, DOS - 0.5, DOS + 0.4)
	mur(-PORCHE, PORCHE, F, MURS, FOND, FOND + 0.5)
	for _, s in { -1, 1 } do
		mur(math.min(s * COTE, s * (COTE - 0.6)), math.max(s * COTE, s * (COTE - 0.6)) , F, MURS, AVANT, DOS)
		mur(s * PORCHE - 0.3, s * PORCHE + 0.3, F, MURS, 9, DOS)
		mur(s * 8.1 - 1, s * 8.1 + 1, F, MURS, SEUIL - 0.5, SEUIL + 1.5)
		mur(s * 8.9 - 0.5, s * 8.9 + 0.5, F, MURS, AVANT - 0.5, AVANT + 0.5)
	end
	-- Vitrines du hall, bouts de mur de l'atelier
	mur(9, 13.9, F, BAIE, AVANT - 0.4, AVANT + 0.4)
	mur(18.6, COTE, F, BAIE, AVANT - 0.4, AVANT + 0.4)
	mur(-11, -9, F, BAIE, AVANT - 0.4, AVANT + 0.4)
	mur(-COTE, -22.1, F, BAIE, AVANT - 0.4, AVANT + 0.4)
	-- Banquette, établi, rayonnage, colonnes du pont, servante, bidons, grue
	mur(8.8, 10.4, F, F + 1.3, 12, 17.2)
	mur(-21.4, -11.4, F, F + 3.3, DOS - 3, DOS - 0.5)
	mur(-COTE, -21.6, F, F + 5.4, 14, 19.2)
	for _, x in { -20.2, -13 } do
		mur(x - 0.7, x + 0.7, F, MURS, PONT[2] - 0.9, PONT[2] + 0.9)
	end
	mur(-12.4, -10.4, F, F + 3, 6.7, 8.5)
	mur(-10.8, -8.9, F, F + 2.7, 11.2, 15.4)
	mur(-22.4, -20, F, F + 4, 5.8, 8.8)
	-- Pompe et totem
	Bloc.mur(model, V(3, 0.4, 6.4), base * POMPE * CF(0, 0.3, 0))
	Bloc.mur(model, V(2.2, 6, 5), base * POMPE * CF(0, 3, 0.4))
	Bloc.mur(model, V(6.4, 1.2, 2), base * TOTEM * CF(0, 0.6, 0.4))
	local stage = base * CF(ESTRADE[1], F + ESTRADE[4] / 2, ESTRADE[2])
	for i = 0, 2 do
		Bloc.mur(model, V(ESTRADE[3] * 1.93, ESTRADE[4], ESTRADE[3] * 0.52), stage * tourne(0, i * 60, 0))
	end
	return mur(-COMPTOIR[1] / 2 - 0.4, COMPTOIR[1] / 2 + 0.4, F, F + COMPTOIR[2], COMPTOIR[3] - 1.3, COMPTOIR[3] + 1.2, Enum.Material.Wood)
end

-- Le magasin complet. « Comptoir » : on y parle au vendeur ; « Zone » : où se tenir ; « Sortie » : d'où l'on part au volant.
function Concession.build(parent: Instance, base: CFrame): Model
	local model = Bloc.model(parent, "MagasinVehicules")
	local parts = Bloc.moule(model, "concession:murs", base, function(m)
		ossature(m)
		toiture(m)
		enseigne(m)
	end, { fondre = { "metal" }, teinte = { toit = TOIT } })
	if parts.verre then
		-- Vitrines : on voit à travers
		parts.verre.Material = Enum.Material.SmoothPlastic
		parts.verre.Transparency = 0.78
	end
	local inside = Bloc.moule(model, "concession:dedans", base, function(m)
		accueil(m)
		hall(m)
		atelier(m)
	end, { fondre = { "metal", "mur" } })
	local yard = Bloc.moule(model, "concession:parc", base, parc, { fondre = { "metal" } })
	for _, group in { parts, inside, yard } do
		if group.lumiere then
			group.lumiere:AddTag("Lampe")
		end
	end
	local counter = obstacles(model, base)
	counter.Name = "Comptoir"
	Bloc.sign(counter, "sign_vehicles", 17)
	local press = Bloc.prompt(counter, "prompt_vehicles", "Vehicules")
	press.MaxActivationDistance = 11
	press:SetAttribute("Icon", "vendeur")
	Marquage.build(model, base * CF(0, F, -0.1), 8.4, 3.4).Name = "Zone"
	-- Devant le porche, tourné vers la route : le véhicule qu'on vient chercher y attend
	local exit = Bloc.ghost(Bloc.part(model, V(4, 0.2, 4), base * CF(0, SOL, -14), C.pierre))
	exit.Name = "Sortie"
	exit.Transparency = 1
	for _, s in { -1, 1 } do
		Voirie.bordure(model, base * V(s * BORD, 0, ROUTE), base * V(s * BORD, 0, AVANT), base:VectorToWorldSpace(V(s, 0, 0)))
		Jardins.haie(model, base * V(s * (BORD + 1.2), 0, ROUTE + 0.4), base * V(s * (BORD + 1.2), 0, AVANT - 0.6))
		Voirie.bordure(model, base * V(s * 15.2, 0, ROUTE), base * V(s * BORD, 0, ROUTE), base:VectorToWorldSpace(V(0, 0, -1)))
		Jardins.bac(model, base * CF(s * 10.6, SOL, 0.4))
	end

	-- Le nom du magasin, peint entre deux véhicules ; les mêmes dessins sur le totem
	local board = Bloc.ghost(Bloc.part(model, V(ENSEIGNE[1] - 0.8, ENSEIGNE[2] - 0.4, 0.05), base * CF(0, ENSEIGNE[3], SEUIL - 0.88), C.rougeSombre))
	board.Name = "Enseigne"
	local name = Bloc.lettres(board, "sign_vehicles", Enum.NormalId.Front, clair(C.creme, 0.3))
	name.AnchorPoint = Vector2.new(0.5, 0.5)
	name.Position = UDim2.fromScale(0.5, 0.5)
	name.Size = UDim2.fromScale(0.62, 0.66)
	for i, key in { "🚲", "camion" } do
		Icone.draw(name.Parent :: Instance, key, { position = UDim2.fromScale(if i == 1 then 0.095 else 0.905, 0.5), size = UDim2.fromScale(0.9, 0.86), pixels = 72 })
	end
	local small = Bloc.ghost(Bloc.part(model, V(5, 2.5, 0.05), base * TOTEM * CF(0, 8.9, -0.23), C.rougeSombre))
	small.Name = "Enseigne"
	Bloc.paint(small, "🚲 pickup camion", Enum.NormalId.Front)

	Personnage.build(model, "Vendeur", C.bleu, "canotier"):PivotTo(base * CF(0, F, 6.2))
	Personnage.build(model, "Mecano", ROUGE, "cap"):PivotTo(base * CF(-14.2, F, 6.4) * tourne(0, 22, 0))
	for _, kind in Config.VehicleOrder do
		local stand = EXPOSES[kind]
		local shown = Vehicules.build(kind, model, base * stand.at)
		shown.Name = `Expo_{kind}`
		etiquette(model, base * stand.tag, kind)
		local box = stand.box
		if box then
			Bloc.mur(model, V(box[1], box[2], box[4] - box[3]), base * stand.at * CF(0, box[2] / 2, (box[3] + box[4]) / 2))
		end
	end
	return model
end

return Concession
