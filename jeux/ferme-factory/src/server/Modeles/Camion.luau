-- Le camion de livraison : cabine avancée des années 50, grande calandre, enseigne sur le toit, et un long plateau à ridelles
-- pour vingt-quatre caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Camion = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, profil, section = Roues.tourne, Roues.profil, Roues.section
local CHROME = Roues.CHROME

local RADIUS = 1.6
local FRONT, BACK = -2.2, { 6.2, 9.7 } -- essieux
local TRACK = 3.1
local FLOOR = 3.45 -- plateau
local BED = 6.9 -- son milieu
local CABIN = 2.8 -- plancher de la cabine
local PAINT = C.jaune
local DARK = C.fer:Lerp(C.encre, 0.25)

function Camion.racks(half: number): { CFrame }
	return Roues.grid(FLOOR, { -2.4, 0, 2.4 }, { BED - 3, BED - 1, BED + 1, BED + 3 }, 2, half)
end

local function chassis(m: any)
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.32, 0.62, 15), CF(s * 1.3, 2.2, 3.6), DARK, { axe = 3, arete = 0.05, uni = true })
		for _, z in { FRONT, BACK[1], BACK[2] } do
			for i = 0, 2 do
				m.metal:pave(V(0.3, 0.09, 2.9 - i * 0.7), CF(s * 1.82, 1.44 - i * 0.1, z), C.acier, { axe = 3, uni = true })
			end
		end
		-- Réservoirs sanglés
		m.metal:tour({ { 0.4, -1.1 }, { 0.58, -1.02 }, { 0.62, -0.9 }, { 0.62, 0.9 }, { 0.58, 1.02 }, { 0.4, 1.1 } }, CF(s * 2.72, 1.92, 3.1) * Roues.DEVANT, CHROME, { pans = 12 })
		for _, z in { 2.5, 3.7 } do
			m.metal:tour({ { 0.62, -0.07 }, { 0.68, -0.07 }, { 0.68, 0.07 }, { 0.62, 0.07 } }, CF(s * 2.72, 1.92, z) * Roues.DEVANT, DARK, { pans = 12, boucle = true, uni = true })
			m.metal:pave(V(0.8, 0.2, 0.2), CF(s * 1.8, 2.3, z), DARK, { uni = true })
		end
		m.metal:cylindre(0.1, 0.26, CF(s * 2.92, 2.52, 2.2) * tourne(0, 0, s * -16), C.rouge, 8, { uni = true })
		-- Marchepieds de la cabine
		m.metal:pave(V(0.86, 0.12, 1.3), CF(s * 3.14, 1.34, 0.42), DARK, { arete = 0.03, uni = true })
		m.metal:pave(V(0.7, 0.12, 1.3), CF(s * 3.02, 2.14, 0.42), DARK, { arete = 0.03, uni = true })
		for _, z in { -0.18, 1.02 } do
			m.metal:tube({ V(s * 2.7, 2.6, z), V(s * 3.3, 1.34, z) }, 0.12, DARK, { pans = 4, uni = true })
		end
		-- Bavettes, avec leur œuf
		m.lisse:pave(V(1.3, 1.5, 0.08), CF(s * TRACK, 1.62, BACK[2] + 1.9), C.encre, { arete = 0.02, uni = true })
		m.lisse:boule(V(0.42, 0.56, 0.08), CF(s * TRACK, 1.52, BACK[2] + 1.96), C.creme, { pans = 8, uni = true })
	end
	for _, z in { -3.4, 0.4, 3.2, 7.9, 10.8 } do
		m.metal:pave(V(2.6, 0.4, 0.3), CF(0, 2.2, z), DARK, { axe = 1, uni = true })
	end
	m.metal:pave(V(5, 0.34, 0.4), CF(0, RADIUS, FRONT), DARK, { axe = 1, arete = 0.08, uni = true })
	for _, z in BACK do
		m.metal:cylindre(5.2, 0.36, CF(0, RADIUS, z) * Roues.COUCHE, DARK, 6, { uni = true })
		m.metal:tour({ { 0.2, -0.6 }, { 0.62, -0.32 }, { 0.62, 0.32 }, { 0.2, 0.6 } }, CF(0, RADIUS, z) * Roues.DEVANT, C.fer, { pans = 8, uni = true })
	end
	m.metal:tube({ V(0, 2, -0.4), V(0, RADIUS, BACK[2]) }, 0.28, C.acier, { pans = 6, uni = true })
	m.metal:pave(V(1.5, 1, 2.4), CF(0, 1.9, -2), DARK, { arete = 0.12, uni = true })
	-- Pot d'échappement debout derrière la cabine, sous sa grille
	m.metal:tube({ V(0.9, 1.7, 0.4), V(1.6, 1.6, 1.4), V(2.7, 1.8, 2.1), V(2.7, 8.3, 2.1), V(2.86, 8.8, 2.3) }, 0.26, C.acier, { pans = 8, rayon = 0.3, segments = 2, uni = true })
	m.metal:tour({ { 0.22, 4 }, { 0.32, 4.16 }, { 0.32, 6.8 }, { 0.22, 6.96 } }, CF(2.7, 0, 2.1), CHROME, { pans = 8, uni = true })
	for i = 0, 7 do
		m.metal:pave(V(0.06, 2.3, 0.1), CF(2.7, 5.48, 2.1) * CFrame.Angles(0, i * math.pi / 4 + 0.39, 0) * CF(0.32, 0, 0), DARK, { uni = true })
	end
	-- Filtre à air, de l'autre côté
	m.metal:tour({ { 0.16, 3.4 }, { 0.16, 5 }, { 0.42, 5.06 }, { 0.46, 5.5 }, { 0.36, 5.9 }, { 0, 6 } }, CF(-2.7, 0, 2.1), C.acier, { pans = 10, uni = true })
