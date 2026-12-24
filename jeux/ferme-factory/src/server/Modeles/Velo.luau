-- Le vélo de livraison : cadre rouge à raccords dorés, porte-caisses fixé au cadre devant et un autre derrière, selle à
-- ressorts, carter de chaîne et panneau à l'épi. La fourche, la roue avant et le guidon tournent ensemble.
-- base : au sol, sous le conducteur, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Velo = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne

local RADIUS = 1.15 -- rayon des roues
local FRONT, BACK = -2.3, 2.2 -- place des moyeux
local RACK = 2.6 -- hauteur des porte-caisses
local LOADS = { -2.55, 2.2 } -- milieu de chaque caisse
local OR = C.jaune:Lerp(C.orange, 0.3)

-- Centre de chaque caisse posée sur le vélo, depuis le sol : devant d'abord. half : demi-hauteur
function Velo.racks(half: number): { CFrame }
	return { CF(0, RACK + 0.16 + half, LOADS[1]), CF(0, RACK + 0.16 + half, LOADS[2]) }
end

-- Point de l'axe de direction à la hauteur y
local function axis(y: number): Vector3
	local steer = Config.Vehicles.bike.rider.steer
	return V(0, y, steer[2] + (y - steer[1]) * math.tan(math.rad(steer[3])))
end

-- Porte-caisses en lattes dans son cadre d'acier. z : son milieu ; hoop : le côté où un arceau retient la caisse
function Velo.porteCaisses(m: any, z: number, hoop: number)
	for i = -1.5, 1.5 do
		m.bois:pave(V(0.42, 0.13, 1.9), CF(i * 0.5, RACK + 0.095, z), if i % 1 == 0.5 and i > 0 then C.boisClair else clair(C.bois, 0.15), { axe = 3, arete = 0.035, uni = true })
	end
	for _, dz in { -0.78, 0.78 } do
		m.metal:pave(V(2.1, 0.09, 0.2), CF(0, RACK - 0.01, z + dz), C.fer, { arete = 0.03, uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 1.05, RACK + 0.06, z - 0.95), V(s * 1.05, RACK + 0.06, z + 0.95) }, 0.13, C.fer, { pans = 5, uni = true })
		for _, dz in { -0.6, 0, 0.6 } do
			m.lisse:losange(V(0.12, 0.07, 0.12), CF(s * 0.75, RACK + 0.17, z + dz), OR, { uni = true })
		end
	end
	local edge = z + hoop * 0.98
	m.metal:tube({ V(-1.05, RACK + 0.02, edge), V(-1.05, RACK + 0.62, edge + hoop * 0.05), V(1.05, RACK + 0.62, edge + hoop * 0.05), V(1.05, RACK + 0.02, edge) }, 0.12, C.fer, { pans = 5, rayon = 0.2, segments = 3, uni = true })
end

-- Guidon cintré vers le conducteur : potence, poignées de cuir, leviers de frein et sonnette. Celui du triporteur aussi.
function Velo.cintre(m: any, grip: { number }, top: Vector3)
	m.metal:tube({ top - V(0, 0.16, -0.03), top + V(0, 0.08, 0) }, 0.34, C.acier, { pans = 8, uni = true })
	for _, s in { -1, 1 } do
		local x, y, z = grip[1], grip[2], grip[3]
		m.metal:tube({ top, V(s * 0.42, top.Y + 0.06, top.Z - 0.1), V(s * 0.84, y + 0.02, top.Z + 0.04), V(s * x, y, z - 0.24), V(s * (x + 0.01), y - 0.02, z + 0.26) }, 0.15, Roues.CHROME, { pans = 6, rayon = 0.2, segments = 3, uni = true })
		m.lisse:tube({ V(s * x, y, z - 0.22), V(s * (x + 0.01), y - 0.02, z + 0.3) }, 0.25, C.cuir, { pans = 8, uni = true })
		m.lisse:tube({ V(s * (x + 0.01), y - 0.02, z + 0.28), V(s * (x + 0.01), y - 0.02, z + 0.35) }, 0.29, OR, { pans = 8, uni = true })
		-- Levier de frein
		m.metal:tube({ V(s * (x - 0.06), y - 0.04, z - 0.36), V(s * (x - 0.2), y - 0.2, z - 0.2), V(s * (x - 0.16), y - 0.24, z + 0.14) }, 0.07, C.acier, { pans = 4, uni = true })
	end
	-- Sonnette
	local bell = CF(-0.52, top.Y + 0.2, top.Z - 0.06)
	m.lisse:tour({ { 0.19, -0.05 }, { 0.17, 0.06 }, { 0.08, 0.13 }, { 0, 0.14 } }, bell, OR, { pans = 10, uni = true })
end

