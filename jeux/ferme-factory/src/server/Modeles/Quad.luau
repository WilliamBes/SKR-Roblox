-- Le quad : quatre gros pneus à crampons sur leurs triangles de suspension, moteur et pot apparents, ailes orange, selle
-- longue, treuil et pare-buffle, un porte-caisses devant et un grand derrière, pour six caisses.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Quad = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, profil, section = Roues.tourne, Roues.profil, Roues.section

local RADIUS, WIDTH = 1.3, 1.05
local TRACK = 1.95
local FRONT, BACK = -2.7, 2.6
local RACK = 3.05 -- hauteur des porte-caisses
local PAINT = C.orange
local DARK = C.fer:Lerp(C.encre, 0.25)
local OR = C.jaune

function Quad.racks(half: number): { CFrame }
	local places = Roues.grid(RACK, { -1.2, 1.2 }, { -3.3 }, 1, half)
	return table.move(Roues.grid(RACK, { -1.2, 1.2 }, { 2.85 }, 2, half), 1, 4, 3, places)
end

-- Porte-caisses : cadre d'acier, lattes et montants. z : son milieu
local function porte(m: any, z: number, long: number)
	local half = long / 2
	m.metal:tube({ V(-2.42, RACK + 0.02, z - half), V(2.42, RACK + 0.02, z - half), V(2.42, RACK + 0.02, z + half), V(-2.42, RACK + 0.02, z + half), V(-2.42, RACK + 0.02, z - half + 0.01) }, 0.17, C.fer, { pans = 6, rayon = 0.24, segments = 3, uni = true })
	for i = 0, 4 do
		m.bois:pave(V(4.7, 0.12, long / 5 - 0.07), CF(0, RACK - 0.06, z + (i - 2) * (long / 5 - 0.01)), if i % 2 == 0 then C.boisClair else C.bois, { axe = 1, arete = 0.035, uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.16, 0.1, long), CF(s * 1.3, RACK - 0.16, z), C.fer, { axe = 3, arete = 0.03, uni = true })
		for _, dz in { -0.6, 0.6 } do
			m.metal:tube({ V(s * 1.3, RACK - 0.16, z + dz * long / 2), V(s * 0.72, 1.7, z * 0.86 + dz * 0.6) }, 0.14, C.fer, { pans = 5, uni = true })
		end
	end
end

