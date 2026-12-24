-- Le pick-up des années 50 : capot rond, ailes bombées à phares, calandre à barres, toit crème, et une longue benne en bois
-- pour seize caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Pickup = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, profil, section = Roues.tourne, Roues.profil, Roues.section
local CHROME = Roues.CHROME

local RADIUS = 1.4
local FRONT, BACK = -3.9, 7
local TRACK = { 2.72, 2.96 } -- écart des roues avant et arrière au milieu
local FLOOR = 2.4 -- fond de la benne
local BED = 6.2 -- son milieu
local CABIN = 1.8 -- plancher de la cabine
local PAINT = C.bleu
local DARK = C.fer:Lerp(C.encre, 0.25)

function Pickup.racks(half: number): { CFrame }
	return Roues.grid(FLOOR, { -1.2, 1.2 }, { BED - 3, BED - 1, BED + 1, BED + 3 }, 2, half)
end

local function chassis(m: any)
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.3, 0.4, 16.4), CF(s * 1.2, 1.5, 2.4), DARK, { axe = 3, arete = 0.05, uni = true })
		-- Lames de ressort et amortisseurs
		for _, z in { FRONT, BACK } do
			for i = 0, 2 do
				m.metal:pave(V(0.26, 0.08, 2.6 - i * 0.7), CF(s * 1.62, 1.24 - i * 0.09, z), C.acier, { axe = 3, uni = true })
			end
			m.metal:tube({ V(s * 1.6, 1.2, z), V(s * 1.3, 2, z + 0.4) }, 0.16, C.jaune, { pans = 6, uni = true })
		end
	end
	for _, z in { -5.4, -1.4, 2.4, 5.4, 10.2 } do
		m.metal:pave(V(2.3, 0.3, 0.3), CF(0, 1.5, z), DARK, { axe = 1, uni = true })
	end
	-- Essieux, pont, arbre de transmission, pot d'échappement
	m.metal:cylindre(TRACK[1] * 2 - 0.9, 0.26, CF(0, RADIUS, FRONT) * Roues.COUCHE, DARK, 6, { uni = true })
	m.metal:cylindre(TRACK[2] * 2 - 0.9, 0.32, CF(0, RADIUS, BACK) * Roues.COUCHE, DARK, 6, { uni = true })
	m.metal:tour({ { 0.2, -0.5 }, { 0.52, -0.28 }, { 0.52, 0.28 }, { 0.2, 0.5 } }, CF(0, RADIUS, BACK) * Roues.DEVANT, C.fer, { pans = 8, uni = true })
	m.metal:tube({ V(0, 1.6, -2), V(0, 1.45, BACK - 0.4) }, 0.24, C.acier, { pans = 6, uni = true })
	m.metal:tube({ V(-0.7, 1.4, -2), V(-0.7, 1.1, -0.6), V(-0.7, 1.1, 4.4), V(-0.7, 1.5, 6.9), V(-1.7, 1.2, 9), V(-1.7, 1.1, 10.7) }, 0.2, C.acier, { pans = 6, rayon = 0.3, segments = 2, uni = true })
	m.metal:tour({ { 0.12, -1 }, { 0.32, -0.8 }, { 0.32, 0.8 }, { 0.12, 1 } }, CF(-0.7, 1.1, 2.4) * Roues.DEVANT, C.fer, { pans = 8, uni = true })
end

