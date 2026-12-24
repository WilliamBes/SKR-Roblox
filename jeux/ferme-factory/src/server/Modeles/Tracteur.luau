-- Le tracteur et sa remorque en bois, pour dix caisses : grandes roues à chevrons, moteur apparent sous son long capot, pot
-- d'échappement, poste de conduite sous un toit rayé. La remorque est un sous-modèle accroché par l'attelage : elle tourne
-- avec un temps de retard (voir client/Vehicule).
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Tracteur = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, profil, section = Roues.tourne, Roues.profil, Roues.section

local BIG, SMALL = 2.1, 1.3 -- rayon des roues
local REAR, FRONT = 0.75, -4.7
local HITCH = 2.9 -- l'attelage, derrière le conducteur
local FLOOR = 2.3 -- plateau de la remorque
local BED = 7.6 -- son milieu
local STEP = 2.38 -- plancher du poste de conduite
local PAINT = C.rouge
local DARK = C.fer:Lerp(C.encre, 0.25)
local OR = C.jaune

function Tracteur.racks(half: number): { CFrame }
	local places = Roues.grid(FLOOR, { -1.2, 1.2 }, { BED - 2, BED, BED + 2 }, 1, half)
	local top = Roues.grid(FLOOR + 2 * half + 0.04, { -1.2, 1.2 }, { BED - 1, BED + 1 }, 1, half)
	return table.move(top, 1, #top, #places + 1, places)
end

-- Triangle orange des engins lents. cf : son centre, face vers +Z
local function lent(m: any, cf: CFrame, size: number)
	local function triangle(r: number): { Vector2 }
		return profil(-r * 0.86, -r * 0.5, r * 0.86, -r * 0.5, 0, r)
	end
	m.lisse:contour(triangle(size), 0.08, cf, C.rouge, { uni = true })
	m.lumiere:contour(triangle(size * 0.66), 0.12, cf, C.orange, { uni = true })
end

local function moteur(m: any)
	-- Bloc, boîte, pont avant sur son pivot
	m.metal:pave(V(1.2, 1.1, 3.6), CF(0, 2.05, -3.5), DARK, { arete = 0.1 })
	m.metal:pave(V(1.5, 1.2, 2.6), CF(0, 1.95, -0.6), DARK, { arete = 0.12 })
	m.metal:tour({ { 0.5, -1.1 }, { 0.72, -0.8 }, { 0.72, 0.8 }, { 0.5, 1.1 } }, CF(0, BIG - 0.05, REAR) * Roues.COUCHE, C.fer, { pans = 10 })
	for _, s in { -1, 1 } do
		m.metal:cylindre(1, 0.5, CF(s * 1.3, BIG, REAR) * Roues.COUCHE, C.fer, 8, { uni = true })
		m.metal:cylindre(0.5, 0.34, CF(s * 1.3, SMALL, FRONT) * Roues.COUCHE, C.fer, 6, { uni = true })
		m.metal:tube({ V(s * 1.2, SMALL - 0.24, FRONT), V(s * 1.2, SMALL + 0.4, FRONT) }, 0.3, C.acier, { pans = 6, uni = true })
	end
	m.metal:pave(V(2.7, 0.34, 0.5), CF(0, SMALL + 0.24, FRONT), C.fer, { axe = 1, arete = 0.08, uni = true })
	m.metal:pave(V(0.6, 0.5, 1.4), CF(0, 1.6, FRONT + 0.1), DARK, { arete = 0.08, uni = true })
	-- Quatre cylindres à ailettes, bougies et leurs fils, sur chaque flanc
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local z = -2.3 - i * 0.72
			m.metal:pave(V(0.22, 0.62, 0.46), CF(s * 0.66, 2.24, z), C.acier, { arete = 0.04, uni = true })
			for k = 0, 2 do
				m.metal:pave(V(0.3, 0.06, 0.52), CF(s * 0.67, 2.04 + k * 0.2, z), C.fer, { uni = true })
			end
			if s < 0 then
				m.lisse:tube({ V(-0.78, 2.46, z), V(-0.98, 2.6, z + 0.1), V(-0.92, 2.72, z + 0.3) }, 0.07, OR, { pans = 4, uni = true })
			end
		end
	end
	-- Poulies, courroie et ventilateur, derrière la calandre
	for _, p in { { 0, 2.5, 0.34 }, { 0.42, 1.94, 0.2 }, { -0.3, 1.86, 0.24 } } do
		m.metal:tour({ { p[3], -0.05 }, { p[3] * 0.84, 0 }, { p[3], 0.05 } }, CF(p[1], p[2], -5.4) * Roues.DEVANT, C.acier, { pans = 10, uni = true })
	end
	m.lisse:tube({ V(0.3, 2.68, -5.41), V(0.62, 1.96, -5.41), V(0.42, 1.74, -5.41), V(-0.32, 1.62, -5.41), V(-0.53, 1.88, -5.41), V(-0.32, 2.6, -5.41) }, 0.07, C.encre, { pans = 4, uni = true })
	-- Collecteur et pot d'échappement, avec son clapet
	m.metal:tube({ V(0.78, 2.4, -2.3), V(0.98, 2.5, -2.6), V(0.98, 2.5, -4.2), V(0.78, 2.4, -4.46) }, 0.24, C.brique, { pans = 6, rayon = 0.2, segments = 2, uni = true })
	m.metal:tube({ V(0.98, 2.5, -3.4), V(1.12, 2.9, -3.4), V(1.12, 4.3, -3.4) }, 0.26, C.fer, { pans = 8, rayon = 0.2, segments = 2, uni = true })
	m.metal:tour({ { 0.16, 4.2 }, { 0.26, 4.34 }, { 0.26, 5.2 }, { 0.16, 5.34 }, { 0.14, 5.9 } }, CF(1.12, 0, -3.4), C.acier, { pans = 8, uni = true })
	for i = 0, 3 do
		m.metal:pave(V(0.05, 0.6, 0.09), CF(1.12, 4.77, -3.4) * CFrame.Angles(0, i * math.pi / 2 + 0.4, 0) * CF(0.26, 0, 0), C.fer, { uni = true })
	end
	m.metal:cylindre(0.06, 0.36, CF(1.12, 6, -3.28) * tourne(-34, 0, 0), C.fer, 8, { uni = true })
	-- Filtre à air, à gauche
	m.metal:tour({ { 0.1, 3 }, { 0.12, 4.1 }, { 0.3, 4.16 }, { 0.3, 4.5 }, { 0.16, 4.66 }, { 0, 4.66 } }, CF(-0.62, 0, -3), C.acier, { pans = 8, uni = true })
end

local function capot(m: any)
	-- Capot arrondi, à bande crème, qui s'amincit vers la calandre
	local function coupe(z: number, w: number, top: number, low: number): { Vector3 }
		return section(z, { { w * 0.3, top }, { w * 0.78, top - 0.12 }, { w, top - 0.5 }, { w, low } })
	end
	m.lisse:peau({ coupe(-5.86, 0.78, 3.86, 2.66), coupe(-5.5, 0.86, 3.98, 2.6), coupe(-3.6, 0.94, 4.1, 2.62), coupe(-1.76, 1.02, 4.22, 2.6) }, PAINT, { bouts = true, boucle = true, force = 0.7 })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.05, 0.2, 3.9), CF(s * 0.97, 3.36, -3.74) * tourne(0, s * -2.2, 0), C.creme, { arete = 0.02, uni = true })
		-- Ouïes
		for i = 0, 5 do
			m.lisse:pave(V(0.05, 0.42, 0.1), CF(s * 0.96, 2.98, -2.4 - i * 0.3) * tourne(-14, 0, 0), sombre(PAINT, 0.45), { uni = true })
		end
		-- Phares sur leur bras
		m.metal:tube({ V(s * 0.8, 3, -5.2), V(s * 1.2, 3.1, -5.3) }, 0.14, C.fer, { pans = 5, uni = true })
		Roues.phare(m, CF(s * 1.24, 3.3, -5.5), 0.34, PAINT)
	end
	-- Calandre haute : cadre crème, barreaux et écusson
	m.lisse:contour(profil(-0.66, -0.62, -0.72, 0.3, -0.42, 0.56, 0.42, 0.56, 0.72, 0.3, 0.66, -0.62), 0.16, CF(0, 3.24, -5.92), C.creme, { arete = 0.05, uni = true })
	m.lisse:contour(profil(-0.53, -0.5, -0.58, 0.24, -0.34, 0.44, 0.34, 0.44, 0.58, 0.24, 0.53, -0.5), 0.2, CF(0, 3.24, -5.92), DARK, { uni = true })
	for i = -2, 2 do
		m.metal:pave(V(0.09, 0.86, 0.1), CF(i * 0.2, 3.2, -6.03), Roues.CHROME, { arete = 0.02, uni = true })
	end
	m.lisse:tour({ { 0.27, -0.05 }, { 0.27, 0.05 }, { 0.22, 0.08 }, { 0, 0.08 } }, CF(0, 3.62, -6.08) * Roues.DEVANT, OR, { pans = 10, uni = true })
	Roues.epi(m.lisse, CF(0, 3.62, -6.19), 0.38, C.rouge)
	m.metal:tour({ { 0.13, 0 }, { 0.2, 0.05 }, { 0.2, 0.13 }, { 0.1, 0.2 }, { 0, 0.2 } }, CF(0, 3.96, -5.4), Roues.CHROME, { pans = 8, uni = true })
	-- Masse avant et crochet
	for i = -1, 1 do
		m.metal:pave(V(0.36, 0.62, 0.34), CF(i * 0.4, 2.02, -5.98), i == 0 and OR or PAINT, { arete = 0.06, uni = true })
	end
