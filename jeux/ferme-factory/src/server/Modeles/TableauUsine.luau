-- Le panneau d'affichage de l'usine, et le voyant posé à côté de chaque bâtiment. Une plaque de tôle rivetée entre deux poteaux,
-- des rouages au fronton et un gros voyant au sommet ; chaque appareil écrit sur l'écran (tag « PanneauUsine », voir
-- client/PanneauUsine). Leurs couleurs et leurs nombres viennent de Services/UsineService. Repère : au sol, au milieu, face vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Batir = require(script.Parent.Batir)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)
local Voirie = require(script.Parent.Voirie)

local TableauUsine = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local DEVANT = tourne(-90, 0, 0) -- un tour qui regarde vers -Z
local VERT = Bloc.rgb(Config.Factory.lights.run)

local LARGE, HAUT, MILIEU = 13, 9.2, 6.6 -- l'écran, et la hauteur de son milieu
local BAS, SOMMET = MILIEU - HAUT / 2, MILIEU + HAUT / 2
local MAT = 1.3 -- taille des voyants
local PHARE = CF(0, SOMMET + 3.05, 0)

-- Roue dentée, face vers -Z
local function rouage(m: any, cf: CFrame, radius: number, teeth: number, color: Color3)
	m.lisse:tour({ { 0, -0.16 }, { radius * 0.84, -0.16 }, { radius * 0.84, 0.16 }, { radius * 0.62, 0.16 }, { radius * 0.58, 0.05 }, { radius * 0.3, 0.05 }, { radius * 0.26, 0.24 }, { 0, 0.24 } }, cf * DEVANT, color, { pans = teeth * 2, uni = true })
	for i = 0, teeth - 1 do
		m.lisse:pave(V(radius * 0.3, radius * 0.3, 0.28), cf * tourne(0, 0, i * 360 / teeth) * CF(0, radius * 0.92, 0), color, { arete = 0.04, uni = true })
	end
	m.lisse:tour({ { radius * 0.14, 0 }, { radius * 0.14, 0.34 }, { 0, 0.34 } }, cf * DEVANT, C.fer, { pans = 6, uni = true })
end