local function nez(m: any)
	-- Capot rond, qui avance en étrave
	m.lisse:peau({
		section(-6.02, { { 0.34, 3.34 }, { 0.72, 3.16 }, { 0.92, 2.86 }, { 0.96, 2.6 } }),
		section(-5.72, { { 0.5, 3.8 }, { 1.02, 3.56 }, { 1.26, 3.1 }, { 1.28, 2.4 } }),
		section(-4.9, { { 0.66, 4.1 }, { 1.3, 3.84 }, { 1.56, 3.3 }, { 1.56, 2.2 } }),
		section(-3.5, { { 0.8, 4.24 }, { 1.52, 3.98 }, { 1.78, 3.4 }, { 1.78, 2.2 } }),
		section(-2.2, { { 0.9, 4.32 }, { 1.68, 4.08 }, { 1.98, 3.5 }, { 1.98, 2 } }),
	}, PAINT, { boucle = true, bouts = true, force = 0.8 })
	-- Jonc chromé au milieu, et l'épi doré en figure de proue
	m.metal:tube({ V(0, 4.36, -2.3), V(0, 4.28, -3.5), V(0, 4.13, -4.9), V(0, 3.84, -5.7) }, 0.1, CHROME, { pans = 4, uni = true })
	m.metal:tour({ { 0.16, 0 }, { 0.2, 0.05 }, { 0.12, 0.16 }, { 0, 0.16 } }, CF(0, 3.98, -5.24) * tourne(-14, 0, 0), CHROME, { pans = 8, uni = true })
	Roues.epi(m.lisse, CF(0, 4.34, -5.16) * tourne(28, 0, 0), 0.62)
	for _, s in { -1, 1 } do
		-- Ouïes chromées
		for i = 0, 2 do
			m.metal:pave(V(0.06, 0.09, 1.1 - i * 0.2), CF(s * (1.8 - i * 0.01), 3.24 - i * 0.2, -2.98 + i * 0.1) * tourne(0, s * -5, 0), CHROME, { arete = 0.02, uni = true })
		end
	end
	-- Calandre : barres crème couchées, dans un creux sombre
	m.lisse:contour(profil(-1.66, 1.82, 1.66, 1.82, 1.5, 2.72, 0.98, 2.98, -0.98, 2.98, -1.5, 2.72), 0.2, CF(0, 0, -5.8), sombre(DARK, 0.2), { uni = true })
	for i = 0, 3 do
		local y = 2 + i * 0.24
		local w = 3.5 - i * 0.24
		m.lisse:pave(V(w, 0.13, 0.22), CF(0, y, -5.98), C.creme, { axe = 1, arete = 0.04, uni = true })
	end
	for _, s in { -1, 1 } do
		m.lisse:pave(V(0.13, 0.9, 0.2), CF(s * 0.62, 2.36, -5.96), C.creme, { arete = 0.03, uni = true })
	end
	m.lisse:pave(V(2.3, 0.18, 0.3), CF(0, 2.98, -5.94), CHROME, { axe = 1, arete = 0.05, uni = true })

	-- Ailes avant bombées, phares et feux de position
	for _, s in { -1, 1 } do
		local at = CF(0, RADIUS, FRONT)
		Roues.galbe(m.lisse, at, s * 1.4, s * 3.42, { { -112, 1.72, 0.1 }, { -84, 1.68, 0.5 }, { -56, 1.64, 0.66 }, { -28, 1.62, 0.56 }, { 0, 1.62, 0.46 }, { 28, 1.62, 0.38 }, { 54, 1.66, 0.26 }, { 76, 1.86, 0.12 } }, PAINT)
		Roues.phare(m, CF(s * 2.5, 2.98, -5.92), 0.44, PAINT)
		m.lumiere:tour({ { 0.13, 0 }, { 0.13, 0.1 }, { 0.06, 0.18 }, { 0, 0.18 } }, CF(s * 2.56, 2.3, -6.06) * Roues.DEVANT, C.orange, { pans = 8, uni = true })
		m.lisse:pave(V(0.16, 1.5, 1.7), CF(s * 1.72, 2.1, FRONT), sombre(DARK, 0.25), { uni = true })
	end

	-- Pare-chocs chromé : lame cintrée, butoirs, plaque
	m.metal:pave(V(3.7, 0.42, 0.2), CF(0, 1.5, -6.74), CHROME, { axe = 1, arete = 0.07, uni = true })
	for _, s in { -1, 1 } do
		m.metal:pave(V(1.3, 0.42, 0.2), CF(s * 2.42, 1.5, -6.52) * tourne(0, s * -20, 0), CHROME, { axe = 1, arete = 0.07, uni = true })
		m.metal:pave(V(0.3, 0.72, 0.3), CF(s * 1.1, 1.58, -6.84), CHROME, { arete = 0.1, haut = { 0.7, 0.7 }, uni = true })
		m.metal:tube({ V(s * 1.2, 1.5, -5.7), V(s * 1.2, 1.5, -6.7) }, 0.2, DARK, { pans = 4, uni = true })
	end
	m.lisse:pave(V(1.1, 0.48, 0.07), CF(0, 1.54, -6.88), C.creme, { arete = 0.03, uni = true })
	Roues.epi(m.lisse, CF(0, 1.54, -6.94) * tourne(0, 0, -90), 0.5, C.sapin)
