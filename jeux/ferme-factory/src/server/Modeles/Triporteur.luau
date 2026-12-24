-- Le triporteur : un vélo qui pousse un grand bac de bois ferré, entre deux roues avant qui braquent, pour quatre caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)
local Velo = require(script.Parent.Velo)

local Triporteur = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new

local RADIUS = 1.15
local AXLE = -3.95 -- les deux roues avant, sous le milieu du bac
local TRACK = 3.12
local BACK = 2.2
local FLOOR = 1.5 -- fond du bac
local HALF, LONG = 2.52, 2.16 -- demi-largeur et demi-longueur du bac
local GREEN = C.sapin
local OR = C.jaune:Lerp(C.orange, 0.3)

function Triporteur.racks(half: number): { CFrame }
	return Roues.grid(FLOOR, { -1.2, 1.2 }, { AXLE - 1, AXLE + 1 }, 1, half)
end

local function axis(y: number): Vector3
	local steer = Config.Vehicles.trike.rider.steer
	return V(0, y, steer[2] + (y - steer[1]) * math.tan(math.rad(steer[3])))
end

-- Un côté du bac : deux planches, un bandeau peint, sa lisse et ses clous. cf : au milieu du côté, au fond ; vers -Z dehors
local function paroi(m: any, cf: CFrame, long: number)
	for i = 0, 1 do
		m.bois:pave(V(long, 0.36, 0.14), cf * CF(0, 0.16 + i * 0.38, (i % 2) * 0.02), if i == 0 then C.bois else C.boisClair, { axe = 1, arete = 0.035, uni = true })
	end
	m.lisse:pave(V(long + 0.04, 0.36, 0.18), cf * CF(0, 0.92, 0), GREEN, { axe = 1, arete = 0.05 })
	m.lisse:pave(V(long + 0.06, 0.07, 0.2), cf * CF(0, 0.76, 0), C.creme, { uni = true })
	m.bois:pave(V(long + 0.1, 0.12, 0.3), cf * CF(0, 1.14, 0), C.boisSombre, { axe = 1, arete = 0.04, uni = true })
end