end

local function poste(m: any)
	-- Plancher strié, marchepieds, tableau de bord
	m.metal:pave(V(2.9, 0.16, 3), CF(0, STEP - 0.08, -0.3), DARK, { arete = 0.04, uni = true })
	for i = -4, 4 do
		m.metal:pave(V(2.7, 0.04, 0.07), CF(0, STEP + 0.01, -0.72 + i * 0.26), C.acier, { uni = true })
	end
	m.lisse:peau({ section(-1.8, { { 0.7, 4.34 }, { 1.02, 4.1 }, { 1.02, STEP } }), section(-1.42, { { 0.66, 4.24 }, { 0.94, 4 }, { 0.94, STEP } }) }, PAINT, { bouts = true, boucle = true, uni = true })
	for i, x in { -0.42, 0, 0.42 } do
		m.metal:tour({ { 0.19, 0 }, { 0.19, 0.05 }, { 0.15, 0.06 } }, CF(x, 3.78, -1.41) * tourne(90, 0, 0), Roues.CHROME, { pans = 8, uni = true })
		m.lisse:cylindre(0.03, 0.3, CF(x, 3.78, -1.35) * tourne(90, 0, 0), C.creme, 8, { uni = true })
		m.lisse:pave(V(0.03, 0.13, 0.02), CF(x, 3.8, -1.325) * tourne(0, 0, i * 40 - 90), C.rouge, { uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 1.42, STEP - 0.1, -1.5), V(s * 1.62, 1.3, -1.56), V(s * 1.62, 1.3, -0.86), V(s * 1.42, STEP - 0.1, -0.8) }, 0.1, C.fer, { pans = 5, uni = true })
		m.metal:pave(V(0.44, 0.1, 0.8), CF(s * 1.6, 1.3, -1.2), DARK, { arete = 0.03, uni = true })
		m.metal:pave(V(0.44, 0.1, 0.8), CF(s * 1.54, 1.84, -1.17), DARK, { arete = 0.03, uni = true })
		-- Pédales
		m.metal:tube({ V(s * 0.62, STEP + 0.02, -1.3), V(s * 0.62, STEP + 0.26, -1.06) }, 0.08, C.acier, { pans = 4, uni = true })
		m.lisse:pave(V(0.34, 0.06, 0.3), CF(s * 0.62, STEP + 0.28, -1.02) * tourne(32, 0, 0), C.encre, { arete = 0.02, uni = true })
	end
	-- Levier de vitesses et manette
	m.metal:tube({ V(0.42, STEP, -0.5), V(0.5, 3.3, -0.62) }, 0.08, Roues.CHROME, { pans = 4, uni = true })
	m.lisse:losange(V(0.24, 0.26, 0.24), CF(0.5, 3.4, -0.63), C.encre, { uni = true })
	m.metal:tube({ V(1.02, STEP, 0.5), V(1.06, 3.5, 0.14) }, 0.08, Roues.CHROME, { pans = 4, uni = true })
	m.lisse:losange(V(0.24, 0.26, 0.24), CF(1.06, 3.6, 0.12), C.rouge, { uni = true })
	-- Siège sur sa lame de ressort
	local seat = Config.Vehicles.tractor.rider.seat
	m.metal:tube({ V(0, STEP, 1.1), V(0, 2.76, 1.2), V(0, 2.96, 0.6) }, 0.3, C.fer, { pans = 5, uni = true })
	Roues.siege(m, CF(0, seat[1], seat[2]), 1.5, 1.1)

	-- Ailes des grandes roues, leurs joues, leurs feux et une poignée
	for _, s in { -1, 1 } do
		local at = CF(s * 2.12, BIG, REAR)
		Roues.aile(m.lisse, at, BIG + 0.14, 1.36, -98, 72, PAINT, { pans = 9, epais = 0.08 })
		m.lisse:tour({ { BIG + 0.1, -0.05 }, { BIG + 0.36, -0.05 }, { BIG + 0.36, 0.08 }, { BIG + 0.1, 0.08 } }, at * CF(s * 0.72, 0, 0) * Roues.COUCHE, C.creme, { de = -98, a = 72, pans = 9, boucle = true, uni = true })
		m.lisse:contour(profil(-1.6, 2.6, -1.36, 3.5, -0.7, 4.16, 0, 4.36, 0.8, 4.2, 1.3, 3.8, 1.24, STEP, -1.5, STEP), 0.1, CF(s * 1.42, 0, REAR) * Roues.PROFIL, PAINT, { arete = 0.03 })
		m.metal:tube({ V(s * 1.5, 4.4, 0), V(s * 1.5, 4.74, 0.1), V(s * 1.5, 4.74, 0.9), V(s * 1.5, 4.36, 1.1) }, 0.1, Roues.CHROME, { pans = 5, uni = true })
		m.lumiere:tour({ { 0.15, 0 }, { 0.15, 0.14 }, { 0.08, 0.22 }, { 0, 0.22 } }, CF(s * 2.3, 4.48, 0.4), C.orange, { pans = 8, uni = true })
		Roues.feu(m, CF(s * 2.2, 3.62, REAR + 2.02) * tourne(-46, 0, 0), V(0.5, 0.26, 0.1))
		-- Bras d'attelage
		m.metal:tube({ V(s * 0.6, 1.9, 1.5), V(s * 0.5, 1.2, 2.5), V(s * 0.42, 1.2, HITCH - 0.1) }, 0.16, C.acier, { pans = 5, uni = true })
		m.metal:tube({ V(s * 0.56, 2.9, 1.6), V(s * 0.5, 1.24, 2.46) }, 0.1, C.fer, { pans = 4, uni = true })
	end
	m.metal:pave(V(0.5, 0.24, 1.6), CF(0, 1.42, 2.2), C.fer, { arete = 0.05, uni = true })
	m.metal:tour({ { 0.12, 0 }, { 0.12, 0.2 }, { 0.2, 0.26 }, { 0.2, 0.34 }, { 0, 0.34 } }, CF(0, 1.5, HITCH), OR, { pans = 8, uni = true })
	-- Caisse à outils et bidon
	m.lisse:pave(V(0.46, 0.5, 0.9), CF(-1.16, 2.66, -1.32), OR, { arete = 0.05, uni = true })
	m.metal:pave(V(0.5, 0.06, 0.94), CF(-1.16, 2.86, -1.32), DARK, { uni = true })

	-- Toit rayé sur quatre poteaux, avec son lambrequin et un gyrophare
	local roof = Config.Vehicles.tractor.lift + 7.05
	for _, s in { -1, 1 } do
		m.bois:pave(V(0.22, roof - STEP - 0.2, 0.22), CF(s * 1.24, (roof + STEP) / 2 - 0.1, -1.5), C.boisSombre, { axe = 2, arete = 0.05, uni = true })
		m.bois:pave(V(0.22, roof - 3.7, 0.22), CF(s * 1.24, (roof + 3.7) / 2 - 0.1, 1.9), C.boisSombre, { axe = 2, arete = 0.05, uni = true })
		m.bois:pave(V(0.2, 0.2, 3.6), CF(s * 1.24, roof - 0.24, 0.2), C.bois, { axe = 3, arete = 0.04, uni = true })
	end
	for i = 0, 6 do
		local x = (i - 3) * 0.56
		local h = 0.3 - math.abs(i - 3) * 0.075
		local tint = if i % 2 == 0 then PAINT else C.creme
		m.lisse:pave(V(0.58, 0.14, 4.5), CF(x, roof + h, 0.2) * tourne(0, 0, (i - 3) * -7), tint, { arete = 0.03, uni = true })
		for _, z in { -2.05, 2.45 } do
			m.lisse:contour(profil(-0.28, 0, 0.28, 0, 0.28, -0.24, 0, -0.42, -0.28, -0.24), 0.07, CF(x, roof + h, z), tint, { uni = true })
		end
	end
	m.metal:cylindre(0.1, 0.44, CF(0, roof + 0.42, 1.4), DARK, 8, { uni = true })
	m.lumiere:tour({ { 0.17, 0 }, { 0.17, 0.26 }, { 0.09, 0.36 }, { 0, 0.36 } }, CF(0, roof + 0.46, 1.4), C.orange, { pans = 8, uni = true })
