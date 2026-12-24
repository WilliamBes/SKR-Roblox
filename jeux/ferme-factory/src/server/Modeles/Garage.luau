-- Le garage d'une ferme. Une dalle à deux places : la 1 pour le joueur, la 2 pour le livreur. Entre les deux, au fond,
-- l'atelier ; devant lui, la borne qui montre quel véhicule dort où et où l'on en change. L'abri dressé autour de chaque
-- véhicule change avec lui : voir Stations.
-- base : au sol, au milieu de la dalle, la cour vers -Z. En arrivant de la cour, la place 1 est à gauche (+X).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Icone = require(ReplicatedStorage.Shared.Icone)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Jardins = require(script.Parent.Jardins)
local Marquage = require(script.Parent.Marquage)
local Outillage = require(script.Parent.Outillage)
local Roues = require(script.Parent.Roues)
local Voirie = require(script.Parent.Voirie)

local Garage = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local DEVANT = Roues.DEVANT
local UP = Vector3.yAxis

local FARM = Config.Farm.garage
local SOL = Config.Ground.road -- dessus de la dalle, au niveau de la route
local COTE, DEMI = FARM.size[1] / 2, FARM.size[2] / 2
local PLACE = FARM.places.player[1] - FARM.at[1] -- du milieu de la dalle à celui d'une place
local ALLEE = 4.5 -- demi-largeur du passage pavé entre les deux places

-- L'atelier : demi-largeur, devant, derrière, haut des murs
local LARGE, AVANT, DOS, MURS = 4.2, 3, 15, 8.2
local MILIEU = (AVANT + DOS) / 2
local BAIE = 7.1 -- haut de son ouverture
local PLANCHES = C.creme:Lerp(C.jaune, 0.1)
local BOIS = C.boisSombre
local TOIT = C.rouge:Lerp(C.brique, 0.25)
local PIERRES = { C.pierre, clair(C.pierre, 0.14), sombre(C.pierre, 0.09), C.pierre:Lerp(C.creme, 0.35) }
local DALLES = { C.pierre:Lerp(C.acier, 0.3), clair(C.pierre, 0.12), C.pierre, C.pierre:Lerp(C.creme, 0.25) }
local PEINTURE = C.creme

local BORNE = FARM.kiosk[2] - FARM.at[2] -- recul de la borne

local function P(x: number, y: number): Vector2
	return Vector2.new(x, y)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

local function plat(couche: any, x0: number, x1: number, z0: number, z1: number, y: number, color: Color3)
	couche:face({ V(x0, y, z0), V(x1, y, z0), V(x1, y, z1), V(x0, y, z1) }, UP, color)
end

----------------------------------------------------------------------------------------------------
-- La dalle

-- Les chiffres peints au sol : contours { x, y } d'une hauteur d'un stud, au milieu
local CHIFFRES = {
	{ P(-0.12, -0.5), P(0.12, -0.5), P(0.12, 0.5), P(-0.04, 0.5), P(-0.3, 0.3), P(-0.21, 0.16), P(-0.12, 0.22) },
	{ P(-0.32, -0.5), P(0.32, -0.5), P(0.32, -0.29), P(-0.02, -0.29), P(0.26, 0.02), P(0.32, 0.2), P(0.24, 0.4), P(0.06, 0.5), P(-0.12, 0.5), P(-0.28, 0.38), P(-0.33, 0.19), P(-0.11, 0.19), P(-0.05, 0.29), P(0.05, 0.29), P(0.1, 0.2), P(0.06, 0.09), P(-0.32, -0.32) },
}

-- Chiffre peint, à lire depuis la cour. size : sa hauteur
local function chiffre(couche: any, at: Vector3, number: number, size: number, color: Color3)
	local points = {}
	for i, p in CHIFFRES[number] do
		points[i] = p * size
	end
	couche:contour(points, 0.02, CF(at) * tourne(90, 180, 0), color, { uni = true })
end