local function corps(m: any)
	-- Le vélo : son cadre s'arrête à la direction
	Velo.cadre(m, "trike", GREEN, axis(2.3) + V(0, 0, 0.06), axis(1.72) + V(0, 0, 0.06))
	m.lisse:tube({ axis(1.4), axis(2.5) }, 0.36, GREEN, { pans = 8, uni = true })
	for _, y in { 1.5, 2.44 } do
		m.metal:tube({ axis(y - 0.05), axis(y + 0.05) }, 0.42, OR, { pans = 8, uni = true })
	end
	m.lisse:tube({ V(0, 1.05, -0.45), V(0, 1.02, -1.3), V(0, 1.12, AXLE + 0.2) }, 0.3, GREEN, { pans = 8, uni = true })
	-- Coffre à outils derrière la selle
	m.bois:pave(V(1.2, 0.5, 0.72), CF(0, 2.92, 1.98), C.bois, { arete = 0.05 })
	m.bois:pave(V(1.28, 0.12, 0.8), CF(0, 3.2, 1.98), C.boisSombre, { arete = 0.04, uni = true })
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.1, 0.56, 0.78), CF(s * 0.38, 2.93, 1.98), C.fer, { arete = 0.02, uni = true })
		m.metal:tube({ V(s * 0.42, RADIUS, BACK), V(s * 0.46, 2.66, 2.24) }, 0.1, C.fer, { pans = 5, uni = true })
		m.metal:tube({ V(s * 0.2, 1.96, 0.62), V(s * 0.46, 2.66, 1.7) }, 0.1, C.fer, { pans = 5, uni = true })
	end
	m.metal:pave(V(1.1, 0.08, 0.7), CF(0, 2.64, 1.98), C.fer, { arete = 0.02, uni = true })
	m.metal:pave(V(0.2, 0.22, 0.08), CF(0, 3.06, 1.59), OR, { arete = 0.03, uni = true })
	Roues.feu(m, CF(0, 2.86, 2.38), V(0.5, 0.2, 0.1))

	-- Bac : châssis, plancher, quatre côtés, cornières d'acier
	local at = CF(0, FLOOR, AXLE)
	Roues.planches(m, at * CF(0, 0.01, 0), HALF * 2, LONG * 2, 7, 0.16)
	for _, x in { -1.5, 0, 1.5 } do
		m.metal:pave(V(0.2, 0.2, LONG * 2 + 0.1), at * CF(x, -0.26, 0), C.fer, { axe = 3, arete = 0.04, uni = true })
	end
	for _, z in { -1.3, 1.3 } do
		m.metal:pave(V(HALF * 2, 0.16, 0.24), at * CF(0, -0.4, z), C.fer, { axe = 1, arete = 0.04, uni = true })
	end
	paroi(m, at * CF(0, 0, -LONG), HALF * 2)
	paroi(m, at * CF(0, 0, LONG) * CFrame.Angles(0, math.pi, 0), HALF * 2)
	for _, s in { -1, 1 } do
		paroi(m, at * CF(s * HALF, 0, 0) * CFrame.Angles(0, math.rad(-90 * s), 0), LONG * 2)
		for _, t in { -1, 1 } do
			-- Cornière d'angle et ses rivets
			local corner = at * CF(s * HALF, 0.52, t * LONG)
			m.metal:pave(V(0.3, 1.24, 0.3), corner, C.fer, { axe = 2, arete = 0.05, uni = true })
			m.lisse:losange(V(0.34, 0.24, 0.34), corner * CF(0, 0.7, 0), OR, { uni = true })
			for k = -1, 1 do
				m.lisse:losange(V(0.1, 0.1, 0.1), corner * CF(0, k * 0.36, t * 0.16), OR, { uni = true })
				m.lisse:losange(V(0.1, 0.1, 0.1), corner * CF(s * 0.16, k * 0.36, 0), OR, { uni = true })
			end
		end
	end
	-- Enseigne ovale à l'épi, entre deux phares
	local sign = at * CF(0, 0.5, -LONG - 0.12)
	local ovale, bord = {}, {}
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		table.insert(bord, Vector2.new(math.cos(a) * 0.98, math.sin(a) * 0.62))
		table.insert(ovale, Vector2.new(math.cos(a) * 0.86, math.sin(a) * 0.51))
	end
	m.lisse:contour(bord, 0.14, sign, C.boisSombre, { arete = 0.04, uni = true })
	m.lisse:contour(ovale, 0.18, sign, C.creme, { arete = 0.02, uni = true })
	Roues.epi(m.lisse, sign * CF(0, -0.02, -0.12), 0.84, C.orange)
	for _, s in { -1, 1 } do
		Roues.phare(m, at * CF(s * 1.72, 0.46, -LONG - 0.34), 0.29, GREEN)
		-- Garde-boue plat des roues avant, sur ses deux pattes
		Roues.aile(m.lisse, CF(s * (TRACK + 0.02), RADIUS, AXLE), RADIUS + 0.1, 0.86, -74, 74, GREEN, { pans = 7, epais = 0.05 })
		for _, z in { -0.7, 0.7 } do
			m.metal:tube({ V(s * (HALF + 0.06), FLOOR + 0.62, AXLE + z), V(s * (TRACK - 0.26), FLOOR + 0.66, AXLE + z) }, 0.12, C.fer, { pans = 5, uni = true })
		end
		-- Essieu et fusée
		m.metal:tube({ V(s * 1.5, RADIUS - 0.06, AXLE), V(s * (TRACK - 0.18), RADIUS, AXLE) }, 0.22, C.fer, { pans = 6, uni = true })
		m.metal:tube({ V(s * (TRACK - 0.36), RADIUS - 0.24, AXLE), V(s * (TRACK - 0.36), RADIUS + 0.24, AXLE) }, 0.24, C.acier, { pans = 6, uni = true })
		m.lisse:pave(V(0.06, 0.2, 0.34), at * CF(s * (HALF + 0.12), 0.92, -1.2), C.orange, { arete = 0.02, uni = true })
	end
end

local function guidon(m: any)
	m.metal:tube({ axis(1.44), axis(3.18) }, 0.2, Roues.CHROME, { pans = 6, uni = true })
	-- Biellette qui commande les roues, au pied de la colonne
	m.metal:pave(V(0.9, 0.12, 0.22), CF(axis(1.36)), C.acier, { arete = 0.03, uni = true })
	Velo.cintre(m, Config.Vehicles.trike.rider.grip, axis(3.16))
end

function Triporteur.build(model: Model, base: CFrame)
	local seat = Config.Vehicles.trike.rider.seat
	Roues.repere(model, base, CF(0, seat[1], seat[2]))
	Bloc.moule(model, "triporteur", base, corps, { fondre = { "metal" } })
	Roues.guidon(model, base, "trike", guidon)
	for _, s in { -1, 1 } do
		Roues.roue(model, if s < 0 then "RoueGauche" else "RoueDroite", "roue:velo", base * CF(s * TRACK, RADIUS, AXLE), RADIUS, Velo.roue, 1)
	end
	Roues.roue(model, "RoueArriere", "roue:velo", base * CF(0, RADIUS, BACK), RADIUS, Velo.roue)
	Roues.pedalier(model, base, "trike")
end

return Triporteur