end

-- La remorque : plancher, ridelles ferrées à ranchers, timon et essieu
local function remorque(m: any)
	local at = CF(0, FLOOR, BED)
	Roues.planches(m, at, 5, 6.6, 7, 0.18)
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 0.16, 1.55, HITCH + 0.1), V(s * 1.5, 1.86, BED - 3.1), V(s * 1.5, 1.86, BED + 3.1) }, 0.24, C.fer, { pans = 5, uni = true })
		for i = 0, 1 do
			m.bois:pave(V(0.13, 0.42, 6.6), at * CF(s * 2.5, 0.24 + i * 0.46, 0), if i == 0 then C.bois else C.boisClair, { axe = 3, arete = 0.035, uni = true })
		end
		m.lisse:pave(V(0.18, 0.3, 6.66), at * CF(s * 2.5, 1.06, 0), PAINT, { axe = 3, arete = 0.05 })
		for _, z in { -3.1, -1.05, 1.05, 3.1 } do
			m.bois:pave(V(0.24, 1.6, 0.26), at * CF(s * 2.64, 0.5, z), C.boisSombre, { axe = 2, arete = 0.05, uni = true })
			m.metal:pave(V(0.28, 0.12, 0.3), at * CF(s * 2.64, 0.24, z), C.fer, { arete = 0.02, uni = true })
			m.lisse:losange(V(0.1, 0.12, 0.12), at * CF(s * 2.78, 0.72, z), OR, { uni = true })
		end
		-- Pattes d'essieu, garde-boue et feux
		m.metal:contour(profil(-0.5, 1.72, 0.5, 1.72, 0.2, SMALL - 0.1, -0.2, SMALL - 0.1), 0.2, CF(s * 1.5, 0, BED + 0.6) * Roues.PROFIL, C.fer, { arete = 0.03, uni = true })
		Roues.aile(m.lisse, CF(s * 3.12, SMALL, BED + 0.6), SMALL + 0.14, 0.96, -72, 72, PAINT, { pans = 6, epais = 0.06 })
		Roues.feu(m, at * CF(s * 1.86, -0.32, 3.36), V(0.5, 0.26, 0.12))
		m.lisse:pave(V(0.05, 0.2, 0.34), at * CF(s * 2.6, -0.02, -2.2), C.orange, { arete = 0.02, uni = true })
	end
	m.metal:tour({ { 0.12, -0.12 }, { 0.26, -0.1 }, { 0.26, 0.1 }, { 0.12, 0.12 } }, CF(0, 1.66, HITCH), C.fer, { pans = 8, boucle = true, uni = true })
	m.metal:cylindre(5.6, 0.28, CF(0, SMALL, BED + 0.6) * Roues.COUCHE, C.fer, 6, { uni = true })
	for _, z in { -2.4, 0, 2.4 } do
		m.metal:pave(V(4.7, 0.18, 0.24), at * CF(0, -0.27, z), C.fer, { axe = 1, arete = 0.04, uni = true })
	end
	for k, z in { -3.3, 3.3 } do
		for i = 0, 1 do
			m.bois:pave(V(4.9, 0.42, 0.13), at * CF(0, 0.24 + i * 0.46, z), if i == 0 then C.boisClair else C.bois, { axe = 1, arete = 0.035, uni = true })
		end
		m.lisse:pave(V(5, 0.3, 0.18), at * CF(0, 1.06, z), PAINT, { axe = 1, arete = 0.05 })
		if k == 2 then
			for _, s in { -1, 1 } do
				m.metal:pave(V(0.14, 1.2, 0.08), at * CF(s * 1.5, 0.5, z + 0.1), C.fer, { arete = 0.02, uni = true })
			end
		end
	end
	Roues.epi(m.lisse, at * CF(1.2, 0.5, 3.42) * CFrame.Angles(0, math.pi, 0), 0.7)
	lent(m, at * CF(-0.3, 0.56, 3.44), 0.5)
	-- Béquille du timon
	m.metal:tube({ V(0.34, 1.7, HITCH + 0.9), V(0.34, 0.9, HITCH + 0.9) }, 0.14, C.acier, { pans = 5, uni = true })
	m.metal:cylindre(0.1, 0.36, CF(0.34, 0.88, HITCH + 0.9), C.fer, 6, { uni = true })