local function dalle(m: any)
	local joint = sombre(C.pierre, 0.34)
	plat(m.lisse, -COTE, COTE, -DEMI, DEMI, SOL - 0.04, joint)
	-- Une place : quatre rangées de grandes dalles
	for _, s in { -1, 1 } do
		local from, to = if s > 0 then ALLEE + 0.1 else -COTE + 1.3, if s > 0 then COTE - 1.3 else -ALLEE - 0.1
		local wide, long = (to - from) / 4, (DEMI * 2 - 1.2) / 7
		for i = 0, 3 do
			for j = 0, 6 do
				local x, z = from + i * wide, -DEMI + 1.2 + j * long
				plat(m.lisse, x + 0.05, x + wide - 0.05, z + 0.05, z + long - 0.05, SOL, sombre(choix(DALLES, i * 3 + j * 5 + s), ((i * 7 + j * 3) % 4) * 0.025))
			end
		end
		-- Bord de longues pierres claires
		for j = 0, 9 do
			local z = -DEMI + 1.2 + j * (DEMI * 2 - 1.2) / 10
			local x = s * (COTE - 0.62)
			plat(m.lisse, x - 0.58, x + 0.58, z + 0.05, z + (DEMI * 2 - 1.2) / 10 - 0.05, SOL, choix(PIERRES, j * 3 + s + 1))
		end
		-- Traces de pneus et taches d'huile
		for _, x in { -1.9, 1.9 } do
			plat(m.lisse, s * PLACE + x - 0.32, s * PLACE + x + 0.32, -DEMI + 1.3, 3 + x, SOL + 0.008, sombre(C.pierre, 0.16))
		end
		m.lisse:tour({ { 1.15, 0 }, { 0, 0.004 } }, CF(s * PLACE + s * 0.6, SOL + 0.012, 5.4), sombre(C.pierre, 0.4), { pans = 9, ouvert = true, uni = true })
		m.lisse:tour({ { 0.5, 0 }, { 0, 0.004 } }, CF(s * PLACE - s * 0.8, SOL + 0.012, 7.2), sombre(C.pierre, 0.4), { pans = 7, ouvert = true, uni = true })
		-- Le numéro de la place, dans son anneau
		local number = if s > 0 then 1 else 2
		local at = CF(s * PLACE, SOL + 0.012, -DEMI + 4.2)
		m.lisse:tour({ { 2.3, 0 }, { 2, 0.002 } }, at, PEINTURE, { pans = 18, ouvert = true, uni = true })
		m.lisse:tour({ { 2, 0 }, { 0, 0.002 } }, at, if s > 0 then C.rouge else C.bleu, { pans = 18, ouvert = true, uni = true })
		chiffre(m.lisse, at.Position + V(0, 0.02, 0), number, 2.5, PEINTURE)
	end
	-- Le passage du milieu, en pavés
	local columns, rows = 6, 21
	local wide, long = ALLEE * 2 / columns, (DEMI * 2 - 1.2) / rows
	for j = 0, rows - 1 do
		local shift = if j % 2 == 0 then 0 else 0.5
		for i = 0, if shift == 0 then columns - 1 else columns do
			local x0, x1 = -ALLEE + math.max(0, i - shift) * wide, -ALLEE + math.min(columns, i + 1 - shift) * wide
			local z = -DEMI + 1.2 + j * long
			plat(m.lisse, x0 + 0.05, x1 - 0.05, z + 0.05, z + long - 0.05, SOL, sombre(choix({ C.brique, C.brique:Lerp(C.pierre, 0.35), C.brique:Lerp(C.chemin, 0.4) }, i * 5 + j * 3), ((i + j * 2) % 3) * 0.05))
		end
	end
	-- Caniveau à grille, tout le long de la cour
	plat(m.lisse, -COTE, COTE, -DEMI + 0.12, -DEMI + 1.1, SOL - 0.02, C.fer)
	for i = 0, 63 do
		local x = -COTE + (i + 0.5) * COTE / 32
		plat(m.lisse, x - 0.17, x + 0.17, -DEMI + 0.12, -DEMI + 1.1, SOL, C.acier)
	end
end

----------------------------------------------------------------------------------------------------
-- L'atelier

-- Repère de l'atelier, faîte vers la cour : X vers -Z de la dalle, d'où sa longueur et sa largeur
local ATELIER = CF(0, SOL, MILIEU) * tourne(0, 90, 0)
local LONG = DOS - AVANT