local function corps(m: any)
	-- Châssis tubulaire, et triangles de suspension avec leur amortisseur
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 0.5, 1.5, -3.7), V(s * 0.5, 0.86, -3), V(s * 0.5, 0.8, 2.6), V(s * 0.5, 1.6, 3.2) }, 0.22, DARK, { pans = 6, rayon = 0.4, segments = 3, uni = true })
		for _, z in { FRONT, BACK } do
			for _, dz in { -0.42, 0.42 } do
				m.metal:tube({ V(s * 0.5, 0.9, z + dz), V(s * (TRACK - 0.42), RADIUS - 0.18, z) }, 0.15, C.acier, { pans = 5, uni = true })
				m.metal:tube({ V(s * 0.5, 1.5, z + dz * 0.8), V(s * (TRACK - 0.42), RADIUS + 0.2, z) }, 0.13, C.acier, { pans = 5, uni = true })
			end
			m.metal:tube({ V(s * 0.4, RADIUS, z), V(s * (TRACK - 0.3), RADIUS, z) }, 0.2, C.fer, { pans = 6, uni = true })
			-- Ressort jaune autour de sa tige
			local low, high = V(s * 1.2, 1.22, z), V(s * 0.74, 2.36, z + 0.1)
			m.metal:tube({ low, high }, 0.12, Roues.CHROME, { pans = 5, uni = true })
			local up = CFrame.lookAt(low, high) * tourne(-90, 0, 0)
			local spring = {}
			for i = 0, 5 do
				table.insert(spring, { 0.13, 0.3 + i * 0.13 })
				table.insert(spring, { 0.2, 0.365 + i * 0.13 })
			end
			m.lisse:tour(spring, up, OR, { pans = 7, uni = true })
		end
	end

	-- Moteur : carter, cylindre à ailettes, couvercles ronds, et le pot jusqu'à l'arrière
	m.metal:pave(V(1.1, 0.8, 1.5), CF(0, 1.16, 0.1), C.acier, { arete = 0.1 })
	for i = 0, 4 do
		m.metal:pave(V(1.02 - i * 0.05, 0.08, 1.05), CF(0, 1.62 + i * 0.13, -0.42), if i % 2 == 0 then C.fer else C.acier, { arete = 0.02, uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:tour({ { 0.44, 0 }, { 0.44, 0.1 }, { 0.32, 0.18 }, { 0, 0.18 } }, CF(s * 0.54, 1.14, 0.26) * CFrame.Angles(0, 0, math.rad(-90 * s)), Roues.CHROME, { pans = 10, uni = true })
		Roues.boulons(m.metal, CF(s * 0.68, 1.14, 0.26) * CFrame.Angles(0, math.rad(-90 * s), 0), 0.34, 5, 0.1, C.fer)
	end
	m.metal:tube({ V(0.3, 1.7, -0.9), V(0.72, 1.5, -1), V(0.86, 1.3, -0.3), V(0.86, 1.42, 1.1), V(0.92, 1.86, 1.9) }, 0.2, Roues.CHROME, { pans = 6, rayon = 0.25, segments = 3, uni = true })
	m.metal:tour({ { 0.14, 0 }, { 0.28, 0.14 }, { 0.28, 1.2 }, { 0.18, 1.34 }, { 0.1, 1.34 }, { 0.1, 1.2 } }, CFrame.lookAt(V(0.94, 1.9, 1.86), V(0.96, 2.24, 3.4)) * Roues.DEVANT, C.acier, { pans = 8, uni = true })

	-- Marchepieds striés
	for _, s in { -1, 1 } do
		m.metal:pave(V(0.82, 0.12, 1.9), CF(s * 1.12, 1.14, -0.32), DARK, { arete = 0.04, uni = true })
		for i = -3, 3 do
			m.metal:pave(V(0.7, 0.05, 0.08), CF(s * 1.12, 1.215, -0.32 + i * 0.25), C.acier, { uni = true })
		end
		m.metal:tube({ V(s * 0.5, 0.88, -1.4), V(s * 1.56, 1.08, -1.4), V(s * 1.6, 1.08, 0.84), V(s * 0.5, 0.88, 0.84) }, 0.15, C.fer, { pans = 5, rayon = 0.2, segments = 2, uni = true })
	end

	-- Carrosserie : masque avant, réservoir pincé entre les genoux, coque arrière
	m.lisse:peau({
		section(-3.95, { { 0.62, 2.62 }, { 0.8, 2.3 }, { 0.66, 1.7 } }),
		section(-3.4, { { 0.76, 2.86 }, { 1.04, 2.5 }, { 0.8, 1.6 } }),
		section(-2.2, { { 0.68, 2.92 }, { 0.98, 2.56 }, { 0.72, 1.9 } }),
		section(-1.5, { { 0.4, 2.8 }, { 0.66, 2.46 }, { 0.56, 1.9 } }),
	}, PAINT, { bouts = true, boucle = true })
	m.lisse:peau({
		section(-1.62, { { 0.24, 2.6 }, { 0.42, 2.36 }, { 0.4, 1.86 } }),
		section(-1.16, { { 0.36, 2.76 }, { 0.6, 2.46 }, { 0.5, 1.86 } }),
		section(-0.62, { { 0.32, 2.68 }, { 0.54, 2.4 }, { 0.46, 1.84 } }),
		section(-0.2, { { 0.26, 2.44 }, { 0.4, 2.24 }, { 0.38, 1.8 } }),
	}, C.creme, { bouts = true, boucle = true })
	m.metal:tour({ { 0.18, 0 }, { 0.18, 0.08 }, { 0.12, 0.13 }, { 0, 0.13 } }, CF(0, 2.72, -1.1) * tourne(4, 0, 0), C.fer, { pans = 8, uni = true })
	m.lisse:peau({
		section(-0.3, { { 0.38, 2.14 }, { 0.44, 1.8 } }),
		section(1, { { 0.62, 2.24 }, { 0.68, 1.76 } }),
		section(3.3, { { 0.72, 2.6 }, { 0.8, 2.1 } }),
	}, PAINT, { bouts = true, boucle = true })
	-- Selle longue, relevée derrière
	m.lisse:peau({
		section(-0.62, { { 0.16, 2.6 }, { 0.28, 2.5 }, { 0.3, 2.3 } }),
		section(-0.1, { { 0.26, 2.52 }, { 0.44, 2.42 }, { 0.46, 2.16 } }),
		section(0.7, { { 0.34, 2.52 }, { 0.56, 2.42 }, { 0.6, 2.16 } }),
		section(1.3, { { 0.36, 2.62 }, { 0.58, 2.52 }, { 0.62, 2.22 } }),
		section(1.66, { { 0.34, 2.72 }, { 0.5, 2.6 }, { 0.54, 2.3 } }),
	}, C.cuir, { bouts = true, boucle = true, force = 0.6 })
	for _, z in { 0.06, 0.48, 0.9 } do
		m.lisse:pave(V(0.72, 0.03, 0.05), CF(0, 2.53, z), sombre(C.cuir, 0.35), { uni = true })
	end

	-- Ailes à bord crème, bavettes, et calandre entre deux phares
	for _, s in { -1, 1 } do
		for _, z in { FRONT, BACK } do
			local at = CF(s * (TRACK - 0.12), RADIUS, z)
			local from, to = (if z < 0 then -64 else -72), (if z < 0 then 70 else 58)
			Roues.aile(m.lisse, at, RADIUS + 0.2, 1.24, from, to, PAINT, { pans = 6, epais = 0.08 })
			m.lisse:tour({ { RADIUS + 0.17, -0.05 }, { RADIUS + 0.42, -0.05 }, { RADIUS + 0.42, 0.07 }, { RADIUS + 0.17, 0.07 } }, at * CF(s * 0.66, 0, 0) * Roues.COUCHE, C.creme, { de = from, a = to, pans = 6, boucle = true, uni = true })
			-- Voile entre l'aile et la coque
			m.lisse:pave(V(0.9, 0.12, 1.5), CF(s * 0.98, RADIUS + 1.38, z + (if z < 0 then 0 else 0.05)) * tourne(0, 0, s * -9), PAINT, { arete = 0.04, uni = true })
		end
		m.lisse:pave(V(0.9, 0.7, 0.07), CF(s * TRACK, 1.42, BACK + 1.62) * tourne(-10, 0, 0), C.encre, { arete = 0.03, uni = true })
		Roues.phare(m, CF(s * 0.6, 2.24, -3.96) * tourne(0, s * -6, 0), 0.28, DARK)
		Roues.feu(m, CF(s * 0.46, 2.38, 3.34), V(0.4, 0.2, 0.1))
		m.lumiere:pave(V(0.06, 0.16, 0.3), CF(s * (TRACK + 0.6), 2.56, FRONT - 0.5) * tourne(-28, 0, 0), C.orange, { arete = 0.02, uni = true })
	end
	m.lisse:pave(V(0.62, 0.5, 0.1), CF(0, 2.02, -3.96), DARK, { arete = 0.03, uni = true })
	for i = -1, 1 do
		m.metal:pave(V(0.56, 0.06, 0.08), CF(0, 2.02 + i * 0.15, -4.02), C.acier, { uni = true })
	end
	Roues.epi(m.lisse, CF(0, 2.77, -3.67) * tourne(66, 0, 0), 0.42, C.creme)

	-- Pare-buffle, treuil et son crochet
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 0.52, 1.3, -3.6), V(s * 0.62, 1.1, -4.3), V(s * 0.62, 2, -4.46), V(s * 0.46, 2.5, -4.3) }, 0.17, C.fer, { pans = 6, rayon = 0.2, segments = 2, uni = true })
	end
	for _, y in { 1.2, 1.78 } do
		m.metal:tube({ V(-1.3, y, -4.16), V(-0.8, y, -4.44), V(0.8, y, -4.44), V(1.3, y, -4.16) }, 0.17, C.fer, { pans = 6, uni = true })
	end
	m.metal:tour({ { 0.26, -0.42 }, { 0.26, -0.34 }, { 0.17, -0.3 }, { 0.17, 0.3 }, { 0.26, 0.34 }, { 0.26, 0.42 } }, CF(0, 1.46, -4.2) * Roues.COUCHE, C.acier, { pans = 8, uni = true })
	m.metal:tube({ V(0, 1.4, -4.36), V(0, 1.28, -4.62), V(0.1, 1.1, -4.6), V(0, 1.02, -4.5) }, 0.09, C.rouge, { pans = 5, uni = true })

	-- Attelage et fanion au bout de sa tige
	m.metal:pave(V(0.3, 0.16, 0.7), CF(0, 1.22, 3.5), C.fer, { arete = 0.03, uni = true })
	m.metal:tour({ { 0.09, 0 }, { 0.09, 0.14 }, { 0.15, 0.2 }, { 0.15, 0.28 }, { 0, 0.36 } }, CF(0, 1.28, 3.74), Roues.CHROME, { pans = 8, uni = true })
	m.lisse:tube({ V(-2.42, RACK, 3.78), V(-2.45, 5.2, 3.84), V(-2.52, 7.1, 4.06) }, 0.08, C.creme, { pans = 4, uni = true })
	m.lisse:contour({ Vector2.new(0, 0), Vector2.new(-1.05, 0.34), Vector2.new(0, 0.72) }, 0.05, CF(-2.5, 6.34, 4) * CFrame.Angles(0, math.rad(90), 0), PAINT, { uni = true })
	porte(m, -3.3, 1.96)
	porte(m, 2.85, 1.96)