local function cadre(m: any)
	for _, s in { -1, 1 } do
		local x = s * (LARGE / 2 + 0.6)
		-- Poteau de bois chaussé de pierre et cerclé de fer
		m.pierre:pave(V(1.7, 0.9, 1.7), CF(x, 0.42, 0.1), C.pierre, { arete = 0.16, uni = true })
		m.pierre:pave(V(1.35, 0.3, 1.35), CF(x, 1, 0.1), clair(C.pierre, 0.14), { arete = 0.1, uni = true })
		m.bois:pave(V(0.82, SOMMET + 0.2, 0.82), CF(x, (SOMMET + 0.2) / 2 + 0.7, 0.1), C.boisSombre, { axe = 2, arete = 0.12, force = 0.6 })
		for _, y in { 1.5, MILIEU, SOMMET + 0.3 } do
			m.metal:pave(V(0.98, 0.3, 0.98), CF(x, y, 0.1), C.fer, { arete = 0.05, uni = true })
			m.lisse:losange(V(0.22, 0.22, 0.12), CF(x, y, -0.42), C.jaune, { uni = true })
		end
		m.lisse:tour({ { 0.66, 0 }, { 0.66, 0.16 }, { 0.3, 0.55 }, { 0, 0.72 } }, CF(x, SOMMET + 0.9, 0.1), C.turquoise, { pans = 8, uni = true })
		-- Jambe de force derrière, et le câble qui descend au sol
		m.bois:pave(V(0.44, 5.2, 0.44), CF(x, 2.5, 1.35) * tourne(28, 0, 0), C.bois, { axe = 2, arete = 0.06, uni = true })
		m.pierre:pave(V(0.9, 0.4, 0.9), CF(x, 0.16, 2.5), C.pierre, { arete = 0.1, uni = true })
	end
	-- Dos en planches, devant une plaque de tôle
	Batir.planches(m.bois, LARGE + 0.5, HAUT + 0.4, CF(0, BAS - 0.2, 0.42) * tourne(0, 180, 0), C.bois, { large = 1.2 })
	m.lisse:pave(V(LARGE + 0.5, HAUT + 0.5, 0.3), CF(0, MILIEU, 0.16), sombre(C.turquoise, 0.45), { uni = true })
	-- Bordure de tôle turquoise, rivetée
	for _, s in { -1, 1 } do
		m.lisse:pave(V(LARGE + 1, 0.5, 0.62), CF(0, MILIEU + s * (HAUT / 2 + 0.22), -0.04), C.turquoise, { arete = 0.1, uni = true })
		m.lisse:pave(V(0.5, HAUT + 0.2, 0.62), CF(s * (LARGE / 2 + 0.22), MILIEU, -0.04), C.turquoise, { arete = 0.1, uni = true })
		for i = 0, 7 do
			m.lisse:losange(V(0.2, 0.2, 0.14), CF((i - 3.5) * LARGE / 8, MILIEU + s * (HAUT / 2 + 0.24), -0.37), C.acier, { uni = true })
		end
		for i = 0, 4 do
			m.lisse:losange(V(0.2, 0.2, 0.14), CF(s * (LARGE / 2 + 0.24), MILIEU + (i - 2) * HAUT / 5, -0.37), C.acier, { uni = true })
		end
		for _, t in { -1, 1 } do
			m.metal:pave(V(0.9, 0.9, 0.74), CF(s * (LARGE / 2 + 0.16), MILIEU + t * (HAUT / 2 + 0.16), -0.04), C.fer, { arete = 0.14, uni = true })
		end
	end
	-- Bande de chantier jaune et brune sous l'écran, entre deux lisses
	m.lisse:pave(V(LARGE + 0.4, 0.7, 0.3), CF(0, BAS - 0.85, 0), C.jaune, { arete = 0.06, uni = true })
	for i = 0, 8 do
		local x = (i - 4) * LARGE / 9
		m.lisse:contour({ Vector2.new(x - 0.5, -0.35), Vector2.new(x, -0.35), Vector2.new(x + 0.45, 0.35), Vector2.new(x - 0.05, 0.35) }, 0.05, CF(0, BAS - 0.85, -0.16), C.encre, { uni = true })
	end
	-- Fronton : une poutre, trois rouages qui s'engrènent et le pied du gros voyant
	m.bois:pave(V(LARGE + 2.4, 0.5, 1.5), CF(0, SOMMET + 0.72, 0.1), C.boisSombre, { axe = 1, arete = 0.1, uni = true })
	rouage(m, CF(0, SOMMET + 1.75, -0.3), 1.15, 10, C.jaune)
	rouage(m, CF(-1.78, SOMMET + 1.5, -0.3) * tourne(0, 0, 14), 0.78, 8, C.orange)
	rouage(m, CF(1.78, SOMMET + 1.5, -0.3) * tourne(0, 0, 14), 0.78, 8, C.turquoise)
	m.metal:tour({ { 0.7, -0.95 }, { 0.7, -0.75 }, { 0.3, -0.6 }, { 0.3, -0.62 } }, PHARE * CF(0, 0, 0.2), C.fer, { pans = 8, uni = true })
	m.metal:tour({ { 0.34, -2.1 }, { 0.34, -0.62 }, { 0.72, -0.55 }, { 0.72, -0.4 }, { 0, -0.4 } }, PHARE, C.fer, { pans = 8, uni = true })
	m.metal:tour({ { 0.74, 0.5 }, { 0.74, 0.62 }, { 0.3, 0.95 }, { 0, 1 } }, PHARE, C.fer, { pans = 8, uni = true })
	-- Tuyau de cuivre qui court sur le côté jusqu'au sol, avec son manomètre
	local side = LARGE / 2 + 1.25
	m.lisse:tube({ V(LARGE / 2 - 1, SOMMET + 1.1, 0.9), V(side, SOMMET + 1.1, 0.9), V(side, 3, 0.9), V(side, 0, 0.9) }, 0.3, C.brique, { pans = 6, uni = true })
	m.lisse:tour({ { 0.5, -0.1 }, { 0.5, 0.14 }, { 0.38, 0.14 }, { 0.38, 0.06, C.creme }, { 0, 0.06, C.creme } }, CF(side, 4.2, 0.62) * DEVANT, C.jaune, { pans = 10, uni = true })
	m.lisse:pave(V(0.07, 0.34, 0.05), CF(side, 4.2, 0.53) * tourne(0, 0, -40) * CF(0, 0.12, 0), C.rouge, { uni = true })
	for i, spot in { { -5.2, -0.9 }, { -6.9, 0.8 }, { 5, -0.95 }, { 1.2, 0.5 }, { -2, 0.35 } } do
		Voirie.touffe(m.lisse, V(spot[1], 0, spot[2]), 0.6 + (i % 2) * 0.15, i)
	end