local function atelier(m: any)
	-- Trois murs : pierres au pied, planches crème au-dessus, enduit dedans
	local sides = Batir.faces(LONG, LARGE * 2, ATELIER)
	for f, face in { sides[1], sides[3], sides[4] } do
		local cf, width = face[1] :: CFrame, face[2] :: number
		local n = math.round(width / 1.9)
		for i = 0, n - 1 do
			m.lisse:carreau(V(width / n - 0.05, 1.5 - (i * 5 % 3) * 0.04, 0.5), cf * CF(-width / 2 + (i + 0.5) * width / n, 0.75, 0), choix(PIERRES, i * 3 + f), { arete = 0.12, cotes = true, force = 0.7 })
		end
		Batir.bardage(m.lisse, width, MURS - 1.45, cf, PLANCHES, { y = 1.45, graine = f * 2, large = 1.1 })
		m.lisse:pave(V(width, MURS, 0.3), cf * CF(0, MURS / 2, 0.34), clair(C.creme, 0.3), { force = 0.3 })
	end
	Batir.angles(m, LONG, LARGE * 2, MURS, ATELIER, BOIS, 0.8)
	-- Façade : deux jambages de pierre, le linteau et ses consoles, le rideau de fer relevé
	for _, s in { -1, 1 } do
		m.lisse:pave(V(1.15, 2.2, 1.15), CF(s * (LARGE - 0.1), SOL + 1.1, AVANT), choix(PIERRES, s + 1), { arete = 0.14, force = 0.7 })
		m.lisse:pave(V(0.85, MURS - 2, 0.85), CF(s * (LARGE - 0.1), SOL + 2.1 + (MURS - 2) / 2, AVANT), BOIS, { axe = 2, arete = 0.12, force = 0.4 })
		m.bois:tube({ V(s * (LARGE - 0.3), SOL + BAIE - 1.5, AVANT), V(s * (LARGE - 1.7), SOL + BAIE + 0.1, AVANT) }, 0.5, BOIS, { pans = 4, uni = true, ouvert = true })
	end
	m.bois:pave(V(LARGE * 2 + 1.4, 0.9, 0.95), CF(0, SOL + BAIE + 0.45, AVANT), BOIS, { axe = 1, arete = 0.13, uni = true })
	m.lisse:cylindre(LARGE * 2 - 1, 0.95, CF(0, SOL + BAIE + 0.1, AVANT + 0.95) * Roues.COUCHE, C.acier, 10, { uni = true })
	for i = 0, 2 do
		m.lisse:carreau(V(LARGE * 2 - 1, 0.3, 0.14), CF(0, SOL + BAIE - 0.16 - i * 0.32, AVANT + 0.6), if i % 2 == 0 then C.acier else sombre(C.acier, 0.08), { arete = 0.05, uni = true })
	end
	-- Pignon : enseigne, emblème et sa lanterne
	Outillage.embleme(m, CF(0, SOL + 10.75, AVANT - 0.45), 0.68)
	Outillage.enseigne(m, CF(0, SOL + 8.85, AVANT - 0.75), 6.6, 1.35)
	for _, s in { -1, 1 } do
		Batir.lanterne(m, CF(s * (LARGE - 0.1), SOL + 5.4, AVANT - 0.44), 0.9)
	end
	-- Fenêtres fleuries, une par côté ; dessous, le tonneau d'eau de pluie et le tas de pneus
	for _, i in { 1, 3 } do
		local cf = sides[i][1] :: CFrame
		Batir.fenetre(m, cf * CF(-0.4, 4.6, 0), 2.6, 2.4, { carreaux = { 2, 2 }, fleurs = i })
	end

	-- Dedans : sol de béton, établi du fond et son panneau, pneus, servante, compresseur, grue et suspension
	local inside = CF(0, SOL, 0)
	plat(m.lisse, -LARGE + 0.4, LARGE - 0.4, AVANT - 0.4, DOS - 0.3, SOL + 0.03, C.pierre:Lerp(C.acier, 0.45))
	m.lisse:tour({ { 0.9, 0 }, { 0, 0.01 } }, inside * CF(-0.8, 0.045, 7), sombre(C.pierre, 0.35), { pans = 9, ouvert = true, uni = true })
	local bench = inside * CF(0, 0, DOS - 1.5)
	m.bois:pave(V(7.2, 0.35, 1.9), bench * CF(0, 3, 0), C.boisClair, { axe = 1, arete = 0.1, uni = true })
	m.bois:pave(V(6.8, 0.22, 1.6), bench * CF(0, 1, 0), C.bois, { uni = true })
	for _, x in { -3.3, 3.3 } do
		m.bois:pave(V(0.4, 2.9, 1.6), bench * CF(x, 1.45, 0), BOIS, { uni = true })
	end
	for i, box in { { -2, C.rouge, 1.4 }, { 0, C.bleu, 1.7 }, { 2.1, C.sapin, 1.3 } } do
		m.lisse:pave(V(box[3] :: number, 0.9, 1.1), bench * CF(box[1] :: number, 1.6, 0) * tourne(0, i * 7 - 12, 0), box[2] :: Color3, { arete = 0.07, uni = true })
	end
	-- Étau, bidon et bocal d'outils
	m.lisse:pave(V(0.8, 0.5, 0.8), bench * CF(-2.6, 3.42, -0.3), C.bleu, { arete = 0.08, uni = true })
	m.lisse:pave(V(0.9, 0.5, 0.3), bench * CF(-2.6, 3.86, -0.55), C.bleu, { arete = 0.06, uni = true })
	m.lisse:pave(V(0.9, 0.5, 0.3), bench * CF(-2.6, 3.86, -0.05), C.bleu, { arete = 0.06, uni = true })
	m.lisse:tour({ { 0.4, 0 }, { 0.4, 0.7 }, { 0.14, 0.9 }, { 0.14, 1.1 }, { 0, 1.12 } }, bench * CF(-1.2, 3.18, 0.1), C.jaune, { pans = 8, uni = true })
	m.lisse:pave(V(1.7, 0.8, 1), bench * CF(1, 3.58, 0), C.acier, { arete = 0.09, uni = true })
	for i = 0, 2 do
		m.lisse:cylindre(0.4, 0.34, bench * CF(0.5 + i * 0.5, 4.16, 0), C.fer, 7, { uni = true })
	end
	m.lisse:tour({ { 0.34, 0 }, { 0.4, 0.62 }, { 0.32, 0.62 }, { 0.26, 0.1 }, { 0, 0.1 } }, bench * CF(2.8, 3.18, -0.2), C.rouge, { pans = 8, uni = true })
	Outillage.panneau(m, inside * CF(0, 5.9, DOS - 0.75) * CFrame.identity)
	Outillage.rayonnage(m, inside * CF(-LARGE + 1.3, 0, 9.4) * tourne(0, -90, 0), C.bleu)
	Outillage.servante(m, inside * CF(LARGE - 1.4, 0, 6) * tourne(0, 70, 0))
	Outillage.compresseur(m, inside * CF(LARGE - 1.2, 0, 10) * tourne(0, 90, 0))
	Outillage.tonneau(m, inside * CF(-LARGE + 1.5, 0, 5), C.bleu, 150)
	Outillage.suspension(m, V(0, MURS + 4.5, 8), MURS - SOL - 2.2, C.sapin) -- pendue au faîte