end

local function guidon(m: any)
	local steer, grip = Config.Vehicles.quad.rider.steer, Config.Vehicles.quad.rider.grip
	local slope = math.tan(math.rad(steer[3]))
	local top = V(0, grip[2] - 0.06, steer[2] + (grip[2] - 0.06 - steer[1]) * slope)
	m.metal:tube({ V(0, 2.3, steer[2] + (2.3 - steer[1]) * slope), top }, 0.2, C.fer, { pans = 6, uni = true })
	-- Barre large, renfort, poignées, leviers et protège-mains
	m.metal:tube({ V(-0.3, top.Y, top.Z), V(0.3, top.Y, top.Z) }, 0.3, C.acier, { pans = 8, uni = true })
	m.metal:tube({ V(-0.6, top.Y + 0.24, top.Z + 0.04), V(0.6, top.Y + 0.24, top.Z + 0.04) }, 0.12, C.fer, { pans = 5, uni = true })
	m.lisse:pave(V(0.7, 0.3, 0.34), CF(0, top.Y + 0.22, top.Z + 0.02) * tourne(20, 0, 0), PAINT, { arete = 0.07, uni = true })
	m.lisse:cylindre(0.05, 0.26, CF(0, top.Y + 0.36, top.Z + 0.1) * tourne(28, 0, 0), C.creme, 8, { uni = true })
	for _, s in { -1, 1 } do
		local hand = V(s * grip[1], grip[2], grip[3])
		m.metal:tube({ V(s * 0.28, top.Y, top.Z), V(s * 0.6, top.Y + 0.24, top.Z + 0.04), hand - V(s * 0.24, 0, 0.09), hand + V(s * 0.26, 0, 0.09) }, 0.15, Roues.CHROME, { pans = 6, uni = true })
		m.lisse:tube({ hand - V(s * 0.24, 0, 0.09), hand + V(s * 0.26, 0, 0.09) }, 0.26, C.encre, { pans = 8, uni = true })
		m.metal:tube({ hand + V(s * -0.28, -0.02, -0.18), hand + V(s * 0.24, -0.06, -0.12) }, 0.07, C.acier, { pans = 4, uni = true })
		m.lisse:contour(profil(-0.42, 0.24, 0.34, 0.2, 0.42, -0.02, 0.28, -0.26, -0.4, -0.2), 0.08, CF(hand + V(s * 0.02, 0, -0.34)) * tourne(-14, s * -12, 0), clair(PAINT, 0.1), { arete = 0.03, uni = true })
	end
end

function Quad.build(model: Model, base: CFrame)
	local seat = Config.Vehicles.quad.rider.seat
	Roues.repere(model, base, CF(0, seat[1], seat[2]))
	Bloc.moule(model, "quad", base, corps, { fondre = { "metal" } })
	Roues.guidon(model, base, "quad", guidon)
	for _, s in { -1, 1 } do
		for _, z in { FRONT, BACK } do
			Roues.roue(model, "Roue", "roue:quad", base * CF(s * TRACK, RADIUS, z), RADIUS, function(m)
				Roues.pneu(m, RADIUS, WIDTH, { crampons = { 8, 0.1, "pave" }, jante = OR, voile = clair(C.acier, 0.15), trous = 4, boulons = 4, cale = 0.52, creux = 0.5 })
			end, if z < 0 then 1 else nil, s < 0)
		end
	end
end

return Quad