end

local function nez(m: any)
	-- Face avant bombée, qui s'élargit vers les portes
	local function coupe(z: number, w: number, top: number, low: number): { Vector3 }
		return section(z, { { w * 0.74, top }, { w * 0.93, top - 0.24 }, { w, top - 1 }, { w * 0.99, 3.42 }, { 2.36, 3.3 }, { 2.3, low } })
	end
	m.lisse:peau({
		section(-4.5, { { 1.5, 4.74 }, { 2, 4.46 }, { 2.2, 3.9 }, { 2.2, 3.3 }, { 2.16, 2.9 }, { 2.04, 2.1 } }),
		coupe(-4.2, 2.62, 5.06, 1.9),
		coupe(-3.6, 2.96, 5.2, 1.9),
		coupe(-2.9, 3.06, 5.24, 1.9),
	}, PAINT, { boucle = true, bouts = true, force = 0.8 })
	-- Calandre : cadre chromé, barres debout, écusson à l'épi
	m.metal:contour(profil(-1.5, 2.1, 1.5, 2.1, 1.66, 2.4, 1.5, 3.86, 1.14, 4.22, -1.14, 4.22, -1.5, 3.86, -1.66, 2.4), 0.2, CF(0, 0, -4.52), CHROME, { arete = 0.07, uni = true })
	m.lisse:contour(profil(-1.34, 2.24, 1.34, 2.24, 1.48, 2.46, 1.34, 3.78, 1.04, 4.08, -1.04, 4.08, -1.34, 3.78, -1.48, 2.46), 0.24, CF(0, 0, -4.52), sombre(DARK, 0.2), { uni = true })
	for i = -4, 4 do
		local h = 1.72 - math.max(0, math.abs(i) - 2) * 0.24
		m.metal:pave(V(0.13, h, 0.14), CF(i * 0.28, 2.26 + h / 2, -4.64), CHROME, { arete = 0.03, uni = true })
	end
	m.lisse:pave(V(3.1, 0.2, 0.2), CF(0, 3.06, -4.68), C.creme, { axe = 1, arete = 0.05, uni = true })
	m.lisse:tour({ { 0.44, -0.06 }, { 0.44, 0.08 }, { 0.36, 0.14 }, { 0, 0.14 } }, CF(0, 3.06, -4.72) * Roues.DEVANT, C.rouge, { pans = 12, uni = true })
	Roues.epi(m.lisse, CF(0, 3.06, -4.9), 0.62)
	m.lisse:pave(V(2.6, 0.12, 0.1), CF(0, 4.44, -4.52) * tourne(-20, 0, 0), C.creme, { axe = 1, arete = 0.03, uni = true })

	for _, s in { -1, 1 } do
		-- Ailes, phares sous leur casquette, clignotants
		Roues.galbe(m.lisse, CF(0, RADIUS, FRONT), s * 2.3, s * 3.92, { { -112, 1.92, 0.12 }, { -86, 1.86, 0.36 }, { -56, 1.84, 0.5 }, { -28, 1.84, 0.46 }, { 0, 1.84, 0.4 }, { 28, 1.84, 0.36 }, { 56, 1.88, 0.24 }, { 78, 2.06, 0.1 } }, PAINT)
		m.lisse:pave(V(0.16, 1.9, 2.4), CF(s * 2.34, 2.4, FRONT), sombre(DARK, 0.25), { uni = true })
		Roues.phare(m, CF(s * 2.72, 3.2, -4.4), 0.52, PAINT)
		m.lisse:tour({ { 0.56, -0.2 }, { 0.62, -0.2 }, { 0.62, 0.34 }, { 0.56, 0.34 } }, CF(s * 2.72, 3.2, -4.4) * Roues.DEVANT, CHROME, { de = 180, a = 360, pans = 6, boucle = true, uni = true })
		m.lumiere:pave(V(0.4, 0.24, 0.12), CF(s * 2.76, 2.36, -4.12), C.orange, { arete = 0.03, uni = true })
	end
	-- Pare-chocs crème à bandes rouges, crochets, plaque
	m.lisse:pave(V(5, 0.7, 0.36), CF(0, 1.46, -4.72), C.creme, { axe = 1, arete = 0.08, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(1.5, 0.7, 0.36), CF(s * 3.12, 1.46, -4.5) * tourne(0, s * -17, 0), C.creme, { axe = 1, arete = 0.08, uni = true })
		for i = 0, 1 do
			m.lisse:pave(V(0.34, 0.72, 0.38), CF(s * (2.94 + i * 0.58), 1.46, -4.56 + i * 0.18) * tourne(0, s * -17, 0), C.rouge, { arete = 0.08, uni = true })
		end
		m.metal:tube({ V(s * 1.2, 1.3, -4.86), V(s * 1.2, 1.3, -5.1), V(s * 1.2, 1.62, -5.1), V(s * 1.2, 1.62, -4.86) }, 0.12, DARK, { pans = 5, uni = true })
		m.metal:tube({ V(s * 1.3, 1.9, -3.8), V(s * 1.3, 1.5, -4.6) }, 0.26, DARK, { pans = 4, uni = true })
	end
	m.lisse:pave(V(1.3, 0.5, 0.06), CF(0, 1.46, -4.93), clair(C.creme, 0.5), { arete = 0.03, uni = true })
	Roues.epi(m.lisse, CF(0, 1.46, -4.98) * tourne(0, 0, -90), 0.6, C.sapin)
end

local function cabine(m: any)
	m.lisse:pave(V(5.6, 0.24, 4.9), CF(0, CABIN - 0.12, -1), DARK, { arete = 0.04, uni = true })
	for _, s in { -1, 1 } do
		-- Porte bombée, au-dessus de la roue puis jusqu'au marchepied
		local function flanc(z: number, w: number, low: number): { Vector3 }
			return { V(s * (w - 0.4), 5.02, z), V(s * (w - 0.14), 5.02, z), V(s * w, 4.2, z), V(s * (w - 0.02), 3.5, z), V(s * (w - 0.14), low, z), V(s * (w - 0.4), low, z) }
		end
		m.lisse:peau({ flanc(-3.1, 3.06, 3.36), flanc(-1.9, 3.12, 3.36), flanc(-0.5, 3.14, 3.3), flanc(-0.32, 3.14, 2.5), flanc(1.2, 3.12, 2.5), flanc(1.62, 3, 2.5) }, PAINT, { boucle = true, bouts = true, force = 0.7 })
		for _, z in { -2.62, 1.02 } do
			m.lisse:tube({ V(s * 2.99, 5.04, z), V(s * 3.14, 4.2, z), V(s * 3.12, 3.5, z), V(s * 3.02, if z < 0 then 3.38 else 2.52, z) }, 0.05, sombre(PAINT, 0.5), { pans = 4, uni = true })
		end
		m.lisse:pave(V(0.08, 0.3, 4.1), CF(s * 3.12, 4.42, -0.8), C.creme, { axe = 3, arete = 0.03, uni = true })
		m.metal:tube({ V(s * 3.08, 3.98, 0.84), V(s * 3.28, 3.98, 0.8), V(s * 3.28, 3.98, 0.3), V(s * 3.1, 3.98, 0.26) }, 0.1, CHROME, { pans = 5, uni = true })
		for _, y in { 3.7, 4.7 } do
			m.metal:cylindre(0.26, 0.13, CF(s * 3.1, y, -2.7), CHROME, 6, { uni = true })
		end
		-- L'épi peint sur la porte
		m.lisse:tour({ { 0.4, -0.03 }, { 0.4, 0.04 }, { 0, 0.05 } }, CF(s * 3.13, 3.72, -0.85) * tourne(0, 0, s * -90), C.creme, { pans = 12, uni = true })
		Roues.epi(m.lisse, CF(s * 3.2, 3.72, -0.85) * tourne(0, 90, 0), 0.56, C.rouge)

		-- Montants, joint de fenêtre, rampe pour monter
		m.lisse:peau({
			{ V(s * 2.56, 5, -3.52), V(s * 2.86, 5, -3.44), V(s * 2.94, 5, -3.08), V(s * 2.64, 5, -3.12) },
			{ V(s * 2.4, 7.7, -3.02), V(s * 2.7, 7.7, -2.94), V(s * 2.76, 7.7, -2.6), V(s * 2.46, 7.7, -2.64) },
		}, PAINT, { boucle = true, uni = true })
		m.lisse:peau({
			{ V(s * 2.72, 4.98, 0.9), V(s * 2.98, 4.98, 0.92), V(s * 2.88, 4.98, 1.62), V(s * 2.6, 4.98, 1.62) },
			{ V(s * 2.48, 7.7, 0.86), V(s * 2.76, 7.7, 0.88), V(s * 2.66, 7.7, 1.54), V(s * 2.4, 7.7, 1.54) },
		}, PAINT, { boucle = true, uni = true })
		m.metal:tube({ V(s * 2.94, 5.06, -3.04), V(s * 2.94, 5.06, 0.9) }, 0.1, CHROME, { pans = 4, uni = true })
		m.metal:tube({ V(s * 2.92, 5.08, -2.1), V(s * 2.78, 7.5, -1.9) }, 0.07, CHROME, { pans = 4, uni = true })
		m.metal:tube({ V(s * 2.94, 5, 1.24), V(s * 3.2, 5.2, 1.26), V(s * 3.06, 7, 1.24), V(s * 2.8, 7.2, 1.2) }, 0.11, CHROME, { pans = 5, uni = true })
		-- Grand rétroviseur sur ses deux bras
		m.metal:tube({ V(s * 2.88, 5.2, -3.2), V(s * 3.7, 5.6, -3.3), V(s * 3.7, 7.1, -3.24), V(s * 2.72, 7.3, -2.8) }, 0.1, CHROME, { pans = 4, uni = true })
		m.lisse:pave(V(0.62, 1.16, 0.2), CF(s * 3.72, 6.36, -3.24) * tourne(0, s * -8, 0), C.fer, { arete = 0.06, uni = true })
		m.lisse:pave(V(0.5, 1.02, 0.05), CF(s * 3.72, 6.36, -3.13) * tourne(0, s * -8, 0), C.vitre, { arete = 0.02, uni = true })
		-- Pare-brise et essuie-glace
		m.verre:pave(V(2.62, 2.7, 0.06), CF(s * 1.3, 6.34, -3.44) * tourne(-11, s * -3, 0), C.vitre, { uni = true })
		m.lisse:tube({ V(s * 0.4, 5.22, -3.9), V(s * 1.6, 6.1, -3.66) }, 0.07, C.encre, { pans = 4, uni = true })
	end
	m.metal:tube({ V(0, 5.16, -3.82), V(0, 7.66, -3.3) }, 0.13, CHROME, { pans = 4, uni = true })
	m.metal:tube({ V(-2.6, 5.14, -3.62), V(0, 5.18, -3.84), V(2.6, 5.14, -3.62) }, 0.13, CHROME, { pans = 4, uni = true })
	-- Mur arrière et sa lunette
	m.lisse:pave(V(5.7, 3.1, 0.22), CF(0, 4.1, 1.6), PAINT, { arete = 0.05 })
	m.lisse:pave(V(5, 0.6, 0.2), CF(0, 7.42, 1.5), PAINT, { uni = true })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(1.2, 2.3, 0.2), CF(s * 2.02, 6.4, 1.55), PAINT, { uni = true })
	end
	m.verre:pave(V(2.9, 1.6, 0.06), CF(0, 6.4, 1.55), C.vitre, { uni = true })
	m.metal:tube({ V(0, 5.68, 1.6), V(1.42, 5.68, 1.6), V(1.42, 7.1, 1.6), V(-1.42, 7.1, 1.6), V(-1.42, 5.68, 1.6), V(0, 5.68, 1.6) }, 0.12, CHROME, { pans = 4, uni = true })

	-- Toit crème, visière, feux de gabarit, trompes
	local function voute(z: number, w: number, top: number): { Vector3 }
		return section(z, { { w * 0.44, top }, { w * 0.84, top - 0.14 }, { w, 7.84 }, { w, 7.62 } })
	end
	m.lisse:peau({ voute(-3.4, 2.56, 7.96), voute(-2.8, 2.84, 8.26), voute(-0.9, 2.94, 8.38), voute(0.9, 2.84, 8.26), voute(1.7, 2.62, 7.96) }, C.creme, { boucle = true, bouts = true, force = 0.8 })
	m.lisse:peau({
		{ V(-2.7, 7.84, -3), V(-2.62, 7.54, -4), V(-2.62, 7.46, -4), V(-2.7, 7.74, -3) },
		{ V(0, 7.98, -3.2), V(0, 7.68, -4.3), V(0, 7.6, -4.3), V(0, 7.88, -3.2) },
		{ V(2.7, 7.84, -3), V(2.62, 7.54, -4), V(2.62, 7.46, -4), V(2.7, 7.74, -3) },
	}, PAINT, { boucle = true, bouts = true, uni = true })
	for _, s in { -1, 1 } do
		m.lumiere:tour({ { 0.15, 0 }, { 0.15, 0.1 }, { 0.06, 0.2 }, { 0, 0.2 } }, CF(s * 2.3, 8.06, -2.9) * tourne(-30, 0, 0), C.orange, { pans = 6, uni = true })
		m.metal:tour({ { 0.05, -0.5 }, { 0.07, 0.5 }, { 0.12, 0.7 }, { 0.26, 0.92 }, { 0.05, 0.8 } }, CF(s * 2.02, 8.5, -1.7) * Roues.DEVANT, CHROME, { pans = 8, uni = true })
		m.metal:tube({ V(s * 2.02, 8.2, -1.5), V(s * 2.02, 8.5, -1.5) }, 0.1, CHROME, { pans = 4, uni = true })
	end
	-- L'enseigne en relief : œuf, épi, pain, sous deux petites lampes
	local sign = CF(0, 8.86, -2.5)
	m.lisse:contour(profil(-1.9, -0.46, 1.9, -0.46, 1.9, 0.2, 1.3, 0.38, 0, 0.5, -1.3, 0.38, -1.9, 0.2), 0.22, sign, C.rouge, { arete = 0.05 })
	m.lisse:contour(profil(-1.74, -0.36, 1.74, -0.36, 1.74, 0.12, 1.24, 0.28, 0, 0.4, -1.24, 0.28, -1.74, 0.12), 0.28, sign, C.creme, { uni = true })
	Roues.epi(m.lisse, sign * CF(0, 0.02, -0.18), 0.74)
	m.lisse:boule(V(0.44, 0.58, 0.16), sign * CF(-1.08, -0.06, -0.15), C.orange, { pans = 8, uni = true })
	m.lisse:boule(V(0.8, 0.42, 0.2), sign * CF(1.08, -0.08, -0.14), C.bois, { pans = 8, uni = true })
	for i = -1, 1 do
		m.lisse:pave(V(0.07, 0.26, 0.05), sign * CF(1.08 + i * 0.2, -0.04, -0.25) * tourne(0, 0, -24), clair(C.boisClair, 0.5), { uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 1.3, 8.2, -2.4), V(s * 1.3, 8.5, -2.42) }, 0.12, DARK, { pans = 4, uni = true })
	end

	-- Dedans : planche de bord, cadrans, levier, pédales, banquette
	m.lisse:peau({
		section(-3.4, { { 2.4, 5.1 }, { 2.62, 4.9 }, { 2.62, 3.4 } }),
		section(-1.9, { { 2.3, 4.94 }, { 2.56, 4.7 }, { 2.56, 3.9 } }),
		section(-1.66, { { 2.24, 4.76 }, { 2.5, 4.6 }, { 2.5, 4.1 } }),
	}, C.creme, { boucle = true, bouts = true, uni = true })
	for i, x in { -0.5, 0, 0.5 } do
		m.metal:cylindre(0.05, 0.44, CF(x, 4.42, -1.66) * tourne(90, 0, 0), CHROME, 8, { uni = true })
		m.lisse:cylindre(0.05, 0.34, CF(x, 4.42, -1.64) * tourne(90, 0, 0), C.encre, 8, { uni = true })
		m.lisse:pave(V(0.03, 0.16, 0.02), CF(x, 4.45, -1.61) * tourne(0, 0, i * 40 - 90), C.orange, { uni = true })
	end
	m.lisse:pave(V(1.1, 0.34, 0.05), CF(1.6, 4.4, -1.66), PAINT, { arete = 0.02, uni = true })
	m.metal:tube({ V(1.2, CABIN, -0.9), V(1.04, 4.3, -0.76) }, 0.09, CHROME, { pans = 4, uni = true })
	m.lisse:losange(V(0.28, 0.3, 0.28), CF(1.03, 4.42, -0.75), C.encre, { uni = true })
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 0.66, CABIN, -1.36), V(s * 0.66, CABIN + 0.26, -1.12) }, 0.08, C.acier, { pans = 4, uni = true })
		m.lisse:pave(V(0.36, 0.06, 0.32), CF(s * 0.66, CABIN + 0.28, -1.08) * tourne(32, 0, 0), C.encre, { arete = 0.02, uni = true })
	end
	local seat = Config.Vehicles.truck.rider.seat
	m.lisse:pave(V(4.6, 0.7, 1.4), CF(0, CABIN + 0.32, 0.6), DARK, { uni = true })
	Roues.siege(m, CF(0, seat[1], seat[2]), 4.8, 2.2)
	m.lisse:pave(V(0.9, 0.32, 0.08), CF(0, 7.36, -3.1), C.encre, { arete = 0.03, uni = true })