end

-- Toit à deux pans, faîte vers la cour, et ses pignons de planches
local function toiture(m: any)
	Batir.comble(m, LONG, LARGE * 2, MURS, { { 0, 4.7 }, { LARGE + 1.05, 0 } }, ATELIER, Batir.BLANC, { debord = 1.3, large = 1.6, rangs = 4, rive = 0.7, pignon = { m.mur, PLANCHES }, planche = 1.1 })
	-- Tuyau du poêle et son chapeau
	m.metal:tour({ { 0.34, 0 }, { 0.34, 3.4 }, { 0.44, 3.42 }, { 0.44, 3.7 }, { 0.3, 3.72 }, { 0.3, 4 } }, CF(2.2, SOL + 9, 12), C.acier, { pans = 8, uni = true })
	m.metal:tour({ { 0.62, 4.1 }, { 0, 4.6 } }, CF(2.2, SOL + 9, 12), C.fer, { pans = 8, uni = true })
end

----------------------------------------------------------------------------------------------------
-- La borne

-- Ses deux écrans, sur le pupitre : { x, y, z } du milieu, largeur, hauteur, inclinaison
local PUPITRE = CF(0, 3.05, -0.72) * tourne(36, 0, 0)
local ECRAN = Vector2.new(1.75, 1.5)