end

local function cabine(m: any)
	-- Plancher et tablier
	m.lisse:pave(V(4, 0.24, 4), CF(0, CABIN - 0.12, -0.3), DARK, { arete = 0.04, uni = true })
	m.lisse:peau({
		section(-2.24, { { 0.9, 4.33 }, { 1.68, 4.1 }, { 2.02, 3.5 }, { 2.02, 1.72 } }),
		section(-1.94, { { 1, 4.3 }, { 1.82, 4.12 }, { 2.14, 3.5 }, { 2.12, 1.72 } }),
	}, PAINT, { boucle = true, bouts = true })
	-- Flancs bombés : porte et bas de caisse
	for _, s in { -1, 1 } do
		local function flanc(z: number, w: number): { Vector3 }
			return { V(s * (w - 0.36), 4, z), V(s * (w - 0.14), 4, z), V(s * w, 3.4, z), V(s * (w - 0.06), 2.3, z), V(s * (w - 0.26), 1.62, z), V(s * (w - 0.44), 1.62, z) }
		end
		m.lisse:peau({ flanc(-1.98, 2.2), flanc(-1.2, 2.28), flanc(1, 2.28), flanc(1.7, 2.14) }, PAINT, { boucle = true, bouts = true, force = 0.7 })
		-- Joints de la porte, baguette, poignée, charnières
		for _, z in { -1.72, 1.06 } do
			m.lisse:tube({ V(s * 2.13, 4.01, z), V(s * 2.28, 3.4, z), V(s * 2.22, 2.3, z), V(s * 2.04, 1.66, z) }, 0.05, sombre(PAINT, 0.5), { pans = 4, uni = true })
		end
		m.metal:pave(V(0.07, 0.11, 3.5), CF(s * 2.27, 3.5, -0.2), CHROME, { axe = 3, arete = 0.02, uni = true })
		m.metal:tube({ V(s * 2.24, 3.06, 0.86), V(s * 2.42, 3.06, 0.82), V(s * 2.42, 3.06, 0.4), V(s * 2.26, 3.06, 0.36) }, 0.09, CHROME, { pans = 5, uni = true })
		for _, y in { 2.2, 3 } do
			m.metal:cylindre(0.24, 0.12, CF(s * 2.27, y, -1.78), CHROME, 6, { uni = true })
		end
		-- Montants : pare-brise incliné, custode arrière
		m.lisse:peau({
			{ V(s * 1.78, 4.08, -2.1), V(s * 2.04, 4.08, -2.06), V(s * 2.08, 4.08, -1.8), V(s * 1.82, 4.08, -1.84) },
			{ V(s * 1.62, 6.72, -1.46), V(s * 1.86, 6.72, -1.42), V(s * 1.9, 6.72, -1.16), V(s * 1.66, 6.72, -1.2) },
		}, PAINT, { boucle = true, uni = true })
		m.lisse:peau({
			{ V(s * 1.86, 3.96, 0.98), V(s * 2.08, 3.96, 1), V(s * 2, 3.96, 1.72), V(s * 1.78, 3.96, 1.72) },
			{ V(s * 1.8, 5.2, 1.16), V(s * 2.02, 5.2, 1.18), V(s * 1.94, 5.2, 1.7), V(s * 1.72, 5.2, 1.7) },
			{ V(s * 1.66, 6.72, 0.96), V(s * 1.88, 6.72, 0.98), V(s * 1.8, 6.72, 1.6), V(s * 1.58, 6.72, 1.6) },
		}, PAINT, { boucle = true, uni = true })
		-- Joint de fenêtre et déflecteur
		m.metal:tube({ V(s * 2.02, 4.04, -1.74), V(s * 2.04, 4.04, 0.98) }, 0.09, CHROME, { pans = 4, uni = true })
		m.metal:tube({ V(s * 1.98, 4.06, -1.12), V(s * 1.9, 6.1, -1.06) }, 0.06, CHROME, { pans = 4, uni = true })
		Roues.retro(m, CF(s * 2.04, 4.36, -1.66), s, Vector2.new(0.52, 0.52))
	end
	-- Mur arrière et sa lunette
	m.lisse:pave(V(3.9, 2.4, 0.2), CF(0, 2.82, 1.68), PAINT, { arete = 0.05 })
	m.lisse:pave(V(3.5, 0.5, 0.18), CF(0, 6.5, 1.56), PAINT, { uni = true })
	m.metal:tube({ V(0, 4.12, 1.7), V(1.5, 4.12, 1.7), V(1.42, 6.2, 1.62), V(-1.42, 6.2, 1.62), V(-1.5, 4.12, 1.7), V(0, 4.12, 1.7) }, 0.12, CHROME, { pans = 4, uni = true })
	-- Pare-brise en deux morceaux, essuie-glaces, pare-soleil
	for _, s in { -1, 1 } do
		m.verre:pave(V(1.76, 2.62, 0.05), CF(s * 0.88, 5.42, -1.74) * tourne(-13.5, 0, 0), C.vitre, { uni = true })
		m.lisse:tube({ V(s * 0.3, 4.2, -2.16), V(s * 1.2, 5, -1.96) }, 0.06, C.encre, { pans = 4, uni = true })
	end
	m.verre:pave(V(3.3, 2.3, 0.05), CF(0, 5.15, 1.64) * tourne(-2, 0, 0), C.vitre, { uni = true })
	m.metal:tube({ V(0, 4.24, -2.12), V(0, 6.72, -1.5) }, 0.1, CHROME, { pans = 4, uni = true })
	m.metal:tube({ V(-1.8, 4.2, -2.08), V(1.8, 4.2, -2.08) }, 0.1, CHROME, { pans = 4, uni = true })
	m.lisse:peau({
		{ V(-1.98, 6.84, -1.5), V(-1.9, 6.62, -2.24), V(-1.9, 6.56, -2.24), V(-1.98, 6.76, -1.5) },
		{ V(0, 7.02, -1.6), V(0, 6.78, -2.5), V(0, 6.72, -2.5), V(0, 6.94, -1.6) },
		{ V(1.98, 6.84, -1.5), V(1.9, 6.62, -2.24), V(1.9, 6.56, -2.24), V(1.98, 6.76, -1.5) },
	}, PAINT, { boucle = true, bouts = true, uni = true })

	-- Toit bombé, crème
	local function voute(z: number, w: number, top: number): { Vector3 }
		return section(z, { { w * 0.42, top }, { w * 0.82, top - 0.16 }, { w, 6.86 }, { w, 6.68 } })
	end
	m.lisse:peau({ voute(-1.72, 1.86, 7), voute(-1.2, 1.98, 7.34), voute(0.1, 2.04, 7.5), voute(1.2, 1.98, 7.34), voute(1.74, 1.82, 7) }, C.creme, { boucle = true, bouts = true, force = 0.8 })
	for i = -1, 1 do
		m.lumiere:tour({ { 0.12, 0 }, { 0.12, 0.08 }, { 0.05, 0.16 }, { 0, 0.16 } }, CF(i * 0.7, 7.3 - math.abs(i) * 0.05, -1.32) * tourne(-28, 0, 0), C.orange, { pans = 6, uni = true })
	end

	-- Dedans : tableau de bord et ses cadrans, colonne, levier, pédales, banquette, œuf porte-bonheur
	m.lisse:peau({
		section(-1.94, { { 1.7, 4.1 }, { 1.86, 3.9 }, { 1.86, 3.1 } }),
		section(-1.56, { { 1.66, 4.06 }, { 1.84, 3.86 }, { 1.84, 3.26 } }),
		section(-1.42, { { 1.62, 3.9 }, { 1.8, 3.8 }, { 1.8, 3.4 } }),
	}, C.creme, { boucle = true, bouts = true, uni = true })
	for i, x in { -0.42, 0, 0.42 } do
		m.metal:cylindre(0.05, 0.36, CF(x, 3.66, -1.42) * tourne(90, 0, 0), CHROME, 8, { uni = true })
		m.lisse:cylindre(0.05, 0.28, CF(x, 3.66, -1.4) * tourne(90, 0, 0), C.encre, 8, { uni = true })
		m.lisse:pave(V(0.03, 0.13, 0.02), CF(x, 3.68, -1.37) * tourne(0, 0, i * 40 - 90), C.orange, { uni = true })
	end
	m.lisse:pave(V(0.9, 0.26, 0.05), CF(1.22, 3.64, -1.42), PAINT, { arete = 0.02, uni = true })
	m.metal:tube({ V(-0.62, CABIN, -1.1), V(-0.5, 3, -0.94) }, 0.07, CHROME, { pans = 4, uni = true })
	m.lisse:losange(V(0.24, 0.26, 0.24), CF(-0.49, 3.1, -0.93), C.encre, { uni = true })
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 0.6, CABIN, -1.4), V(s * 0.6, CABIN + 0.26, -1.16) }, 0.07, C.acier, { pans = 4, uni = true })
		m.lisse:pave(V(0.32, 0.06, 0.3), CF(s * 0.6, CABIN + 0.28, -1.12) * tourne(34, 0, 0), C.encre, { arete = 0.02, uni = true })
	end
	local seat = Config.Vehicles.pickup.rider.seat
	m.lisse:pave(V(3.2, 0.6, 1.4), CF(0, CABIN + 0.28, 0.6), DARK, { uni = true })
	Roues.siege(m, CF(0, seat[1], seat[2]), 3.4, 2)
	m.lisse:pave(V(0.7, 0.26, 0.07), CF(0, 6.42, -1.36), C.encre, { arete = 0.03, uni = true })
	m.lisse:tube({ V(0.2, 6.32, -1.36), V(0.2, 5.98, -1.36) }, 0.03, C.creme, { pans = 4, uni = true })
	m.lisse:boule(V(0.24, 0.32, 0.24), CF(0.2, 5.84, -1.36), C.jaune, { pans = 6, uni = true })