-- Cadre d'un vélo, du pédalier au moyeu arrière : tubes, haubans, chaîne sous son carter, garde-boue, béquille et selle.
-- head : le haut du tube oblique, contre la direction
function Velo.cadre(m: any, kind: string, paint: Color3, head: Vector3, low: Vector3)
	local rider = Config.Vehicles[kind].rider
	local crank = V(0, rider.pedals[1], rider.pedals[2])
	local seat = V(0, rider.seat[1], rider.seat[2])
	local post = V(0, 1.72, seat.Z - 0.14)
	local hub = V(0, RADIUS, BACK)
	m.lisse:tube({ crank, post }, 0.27, paint, { pans = 8 })
	m.lisse:tube({ crank, low }, 0.29, paint, { pans = 8 })
	m.lisse:tube({ post - V(0, 0.12, 0), head }, 0.25, paint, { pans = 8 })
	m.lisse:cylindre(0.56, 0.42, CF(crank) * Roues.COUCHE, paint, 8, { uni = true })
	m.metal:cylindre(0.62, 0.28, CF(crank) * Roues.COUCHE, OR, 8, { uni = true })
	m.metal:tube({ post - V(0, 0.04, 0.01), post + V(0, 0.09, 0.03) }, 0.35, OR, { pans = 8, uni = true })
	m.metal:tube({ post, seat - V(0, 0.36, 0.02) }, 0.16, Roues.CHROME, { pans = 6, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:tube({ crank + V(s * 0.14, 0, 0.1), hub + V(s * 0.29, 0, -0.5), hub + V(s * 0.29, 0, 0) }, 0.17, paint, { pans = 6, uni = true })
		m.lisse:tube({ post + V(s * 0.12, -0.06, 0.06), hub + V(s * 0.29, 0.75, -0.46), hub + V(s * 0.29, 0, 0) }, 0.15, paint, { pans = 6, uni = true })
		m.metal:cylindre(0.1, 0.26, CF(hub + V(s * 0.36, 0, 0)) * Roues.COUCHE, OR, 6, { uni = true })
	end
	-- Chaîne et carter, à droite
	local x = 0.44
	m.lisse:contour({ Vector2.new(0.86, 1.08), Vector2.new(0.78, 1.46), Vector2.new(0.5, 1.72), Vector2.new(0.1, 1.72), Vector2.new(-2.24, 1.5), Vector2.new(-2.44, 1.34), Vector2.new(-2.4, 1.26), Vector2.new(-0.1, 1.44), Vector2.new(0.3, 1.5), Vector2.new(0.6, 1.36), Vector2.new(0.7, 1.08) }, 0.1, CF(x, 0, 0) * Roues.PROFIL, C.creme, { arete = 0.03, uni = true })
	m.metal:tube({ V(x - 0.18, crank.Y + 0.44, crank.Z), V(x - 0.1, hub.Y + 0.2, hub.Z) }, 0.07, C.fer, { pans = 4, uni = true })
	m.metal:tube({ V(x - 0.18, crank.Y - 0.44, crank.Z), V(x - 0.1, hub.Y - 0.2, hub.Z) }, 0.07, C.fer, { pans = 4, uni = true })
	m.metal:tour({ { 0.2, -0.04 }, { 0.24, 0 }, { 0.2, 0.04 } }, CF(x - 0.1, hub.Y, hub.Z) * Roues.COUCHE, C.fer, { pans = 8, uni = true })
	-- Garde-boue, bavette et réflecteur
	Roues.aile(m.lisse, CF(0, RADIUS, BACK), RADIUS + 0.1, 0.44, -112, 52, paint, { pans = 8, epais = 0.05 })
	m.lisse:pave(V(0.42, 0.34, 0.06), CF(0, RADIUS - 0.56, BACK + 1.17) * tourne(12, 0, 0), sombre(C.cuir, 0.2), { arete = 0.02, uni = true })
	m.lumiere:pave(V(0.24, 0.2, 0.08), CF(0, RADIUS + 0.1, BACK + 1.4) * tourne(-8, 0, 0), C.rouge, { arete = 0.02, uni = true })
	-- Béquille repliée
	m.metal:tube({ V(-0.24, 0.95, 0.06), V(-0.36, 0.62, 0.42), V(-0.42, 0.52, 1.1) }, 0.11, C.acier, { pans = 5, uni = true })
	m.lisse:pave(V(0.2, 0.08, 0.26), CF(-0.42, 0.5, 1.16), C.encre, { arete = 0.02, uni = true })
	Roues.selle(m, CF(seat))
end

local function corps(m: any)
	local red = C.rouge
	local head, low = axis(2.42), axis(2.04)
	Velo.cadre(m, "bike", red, head + V(0, 0, 0.06), low + V(0, 0, 0.06))
	-- Tube de direction, cerclé d'or
	m.lisse:tube({ axis(1.92), axis(2.54) }, 0.36, red, { pans = 8, uni = true })
	for _, y in { 1.95, 2.5 } do
		m.metal:tube({ axis(y - 0.05), axis(y + 0.05) }, 0.42, OR, { pans = 8, uni = true })
	end
	-- Panneau à l'épi, dans le triangle du cadre
	m.bois:contour({ Vector2.new(-0.24, 1.75), Vector2.new(1.3, 2.17), Vector2.new(0.52, 1.44), Vector2.new(-0.02, 1.36) }, 0.12, Roues.PROFIL, C.creme, { arete = 0.03, uni = true })
	for _, s in { -1, 1 } do
		Roues.epi(m.lisse, CF(s * 0.08, 1.77, -0.36) * CFrame.Angles(0, math.rad(s * -90), 0), 0.5, C.orange)
	end

	-- Porte-caisses avant : il tient au cadre, le guidon tourne derrière lui
	Velo.porteCaisses(m, LOADS[1], -1)
	Velo.porteCaisses(m, LOADS[2], 1)
	for _, s in { -1, 1 } do
		m.metal:tube({ axis(2.44) + V(s * 0.12, 0, 0), V(s * 0.6, RACK - 0.06, -1.9), V(s * 0.6, RACK - 0.06, -3.4) }, 0.11, C.fer, { pans = 5, uni = true })
		m.metal:tube({ axis(1.98) + V(s * 0.12, 0, 0), V(s * 0.72, 2.12, -2.1), V(s * 0.8, RACK - 0.06, -3.3) }, 0.11, C.fer, { pans = 5, uni = true })
		-- Montants du porte-caisses arrière
		for _, z in { LOADS[2] - 0.7, LOADS[2] + 0.7 } do
			m.metal:tube({ V(s * 0.42, RADIUS, BACK), V(s * 0.62, RACK - 0.05, z) }, 0.1, C.fer, { pans = 5, uni = true })
		end
		m.metal:tube({ V(s * 0.2, 1.92, 0.62), V(s * 0.5, RACK - 0.04, LOADS[2] - 0.8) }, 0.1, C.fer, { pans = 5, uni = true })
	end
	Roues.phare(m, CF(0, RACK - 0.28, -3.62), 0.27, red)
	m.metal:tube({ V(0, RACK - 0.04, -3.36), V(0, RACK - 0.24, -3.42) }, 0.14, C.fer, { pans = 5, uni = true })
	Roues.feu(m, CF(0, RACK - 0.24, 3.16), V(0.5, 0.22, 0.14))
end

-- Fourche, garde-boue avant et guidon
local function fourche(m: any)
	local grip = Config.Vehicles.bike.rider.grip
	local crown = axis(1.84)
	m.lisse:tube({ crown - V(0.34, 0, 0), crown + V(0.34, 0, 0) }, 0.26, C.rouge, { pans = 6, uni = true })
	for _, s in { -1, 1 } do
		m.lisse:tube({ crown + V(s * 0.29, 0, 0), axis(1.5) + V(s * 0.29, 0, -0.02), V(s * 0.27, RADIUS, FRONT) }, 0.17, C.rouge, { pans = 6, rayon = 0.2, segments = 3, uni = true })
		m.metal:cylindre(0.1, 0.24, CF(s * 0.34, RADIUS, FRONT) * Roues.COUCHE, OR, 6, { uni = true })
		m.metal:tube({ V(s * 0.27, RADIUS, FRONT), V(s * 0.22, RADIUS + 0.62, FRONT - 1.06) }, 0.05, C.acier, { pans = 3, uni = true })
	end
	Roues.aile(m.lisse, CF(0, RADIUS, FRONT), RADIUS + 0.1, 0.44, -92, 62, C.rouge, { pans = 8, epais = 0.05 })
	m.metal:tube({ axis(2.5), axis(3.18) }, 0.2, Roues.CHROME, { pans = 6, uni = true })
	Velo.cintre(m, grip, axis(3.16))
end

function Velo.build(model: Model, base: CFrame)
	local seat = Config.Vehicles.bike.rider.seat
	Roues.repere(model, base, CF(0, seat[1], seat[2]))
	Bloc.moule(model, "velo", base, corps, { fondre = { "metal" } })
	local guidon = Roues.guidon(model, base, "bike", fourche)
	Roues.roue(guidon, "RoueAvant", "roue:velo", base * CF(0, RADIUS, FRONT), RADIUS, Velo.roue)
	Roues.roue(model, "RoueArriere", "roue:velo", base * CF(0, RADIUS, BACK), RADIUS, Velo.roue)
	Roues.pedalier(model, base, "bike")
end

-- La roue du vélo, celle du triporteur aussi
function Velo.roue(m: any)
	Roues.velo(m, RADIUS, 0.3)
end

return Velo