local function borne(m: any)
	-- Socle de pierre et sa margelle fleurie
	m.lisse:tour({ { 2.2, 0 }, { 2.2, 0.34 }, { 2, 0.46 } }, CFrame.identity, clair(C.pierre, 0.12), { pans = 8, force = 0.6 })
	-- Fût : un pupitre arrondi, rouge à bandeau crème
	m.lisse:pave(V(2.5, 2.4, 1.5), CF(0, 1.6, 0.1), C.rouge, { arete = 0.2, haut = { 1.1, 0.94 }, force = 0.5 })
	m.lisse:pave(V(2.9, 0.26, 1.72), CF(0, 0.6, 0.1), C.creme, { arete = 0.07, uni = true })
	Roues.epi(m.lisse, CF(0, 1.75, -0.72), 1.15)
	-- Pupitre incliné vers la cour : cadre, deux creux d'écran, un bouton chacun
	m.lisse:pave(V(4.7, 2.3, 0.5), PUPITRE * CF(0, 0, 0.3), C.rougeSombre, { arete = 0.16, uni = true })
	m.lisse:pave(V(4.34, 1.94, 0.12), PUPITRE * CF(0, 0, 0.04), C.creme, { arete = 0.05, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(ECRAN.X + 0.18, ECRAN.Y + 0.18, 0.08), PUPITRE * CF(s * 1.04, 0.06, -0.02), C.encre, { arete = 0.03, uni = true })
		m.lisse:tour({ { 0.17, 0 }, { 0.14, 0.09 }, { 0, 0.11 } }, PUPITRE * CF(s * 1.04, -0.84, -0.02) * DEVANT, if s > 0 then C.rouge else C.bleu, { pans = 8, uni = true })
	end
	-- Deux montants, un petit toit rouge et l'emblème qu'on voit de loin
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.34, 4.7, 0.34), CF(s * 1.75, 2.75, 0.75), BOIS, { axe = 2, arete = 0.07, force = 0.4 })
		m.bois:tube({ V(s * 1.75, 4.2, 0.75), V(s * 1.75, 4.95, -0.35) }, 0.24, BOIS, { pans = 4, uni = true, ouvert = true })
	end
	m.lisse:pave(V(3.5, 1.7, 0.2), CF(0, 4.1, 0.78), PLANCHES, { arete = 0.05, uni = true })
	Batir.toit(m, 5, { { 0, 1 }, { 1.45, 0 } }, CF(0, 5.05, 0.2), TOIT, { large = 1.05, rangs = 2, rive = 0.4, couche = m.lisse })
	Outillage.embleme(m, CF(0, 6.75, 0.2), 0.46)
	m.lisse:pave(V(0.18, 0.5, 0.18), CF(0, 6.2, 0.2), C.fer, { uni = true })
	m.lumiere:pave(V(3.2, 0.14, 0.2), CF(0, 4.92, -0.5), C.lampe, { uni = true })
	-- Derrière : le plan des deux places, à la craie
	local back = CF(0, 4.1, 0.9) * tourne(0, 180, 0)
	m.lisse:pave(V(2.9, 1.3, 0.08), back, C.sapin:Lerp(C.encre, 0.55), { arete = 0.03, uni = true })
	for _, s in { -1, 1 } do
		for _, x in { 0.25, 1.15 } do
			m.lisse:pave(V(0.07, 0.8, 0.03), back * CF(s * x, 0, -0.05), C.creme, { uni = true })
		end
		m.lisse:pave(V(0.97, 0.07, 0.03), back * CF(s * 0.7, 0.4, -0.05), C.creme, { uni = true })
	end
end