end

local function benne(m: any)
	local at = CF(0, FLOOR, BED)
	Roues.planches(m, at, 4.7, 8.4, 7, 0.16)
	for i = 0, 3 do
		m.metal:pave(V(4.5, 0.22, 0.3), at * CF(0, -0.27, -3.4 + i * 2.27), DARK, { axe = 1, uni = true })
	end
	for i = -2, 2 do -- lames d'acier entre les planches
		m.metal:pave(V(0.08, 0.03, 8.3), at * CF(i * 0.67 - 0.335, 0.005, 0), C.acier, { uni = true })
	end
	for _, s in { -1, 1 } do
		-- Flanc de tôle nervurée, bord roulé, ranchers et lisse en bois
		m.lisse:pave(V(0.14, 1.06, 8.5), at * CF(s * 2.42, 0.38, 0), PAINT, { arete = 0.03 })
		m.lisse:pave(V(0.2, 0.44, 8.1), at * CF(s * 2.44, 0.4, 0), sombre(PAINT, 0.12), { arete = 0.06, uni = true })
		m.lisse:tube({ at * V(s * 2.46, 0.94, -4.28), at * V(s * 2.46, 0.94, 4.28) }, 0.26, PAINT, { pans = 6, uni = true })
		for _, z in { -4, -1.35, 1.35, 4 } do
			m.lisse:pave(V(0.3, 1.1, 0.3), at * CF(s * 2.5, 0.38, z), PAINT, { arete = 0.05, uni = true })
			m.bois:pave(V(0.2, 1.3, 0.22), at * CF(s * 2.46, 1.44, z), C.boisSombre, { axe = 2, arete = 0.04, uni = true })
			m.metal:boule(V(0.1, 0.1, 0.1), at * CF(s * 2.6, 1.72, z), CHROME, { pans = 6, uni = true })
		end
		m.bois:pave(V(0.13, 0.36, 8.5), at * CF(s * 2.34, 1.34, 0), C.bois, { axe = 3, arete = 0.035, uni = true })
		m.bois:pave(V(0.13, 0.36, 8.5), at * CF(s * 2.34, 1.82, 0), C.boisClair, { axe = 3, arete = 0.035, uni = true })

		-- Aile arrière en goutte d'eau, feu sur sa patte
		Roues.galbe(m.lisse, CF(0, RADIUS, BACK), s * 2.4, s * 3.62, { { -84, 1.7, 0.12 }, { -60, 1.62, 0.34 }, { -30, 1.62, 0.5 }, { 0, 1.62, 0.56 }, { 30, 1.62, 0.5 }, { 60, 1.64, 0.36 }, { 92, 1.76, 0.14 } }, PAINT)
		m.metal:tube({ at * V(s * 2.5, 0.2, 4.1), at * V(s * 2.78, 0.16, 4.34) }, 0.12, DARK, { pans = 4, uni = true })
		m.metal:tour({ { 0.1, -0.3 }, { 0.3, -0.16 }, { 0.32, 0.04 } }, at * CF(s * 2.8, 0.16, 4.44) * tourne(90, 0, 0), CHROME, { pans = 10, uni = true })
		m.lumiere:tour({ { 0.27, 0 }, { 0.2, 0.1 }, { 0, 0.14 } }, at * CF(s * 2.8, 0.16, 4.46) * tourne(90, 0, 0), C.rouge, { pans = 10, ouvert = true, uni = true })
		-- Marchepied à nervures
		m.lisse:pave(V(1.06, 0.14, 7.6), CF(s * 2.66, 1.52, 1.56), PAINT, { arete = 0.05, uni = true })
		for i = 0, 3 do
			m.lisse:pave(V(0.1, 0.05, 7), CF(s * (2.34 + i * 0.2), 1.6, 1.5), C.encre, { uni = true })
		end
		-- Chaînes du hayon
		m.metal:tube({ at * V(s * 2.44, 0.92, 3.9), at * V(s * 2.36, 0.56, 4.2), at * V(s * 2.2, 0.62, 4.36) }, 0.07, CHROME, { pans = 4, uni = true })
	end
	-- Avant de la benne et hayon à l'épi
	m.lisse:pave(V(4.9, 1.06, 0.14), at * CF(0, 0.38, -4.22), PAINT, { arete = 0.03, uni = true })
	for i, y in { 1.34, 1.82 } do
		m.bois:pave(V(4.8, 0.36, 0.13), at * CF(0, y, -4.2), if i == 1 then C.bois else C.boisClair, { axe = 1, arete = 0.035, uni = true })
	end
	m.lisse:pave(V(4.7, 1.06, 0.16), at * CF(0, 0.38, 4.28), PAINT, { arete = 0.04 })
	m.lisse:pave(V(3.6, 0.7, 0.06), at * CF(0, 0.38, 4.37), C.creme, { arete = 0.03, uni = true })
	Roues.epi(m.lisse, at * CF(0, 0.38, 4.42) * tourne(0, 0, 90), 0.96, C.sapin)
	for _, s in { -1, 1 } do
		m.lisse:boule(V(0.36, 0.44, 0.12), at * CF(s * 1.1, 0.38, 4.42), C.jaune, { pans = 8, uni = true })
	end
	-- Pare-chocs arrière, plaque et son feu
	m.metal:pave(V(4.6, 0.4, 0.22), CF(0, 1.44, 10.98), CHROME, { axe = 1, arete = 0.07, uni = true })
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 1.2, 1.5, 10.4), V(s * 1.2, 1.46, 10.94) }, 0.2, DARK, { pans = 4, uni = true })
		m.metal:pave(V(0.28, 0.64, 0.26), CF(s * 1.3, 1.5, 11.08), CHROME, { arete = 0.08, haut = { 0.7, 0.7 }, uni = true })
	end
	m.lisse:pave(V(1.1, 0.46, 0.06), CF(0, 1.48, 11.12), C.creme, { arete = 0.03, uni = true })
	Roues.epi(m.lisse, CF(0, 1.48, 11.16) * tourne(0, 0, 90), 0.5, C.sapin)

	-- Roue de secours debout sur le marchepied gauche ; à droite, caisse à outils et bidon de lait
	local spare = CF(-2.78, 2.74, 3.5)
	m.lisse:tour({ { 0.62, -0.26 }, { 0.8, -0.34 }, { 1.06, -0.32 }, { 1.16, -0.2 }, { 1.16, 0.2 }, { 1.06, 0.32 }, { 0.8, 0.34 }, { 0.62, 0.26 } }, spare * Roues.COUCHE, Roues.GOMME, { pans = 12, boucle = true, uni = true })
	m.lisse:tour({ { 0.64, 0.24 }, { 0.5, 0.16 }, { 0.3, 0.3 }, { 0, 0.34 } }, spare * Roues.COUCHE, C.creme, { pans = 12, ouvert = true, uni = true })
	m.metal:tour({ { 0.22, 0.28 }, { 0.18, 0.4 }, { 0, 0.42 } }, spare * Roues.COUCHE, CHROME, { pans = 8, ouvert = true, uni = true })
	m.lisse:pave(V(0.16, 1.5, 0.3), spare * CF(0.28, 0, 0), DARK, { uni = true })
	m.bois:pave(V(0.72, 0.62, 1.5), CF(2.72, 1.92, 3.9), C.bois, { axe = 3, arete = 0.05, uni = true })
	m.bois:pave(V(0.8, 0.12, 1.58), CF(2.72, 2.28, 3.9), C.boisSombre, { axe = 3, arete = 0.03, uni = true })
	m.metal:tube({ V(2.72, 2.32, 3.56), V(2.72, 2.52, 3.62), V(2.72, 2.52, 4.18), V(2.72, 2.32, 4.24) }, 0.08, CHROME, { pans = 4, uni = true })
	m.metal:tour({ { 0.34, 0 }, { 0.36, 0.1 }, { 0.36, 0.72 }, { 0.2, 0.96 }, { 0.2, 1.06 }, { 0.26, 1.1 }, { 0.26, 1.2 }, { 0, 1.26 } }, CF(2.72, 1.6, 2.44), C.acier, { pans = 10, uni = true })