end

-- Une ampoule qui change de couleur : pas un moulage, pour que l'appareil la montre pareille de près et de loin
local function ampoule(parent: Instance, cf: CFrame, height: number, diameter: number): BasePart
	local globe = Bloc.ghost(Bloc.cylinder(parent, height, diameter, cf, VERT, Enum.Material.Neon))
	globe.Name = "Ampoule"
	globe.CastShadow = false
	return globe
end

-- Pose le panneau : son écran et son gros voyant s'y trouvent par leur nom, « Ecran » et « Ampoule »
function TableauUsine.build(parent: Instance, cf: CFrame): Model
	local model = Bloc.model(parent, "TableauUsine")
	Bloc.moule(model, "tableau-usine", cf, cadre, { fondre = { "metal", "pierre" } })
	Bloc.mur(model, V(LARGE + 2.2, SOMMET + 1, 1.1), cf * CF(0, (SOMMET + 1) / 2, 0.15), Enum.Material.Wood)
	ampoule(model, cf * PHARE * CF(0, 0.05, 0), 0.95, 1.15)
	local screen = Bloc.ghost(Bloc.part(model, V(LARGE, HAUT, 0.05), cf * CF(0, MILIEU, -0.03), sombre(C.sapin, 0.6)))
	screen.Name = "Ecran"
	screen:AddTag("PanneauUsine")
	return model
end

-- Petit mât rivé au sol, sa lampe sous un chapeau
local function mat(m: any)
	m.pierre:tour({ { 0.62, 0 }, { 0.62, 0.3 }, { 0.44, 0.46 }, { 0, 0.46 } }, CF(0, 0, 0), C.pierre, { pans = 8, uni = true })
	m.metal:cylindre(3.1, 0.3, CF(0, 2, 0), C.fer, 6, { uni = true })
	for i = 0, 2 do
		m.lisse:cylindre(0.3, 0.4, CF(0, 1.1 + i * 0.62, 0), if i % 2 == 0 then C.jaune else C.creme, 6, { uni = true })
	end
	m.lisse:tour({ { 0.2, 3.2 }, { 0.56, 3.42 }, { 0.56, 3.58 }, { 0, 3.58 } }, CF(0, 0, 0), C.turquoise, { pans = 8, uni = true })
	m.lisse:tour({ { 0.6, 4.4 }, { 0.6, 4.52 }, { 0.22, 4.82 }, { 0, 4.86 } }, CF(0, 0, 0), C.turquoise, { pans = 8, uni = true })
	-- Cage de fer autour de l'ampoule
	for i = 0, 3 do
		m.metal:pave(V(0.08, 0.86, 0.08), tourne(0, i * 90 + 45, 0) * CF(0, 3.99, -0.5), C.fer, { uni = true })
	end
end

function TableauUsine.voyant(parent: Instance, cf: CFrame): Model
	local model = Bloc.model(parent, "Voyant")
	Bloc.moule(model, "voyant-usine", cf, mat, { fondre = { "metal", "pierre" }, echelle = MAT })
	ampoule(model, cf * CF(0, 3.99 * MAT, 0), 0.84 * MAT, 0.84 * MAT)
	return model
end

return TableauUsine