end

local function plateau(m: any)
	local at = CF(0, FLOOR, BED)
	Roues.planches(m, at, 7.5, 8.6, 10, 0.16)
	-- Cadre d'acier et traverses
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.18, 0.36, 8.8), at * CF(s * 3.84, -0.16, 0), DARK, { axe = 3, arete = 0.04, uni = true })
		m.metal:pave(V(8, 0.36, 0.18), at * CF(0, -0.16, s * 4.38), DARK, { axe = 1, arete = 0.04, uni = true })
	end
	for i = 0, 4 do
		if i % 2 == 0 then
			m.metal:pave(V(7.4, 0.24, 0.24), at * CF(0, -0.28, -3.9 + i * 1.95), DARK, { axe = 1, uni = true })
		end
	end
	-- Ridelles : trois planches, lisse jaune, ranchers ferrés
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			m.bois:pave(V(0.15, 0.46, 8.5), at * CF(s * 3.82, 0.34 + i * 0.54, 0), if i % 2 == 0 then C.bois else C.boisClair, { axe = 3, arete = 0.035, uni = true })
		end
		m.lisse:pave(V(0.24, 0.24, 8.7), at * CF(s * 3.82, 1.8, 0), PAINT, { axe = 3, arete = 0.05 })
		for i = 0, 3 do
			local z = -4.14 + i * 2.76
			m.bois:pave(V(0.24, 2.1, 0.32), at * CF(s * 3.98, 0.86, z), C.boisSombre, { axe = 2, arete = 0.05, uni = true })
			for _, y in { 0.34, 1.42 } do
				m.metal:boule(V(0.12, 0.12, 0.12), at * CF(s * 4.12, y, z), CHROME, { pans = 6, uni = true })
			end
			m.metal:pave(V(0.3, 0.2, 0.42), at * CF(s * 3.98, -0.1, z), DARK, { arete = 0.03, uni = true })
		end
		-- Crochets de sangle et feux de côté
		for i = 0, 2 do
			m.lumiere:pave(V(0.08, 0.18, 0.36), at * CF(s * 3.94, -0.16, -2.76 + i * 2.76), C.orange, { arete = 0.02, uni = true })
		end
		Roues.feu(m, at * CF(s * 3.1, -0.56, 4.42), V(0.76, 0.34, 0.14))
		m.lumiere:pave(V(0.3, 0.34, 0.14), at * CF(s * 2.42, -0.56, 4.46), C.orange, { arete = 0.03, uni = true })
	end
	-- Fronton plein qui protège la cabine, et la bâche roulée dessus
	for i = 0, 4 do
		m.bois:pave(V(7.5, 0.5, 0.16), at * CF(0, 0.34 + i * 0.54, -4.28), if i % 2 == 0 then C.boisClair else C.bois, { axe = 1, arete = 0.035, uni = true })
	end
	for _, x in { -3.6, -1.3, 1.3, 3.6 } do
		m.metal:pave(V(0.2, 3, 0.14), at * CF(x, 1.36, -4.4), DARK, { axe = 2, arete = 0.03, uni = true })
	end
	m.lisse:tour({ { 0.12, -3.5 }, { 0.26, -3.4 }, { 0.26, 3.4 }, { 0.12, 3.5 } }, at * CF(0, 3.02, -4.28) * Roues.COUCHE, C.sapin, { pans = 8, uni = true })
	for _, x in { -2.4, 0, 2.4 } do
		m.lisse:tour({ { 0.26, -0.07 }, { 0.3, -0.07 }, { 0.3, 0.07 }, { 0.26, 0.07 } }, at * CF(x, 3.02, -4.28) * Roues.COUCHE, C.cuir, { pans = 8, boucle = true, uni = true })
	end
	-- Hayon : deux battants, ferrures, épi, œuf et pain
	for i = 0, 2 do
		m.bois:pave(V(7.5, 0.46, 0.15), at * CF(0, 0.34 + i * 0.54, 4.28), if i % 2 == 0 then C.bois else C.boisClair, { axe = 1, arete = 0.035, uni = true })
	end
	m.lisse:pave(V(7.7, 0.24, 0.24), at * CF(0, 1.8, 4.28), PAINT, { axe = 1, arete = 0.05 })
	for _, s in { -1, 1 } do
		for _, x in { 0.14, 3 } do
			m.metal:pave(V(0.18, 1.5, 0.1), at * CF(s * x, 0.88, 4.4), DARK, { axe = 2, arete = 0.02, uni = true })
		end
		m.metal:tube({ at * V(s * 3.8, 1.5, 3.7), at * V(s * 3.96, 1.1, 4.1), at * V(s * 3.6, 1.2, 4.42) }, 0.08, CHROME, { pans = 4, uni = true })
	end
	m.lisse:tour({ { 0.62, -0.04 }, { 0.62, 0.06 }, { 0.54, 0.1 }, { 0, 0.1 } }, at * CF(0, 0.9, 4.42) * tourne(90, 0, 0), C.creme, { pans = 12, uni = true })
	Roues.epi(m.lisse, at * CF(0, 0.9, 4.56), 0.9, C.sapin)
	-- Barre arrière rayée
	for i = 0, 6 do
		m.lisse:pave(V(0.94, 0.3, 0.2), CF((i - 3) * 0.94, 1.56, 11.3), if i % 2 == 0 then C.rouge else C.creme, { arete = 0.03, uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.2, 1, 0.2), CF(s * 1.3, 1.9, 11.14), DARK, { uni = true })
	end