end

function Pickup.build(model: Model, base: CFrame)
	local rider = Config.Vehicles.pickup.rider
	Roues.repere(model, base, CF(0, rider.seat[1], rider.seat[2]))
	Bloc.moule(model, "pickup", base, function(m)
		nez(m)
		cabine(m)
	end, { fondre = { "metal" } })
	Bloc.moule(model, "pickup:benne", base, function(m)
		chassis(m)
		benne(m)
	end, { fondre = { "metal" } })
	local wheel = V(0, rider.steer[1], rider.steer[2])
	Roues.guidon(model, base, "pickup", function(m)
		local axis = CF(wheel) * tourne(rider.steer[3], 0, 0)
		Roues.volant(m, axis, 0.74, C.creme)
		m.metal:tube({ axis * V(0, -0.1, 0), axis * V(0, -1, 0) }, 0.16, C.fer, { pans = 6, uni = true })
	end)
	for i, z in { FRONT, BACK } do
		for _, s in { -1, 1 } do
			Roues.roue(model, "Roue", "roue:pickup", base * CF(s * TRACK[i], RADIUS, z), RADIUS, function(m)
				Roues.pneu(m, RADIUS, 0.95, { crampons = { 10, 0.05, "pave" }, jante = C.creme, voile = clair(PAINT, 0.1), flanc = C.creme, trous = 6, boulons = 5, cale = 0.54, creux = 0.42 })
			end, if i == 1 then 1 else nil, s < 0)
		end
	end
end

return Pickup