-- Ce que montre l'écran d'une place : l'icône de son véhicule ; "" : place libre
function Garage.montre(model: Instance, place: string, icon: string)
	local screen = model:FindFirstChild(if place == "player" then "Ecran1" else "Ecran2") :: BasePart?
	if not screen or screen:GetAttribute("Icone") == icon then
		return
	end
	screen:SetAttribute("Icone", icon)
	screen:ClearAllChildren()
	if icon == "" then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.4
	gui.MaxDistance = 90
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local side = ECRAN.Y * 0.94 * gui.PixelsPerStud
	Icone.draw(gui, icon, { position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(side, side), pixels = side })
	gui.Parent = screen
end

----------------------------------------------------------------------------------------------------

-- Ce qui arrête le joueur et les véhicules
local function obstacles(model: Instance, base: CFrame)
	local function mur(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, material: Enum.Material?)
		Bloc.mur(model, V(x1 - x0, y1 - y0, z1 - z0), base * CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), material)
	end
	mur(-COTE, COTE, SOL - 1, SOL, -DEMI, DEMI, Enum.Material.Slate)
	for _, s in { -1, 1 } do
		mur(math.min(s * LARGE, s * (LARGE - 0.6)), math.max(s * LARGE, s * (LARGE - 0.6)), SOL, MURS, AVANT - 0.4, DOS)
	end
	mur(-LARGE, LARGE, SOL, MURS, DOS - 2.4, DOS + 0.2)
	mur(-LARGE, -LARGE + 2.2, SOL, 5.6, 4, 12)
	mur(LARGE - 2.2, LARGE, SOL, 3, 5, 11.6)
end

-- Le garage, sans ses deux stations. « Borne » : la pièce qui porte l'invite.
function Garage.build(parent: Instance, base: CFrame): Model
	local model = Bloc.model(parent, "Garage")
	Bloc.moule(model, "garage:dalle", base, dalle, { ombre = false })
	local shed = Bloc.moule(model, "garage:atelier", base, atelier, { fondre = { "metal" } })
	local roof = Bloc.moule(model, "garage:toit", base, toiture, { fondre = { "metal", "bois", "mur" }, teinte = { toit = TOIT } })
	local stand = base * CF(0, SOL, BORNE)
	local kiosk = Bloc.moule(model, "garage:borne", stand, borne, { fondre = { "bois" } })
	for _, group in { shed, roof, kiosk } do
		if group.lumiere then
			group.lumiere:AddTag("Lampe")
		end
	end
	obstacles(model, base)
	Bloc.mur(model, V(4.2, 5, 2.6), stand * CF(0, 2.5, 0))
	for i, s in { 1, -1 } do
		local screen = Bloc.ghost(Bloc.part(model, V(ECRAN.X, ECRAN.Y, 0.05), stand * PUPITRE * CF(s * 1.04, 0.06, -0.08), clair(C.vitre, 0.35)))
		screen.Name = `Ecran{i}`
	end
	local board = Bloc.ghost(Bloc.part(model, V(6, 1.15, 0.05), base * CF(0, SOL + 8.85, AVANT - 0.98), C.rougeSombre))
	board.Name = "Enseigne"
	Bloc.lettres(board, "sign_garage", Enum.NormalId.Front, clair(C.creme, 0.3))
	-- Devant la borne, où se tenir pour choisir
	local pad = Marquage.build(model, stand * CF(0, 0, -3), 5.6, 2.6)
	pad.Name = "Borne"
	local press = Bloc.prompt(pad, "prompt_garage", "Garage")
	press.MaxActivationDistance = 9
	press:SetAttribute("FarmOnly", true)

	-- Bordures et haies sur les trois côtés fermés
	local function at(x: number, z: number): Vector3
		return base * V(x, 0, z)
	end
	for _, s in { -1, 1 } do
		Voirie.bordure(model, at(s * COTE, -DEMI), at(s * COTE, DEMI), base:VectorToWorldSpace(V(s, 0, 0)))
		Jardins.haie(model, at(s * (COTE + 1.3), -DEMI + 1), at(s * (COTE + 1.3), DEMI + 1.3))
	end
	Voirie.bordure(model, at(-COTE, DEMI), at(COTE, DEMI), base:VectorToWorldSpace(V(0, 0, 1)))
	Jardins.haie(model, at(-COTE - 1.3, DEMI + 1.3), at(COTE + 1.3, DEMI + 1.3))
	return model
end

return Garage