end

function Camion.build(model: Model, base: CFrame)
	local rider = Config.Vehicles.truck.rider
	Roues.repere(model, base, CF(0, rider.seat[1], rider.seat[2]))
	Bloc.moule(model, "camion", base, function(m)
		nez(m)
		cabine(m)
	end, { fondre = { "metal" } })
	Bloc.moule(model, "camion:plateau", base, function(m)
		chassis(m)
		plateau(m)
	end, { fondre = { "metal" } })
	local wheel = V(0, rider.steer[1], rider.steer[2])
	Roues.guidon(model, base, "truck", function(m)
		local axis = CF(wheel) * tourne(rider.steer[3], 0, 0)
		Roues.volant(m, axis, 0.88, C.cuir)
		m.metal:tube({ axis * V(0, -0.1, 0), axis * V(0, -1.5, 0) }, 0.18, C.fer, { pans = 6, uni = true })
	end)
	for i, z in { FRONT, BACK[1], BACK[2] } do
		for _, s in { -1, 1 } do
			Roues.roue(model, "Roue", "roue:camion", base * CF(s * TRACK, RADIUS, z), RADIUS, function(m)
				Roues.pneu(m, RADIUS, 1.1, { crampons = { 10, 0.05, "pave" }, jante = C.creme, voile = C.rouge, trous = 5, boulons = 7, cale = 0.56, creux = 0.36 })
			end, if i == 1 then 1 else nil, s < 0)
		end
	end
end

return Camion