end

function Tracteur.build(model: Model, base: CFrame)
	local rider = Config.Vehicles.tractor.rider
	Roues.repere(model, base, CF(0, rider.seat[1], rider.seat[2]))
	Bloc.moule(model, "tracteur", base, function(m)
		moteur(m)
		capot(m)
		poste(m)
	end, { fondre = { "metal" } })
	local wheel = V(0, rider.steer[1], rider.steer[2])
	Roues.guidon(model, base, "tractor", function(m)
		local axis = CF(wheel) * tourne(rider.steer[3], 0, 0)
		Roues.volant(m, axis, 0.72, C.encre)
		m.metal:tube({ axis * V(0, -0.1, 0), axis * V(0, -1.3, 0) }, 0.16, C.fer, { pans = 6, uni = true })
	end)
	local function pneu(m: any)
		Roues.pneu(m, SMALL, 0.8, { crampons = { 10, 0.05, "pave" }, jante = OR, voile = OR, trous = 5, boulons = 5, cale = 0.54, creux = 0.4 })
	end
	for _, s in { -1, 1 } do
		Roues.roue(model, "Roue", "roue:tracteur", base * CF(s * 2.12, BIG, REAR), BIG, function(m)
			Roues.pneu(m, BIG, 1.15, { crampons = { 10, 0.16, "chevron" }, jante = OR, voile = OR, trous = 6, boulons = 6, cale = 0.52, creux = 0.3 })
		end, nil, s < 0)
		Roues.roue(model, "Roue", "roue:remorque", base * CF(s * 1.78, SMALL, FRONT), SMALL, pneu, 1, s < 0)
	end

	local group = Bloc.model(model, "Remorque")
	Roues.repere(group, base, CF(0, 1.5, HITCH))
	group:SetAttribute("Longueur", BED + 0.6 - HITCH) -- de l'attelage à l'essieu
	Bloc.moule(group, "remorque", base, remorque, { fondre = { "metal" } })
	for _, s in { -1, 1 } do
		Roues.roue(group, "Roue", "roue:remorque", base * CF(s * 3.1, SMALL, BED + 0.6), SMALL, pneu, nil, s < 0)
	end
end

return Tracteur
