-- Le dirigeable : un grand ballon à fuseaux rouges et crème qui porte une coque de bateau, pour quarante caisses. Il flotte à
-- la hauteur Config.Vehicles.airship.lift et passe au-dessus des clôtures ; on y monte par l'échelle de corde.
-- base : au sol, sous le pilote, avant vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Roues = require(script.Parent.Roues)

local Dirigeable = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne, profil = Roues.tourne, Roues.profil
local rad, cos, sin = math.rad, math.cos, math.sin
local OR = C.jaune

local BALLOON = V(0, 12.8, 4.6) -- milieu du ballon, au-dessus du pont
-- Profil du ballon, du nez à la queue : { place le long du ballon, rayon }
local PROFILE = { { -13.8, 0.4 }, { -13, 1.7 }, { -11.2, 3.2 }, { -8.4, 4.6 }, { -4.6, 5.5 }, { 0, 5.8 }, { 4.6, 5.4 }, { 8.6, 4.3 }, { 11.8, 2.8 }, { 13.8, 1.2 } }
local GORES = 12 -- fuseaux du ballon
-- Coque, de la proue à la poupe : { place, demi-largeur au pont, creux }
local HULL = { { -6.8, 0.12, 0.7 }, { -5.8, 1.7, 1.4 }, { -4.2, 3.4, 2 }, { -1.8, 4.75, 2.35 }, { 2.4, 5.25, 2.5 }, { 7.4, 5.25, 2.4 }, { 10.6, 5, 2 }, { 12.6, 4.6, 1.5 } }

-- Valeur au point x d'une ligne brisée { place, v1, v2 }
local function along(points: { { number } }, x: number, rank: number): number
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		if x <= b[1] then
			return a[rank] + (b[rank] - a[rank]) * math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	return points[#points][rank]
end

-- Point de la peau du ballon : z depuis son milieu, angle depuis le bas, dehors : à cette distance de la toile
local function toile(z: number, angle: number, out: number?): Vector3
	local r = along(PROFILE, z, 2) + (out or 0)
	return BALLOON + V(sin(rad(angle)) * r, -cos(rad(angle)) * r, z)
end

function Dirigeable.racks(half: number): { CFrame }
	return Roues.grid(Config.Vehicles.airship.lift, { -3.6, -1.2, 1.2, 3.6 }, { 3, 5, 7, 9, 11 }, 2, half)
end

local function ballon(m: any)
	-- Fuseaux gonflés entre leurs coutures
	local function cercle(z: number, out: number): { Vector3 }
		local ring, radius = {}, along(PROFILE, z, 2)
		for i = 0, GORES * 2 - 1 do
			local a, r = i / GORES * math.pi, radius * (if i % 2 == 1 then 1.03 else 1) + out
			table.insert(ring, BALLOON + V(sin(a) * r, -cos(a) * r, z))
		end
		return ring
	end
	local rings, tints = {}, {}
	for i, p in PROFILE do
		rings[i] = cercle(p[1], 0)
	end
	for i = 0, GORES * 2 - 1 do
		tints[i + 1] = if i // 2 % 2 == 0 then C.rouge else C.creme
	end
	m.lisse:peau(rings, C.rouge, { boucle = true, teintes = tints, force = 0.55 })
	-- Nez doré et sa pointe, bout de queue
	local tail = CF(BALLOON) * Roues.DEVANT
	m.metal:tour({ { 1.76, 12.95 }, { 1.84, 13.1 }, { 1.2, 13.7 }, { 0.5, 14.1 }, { 0.22, 14.3 }, { 0.12, 15.1 }, { 0, 15.4 } }, tail, OR, { pans = 12, uni = true })
	m.metal:tour({ { 0, -14.6 }, { 0.5, -14.4 }, { 1.24, -13.9 }, { 1.4, -13.6 }, { 1.2, -13.5 } }, tail, OR, { pans = 12, uni = true })
	-- Ceintures cousues
	for _, z in { -8.4, -4.6, 4.6, 8.6 } do
		m.lisse:peau({ cercle(z - 0.28, 0), cercle(z - 0.2, 0.16), cercle(z + 0.2, 0.16), cercle(z + 0.28, 0) }, OR, { boucle = true, uni = true })
	end
	-- Ailerons bleus à bord doré. Celui du bas porte le gouvernail
	for turn = 0, 3 do
		local at = CF(BALLOON) * CFrame.Angles(0, 0, turn * math.pi / 2) * Roues.PROFIL
		m.lisse:contour(profil(-7.4, 4.4, -9.6, 7, -12.4, 7.8, -13.2, 7.6, -13.2, 1.4, -10, 3), 0.3, at, C.bleu, { arete = 0.08 })
		m.lisse:contour(profil(-7.1, 4.4, -9.4, 7.2, -9.9, 6.9, -7.7, 4.4), 0.42, at, OR, { uni = true })
		m.lisse:contour(profil(-9.4, 7.2, -12.4, 8.06, -13.2, 7.84, -13.2, 7.4, -12.4, 7.6, -9.8, 6.86), 0.42, at, OR, { uni = true })
		if turn ~= 2 then
			m.lisse:contour(profil(-13.3, 1.9, -13.3, 7.5, -14.6, 6.9, -14.8, 2.6), 0.26, at, clair(C.bleu, 0.18), { arete = 0.06, uni = true })
		end
		for _, r in { 3.4, 5.4 } do
			m.metal:cylindre(0.46, 0.34, at * CF(-13.2, r, 0) * CFrame.identity, OR, 6, { uni = true })
		end
	end
	-- Cordage : pattes d'oie des deux côtés, jusqu'au garde-corps
	for _, s in { -1, 1 } do
		for _, z in { -3.4, 1.6, 6.6, 11.6 } do
			local low = V(s * (along(HULL, z, 2) + 0.02), 1.72, z)
			local knot = low:Lerp(toile((z - 4.6) * 0.86, s * 48), 0.62)
			m.lisse:tube({ low, knot }, 0.15, C.cuir, { pans = 4, uni = true })
			for _, d in { -1.7, 0, 1.7 } do
				m.lisse:tube({ knot, toile((z - 4.6) * 0.86 + d, s * (50 - math.abs(d) * 1.5), 0.03) }, 0.11, C.cuir, { pans = 4, uni = true })
			end
			m.lisse:losange(V(0.42, 0.5, 0.42), CF(knot), OR, { uni = true })
		end
		-- Fanions entre deux cordages
		local function fil(t: number): Vector3
			local z = -3.4 + t * 5
			return V(s * (along(HULL, z, 2) + 0.06), 3.5 - sin(t * math.pi) * 0.5, z)
		end
		m.lisse:tube({ fil(0), fil(0.17), fil(0.34), fil(0.5), fil(0.66), fil(0.83), fil(1) }, 0.06, C.cuir, { pans = 3, uni = true })
		for i = 0, 5 do
			local top = fil((i + 0.5) / 6)
			local tint = ({ C.rouge, C.creme, C.bleu, OR })[i % 4 + 1]
			m.lisse:contour(profil(-0.3, 0, 0.3, 0, 0, -0.62), 0.05, CF(top) * Roues.PROFIL, tint, { uni = true })
		end
	end
end

local function coque(m: any)
	-- Bordages en lattes, préceinte dorée, quille
	local function anneau(p: { number }, grow: number): { Vector3 }
		local ring = {}
		for _, q in { { -1, 0 }, { -1.02, -0.3 }, { -0.94, -0.58 }, { -0.7, -0.85 }, { -0.3, -0.98 }, { 0.3, -0.98 }, { 0.7, -0.85 }, { 0.94, -0.58 }, { 1.02, -0.3 }, { 1, 0 } } do
			table.insert(ring, V(q[1] * (p[2] + grow), q[2] * p[3] + 0.02, p[1]))
		end
		return ring
	end
	local rings = {}
	for i, p in HULL do
		rings[i] = anneau(p, 0)
	end
	local hull, belly = C.boisClair, C.bois
	m.bois:peau(rings, belly, { bouts = false, teintes = { hull, belly, hull, C.boisSombre, C.boisSombre, C.boisSombre, hull, belly, hull }, force = 0.6 })
	for _, s in { -1, 1 } do
		local top, low = {}, {}
		for _, p in HULL do
			table.insert(top, V(s * (p[2] + 0.06), 0.06, p[1]))
			table.insert(low, V(s * (p[2] * 1.02 + 0.03), -0.3 * p[3], p[1]))
		end
		m.lisse:tube(top, 0.36, C.rouge, { pans = 4, uni = true })
		m.lisse:tube(low, 0.2, OR, { pans = 4, uni = true })
		-- Hublots
		for _, z in { 0.4, 3.4, 6.4, 9.4 } do
			local w, d = along(HULL, z, 2), along(HULL, z, 3)
			local at = CF(s * w * 0.99, -0.46 * d, z) * tourne(0, 0, s * -90)
			m.metal:tour({ { 0.34, -0.06 }, { 0.52, -0.04 }, { 0.52, 0.1 }, { 0.38, 0.14 }, { 0.34, 0.04 } }, at * tourne(s * 0, 0, s * 12), OR, { pans = 10, boucle = true, uni = true })
			m.lumiere:cylindre(0.08, 0.72, at * tourne(0, 0, s * 12), C.lampe, 10, { uni = true })
		end
		-- Sacs de lest pendus au bord
		for _, z in { 2.2, 4.9, 7.8, 10.6 } do
			local x = s * (along(HULL, z, 2) + 0.42)
			m.lisse:tube({ V(x * 0.98, 0.2, z), V(x, -0.35, z) }, 0.08, C.cuir, { pans = 4, uni = true })
			m.lisse:tour({ { 0, -1.36 }, { 0.32, -1.32 }, { 0.42, -1 }, { 0.36, -0.64 }, { 0.14, -0.46 }, { 0.2, -0.32 }, { 0, -0.32 } }, CF(x, 0, z), C.paille, { pans = 7 })
			m.lisse:tour({ { 0.14, -0.52 }, { 0.2, -0.5 }, { 0.2, -0.42 }, { 0.14, -0.4 } }, CF(x, 0, z), C.rouge, { pans = 7, boucle = true, uni = true })
		end
	end
	local keel = {}
	for i, p in HULL do
		table.insert(keel, V(0, -0.98 * p[3] - 0.04, p[1]))
	end
	m.bois:tube(keel, 0.42, C.boisSombre, { pans = 4, uni = true })
	-- Étrave
	m.bois:peau({
		{ V(-0.2, 0.9, -6.7), V(0.2, 0.9, -6.7), V(0.14, 0.95, -7.3), V(-0.14, 0.95, -7.3) },
		{ V(-0.22, -0.7, -6.4), V(0.22, -0.7, -6.4), V(0.16, -0.8, -7), V(-0.16, -0.8, -7) },
		{ V(-0.2, -1.6, -5.4), V(0.2, -1.6, -5.4), V(0.14, -1.8, -6), V(-0.14, -1.8, -6) },
	}, C.boisSombre, { boucle = true, bouts = true, uni = true })

	-- Pont : un fond qui épouse la coque, puis des planches qui s'arrêtent à son bord
	local outline = {}
	for _, p in HULL do
		table.insert(outline, Vector2.new(p[2], p[1]))
	end
	for i = #HULL, 1, -1 do
		table.insert(outline, Vector2.new(-HULL[i][2], HULL[i][1]))
	end
	m.bois:contour(outline, 0.1, CF(0, -0.09, 0) * tourne(90, 0, 0), C.bois, { uni = true })
	local count, wide = 14, 0.74
	for i = 1, count do
		local x = (i - 0.5 - count / 2) * wide
		local reach = math.abs(x) + wide / 2 - 0.06
		local front, back = -6.6, 12.5
		while along(HULL, front, 2) < reach do
			front += 0.1
		end
		while along(HULL, back, 2) < reach and back > 8 do
			back -= 0.1
		end
		m.bois:pave(V(wide - 0.05, 0.2, back - front), CF(x, -0.1, (front + back) / 2), C.boisClair:Lerp(C.bois, (i * 5 % 3) / 3), { axe = 3, arete = 0.04, uni = true })
	end

	-- Poupe : tableau rouge, deux fenêtres allumées, épi doré, fanal
	local stern = HULL[#HULL]
	m.lisse:contour(profil(-4.6, 0.1, -4.66, -0.45, -4.3, -0.9, -3.2, -1.3, -1.4, -1.5, 1.4, -1.5, 3.2, -1.3, 4.3, -0.9, 4.66, -0.45, 4.6, 0.1), 0.24, CF(0, 0, stern[1] + 0.02), C.rouge, { arete = 0.05 })
	for _, s in { -1, 1 } do
		m.lisse:pave(V(1.5, 0.84, 0.1), CF(s * 2.7, -0.5, stern[1] + 0.16), OR, { arete = 0.04, uni = true })
		m.lumiere:pave(V(1.26, 0.6, 0.1), CF(s * 2.7, -0.5, stern[1] + 0.19), C.lampe, { uni = true })
		m.lisse:pave(V(0.09, 0.64, 0.06), CF(s * 2.7, -0.5, stern[1] + 0.25), OR, { uni = true })
		m.lisse:pave(V(1.3, 0.08, 0.06), CF(s * 2.7, -0.5, stern[1] + 0.25), OR, { uni = true })
	end
end

-- Le coq sculpté de la proue : cou crème, crête, barbillons, bec, et ses plumes dorées sur l'étrave
local function coq(m: any)
	local at = CF(0, 1.5, -7.2)
	m.lisse:peau({
		{ V(-0.62, 0.3, -5.9), V(0.62, 0.3, -5.9), V(0.5, 0.3, -7.3), V(-0.5, 0.3, -7.3) },
		{ V(-0.52, 1.2, -6.4), V(0.52, 1.2, -6.4), V(0.44, 1.1, -7.5), V(-0.44, 1.1, -7.5) },
		{ V(-0.36, 2, -6.9), V(0.36, 2, -6.9), V(0.3, 1.9, -7.7), V(-0.3, 1.9, -7.7) },
	}, C.creme, { boucle = true, bouts = true })
	m.lisse:boule(V(0.96, 1, 1.12), at * CF(0, 0.86, -0.12), C.creme, { pans = 8 })
	m.lisse:tour({ { 0.26, 0 }, { 0.2, 0.3 }, { 0, 0.62 } }, at * CF(0, 0.82, -0.6) * tourne(-100, 0, 0), C.orange, { pans = 6, uni = true })
	for i, c in { { 0.3, 0.42, -0.36 }, { 0.42, 0.56, -0.06 }, { 0.36, 0.5, 0.26 } } do
		m.lisse:losange(V(0.22, c[2] * 1.7, c[1] * 1.4), at * CF(0, 1.36 + (if i == 2 then 0.12 else 0), c[3]) * tourne(-14, 0, 0), C.rouge, { uni = true })
	end
	for _, s in { -1, 1 } do
		m.lisse:losange(V(0.16, 0.6, 0.26), at * CF(s * 0.12, 0.36, -0.62), C.rouge, { uni = true })
		m.lisse:boule(V(0.1, 0.24, 0.22), at * CF(s * 0.42, 0.98, -0.38), C.encre, { pans = 8, uni = true })
		m.lisse:boule(V(0.06, 0.09, 0.08), at * CF(s * 0.47, 1.04, -0.42), C.neige, { pans = 6, uni = true })
		for i = 0, 3 do
			m.lisse:losange(V(0.14, 0.42, 1.5 - i * 0.18), CF(s * (0.62 + i * 0.36), 0.42 - i * 0.24, -6.1 + i * 0.36) * tourne(-14, s * 42, 0), if i % 2 == 0 then OR else C.orange, { uni = true })
		end
	end
end

local function bord(m: any)
	-- Garde-corps tourné, ouvert à gauche pour l'échelle
	for _, s in { -1, 1 } do
		local runs = if s < 0 then { { -5, -3.4, -1.1 }, { 1.1, 3, 5, 7, 9.2, 11.6 } } else { { -5, -3.4, -1.6, 0.4, 2.4, 4.6, 6.8, 9.2, 11.6 } }
		for _, run in runs do
			local high, mid = {}, {}
			for _, z in run do
				local x = s * (along(HULL, z, 2) - 0.06)
				m.bois:tour({ { 0.2, 0.1 }, { 0.2, 0.3 }, { 0.1, 0.42 }, { 0.17, 0.8 }, { 0.1, 1.2 }, { 0.18, 1.34 }, { 0.18, 1.5 } }, CF(x, 0, z), C.boisSombre, { pans = 6, uni = true })
				table.insert(high, V(x, 1.58, z))
				table.insert(mid, V(x, 0.84, z))
			end
			m.bois:tube(high, 0.3, C.boisClair, { pans = 6, uni = true })
			m.lisse:tube(mid, 0.11, C.cuir, { pans = 4, uni = true })
			for _, z in { run[1], run[#run] } do
				m.lisse:tour({ { 0.12, 1.66 }, { 0.22, 1.78 }, { 0.22, 1.92 }, { 0, 2.1 } }, CF(s * (along(HULL, z, 2) - 0.06), 0, z), OR, { pans = 8, uni = true })
			end
		end
		-- Lanternes : deux devant, deux derrière
		for _, z in { -5, 11.6 } do
			local x = s * (along(HULL, z, 2) - 0.06)
			m.metal:tour({ { 0.26, 2 }, { 0.3, 2.06 }, { 0.3, 2.14 }, { 0.2, 2.18 } }, CF(x, 0, z), C.fer, { pans = 6, uni = true })
			m.lumiere:tour({ { 0.2, 2.16 }, { 0.26, 2.3 }, { 0.26, 2.56 }, { 0.2, 2.7 } }, CF(x, 0, z), C.lampe, { pans = 6, uni = true })
			m.metal:tour({ { 0.34, 2.68 }, { 0.34, 2.74 }, { 0.1, 2.98 }, { 0.1, 3.1 }, { 0, 3.12 } }, CF(x, 0, z), C.fer, { pans = 6, uni = true })
		end
	end
	m.bois:tube({ V(-4.7, 1.58, 11.6), V(-4.4, 1.58, 12.4), V(4.4, 1.58, 12.4), V(4.7, 1.58, 11.6) }, 0.3, C.boisClair, { pans = 6, uni = true })
	for _, x in { -3.2, -1.1, 1.1, 3.2 } do
		m.bois:tour({ { 0.2, 0.1 }, { 0.2, 0.3 }, { 0.1, 0.42 }, { 0.17, 0.8 }, { 0.1, 1.2 }, { 0.18, 1.34 }, { 0.18, 1.5 } }, CF(x, 0, 12.4), C.boisSombre, { pans = 6, uni = true })
	end

	-- Poste de pilotage : colonne tournée, habitacle du compas, deux tuyaux acoustiques
	m.bois:tour({ { 0.62, 0 }, { 0.62, 0.16 }, { 0.36, 0.3 }, { 0.26, 0.9 }, { 0.34, 1.5 }, { 0.26, 2.1 }, { 0.36, 2.3 } }, CF(0, 0, -2.04), C.boisSombre, { pans = 8, uni = true })
	m.bois:pave(V(0.62, 0.72, 0.6), CF(0, 2.62, -2.04), C.bois, { arete = 0.08, uni = true })
	m.metal:tour({ { 0.42, 2.98 }, { 0.46, 3.04 }, { 0.44, 3.3 }, { 0.26, 3.52 }, { 0, 3.6 } }, CF(0, 0, -2.04), OR, { pans = 10, uni = true })
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 1.5, 0, -2.3), V(s * 1.5, 1.9, -2.3), V(s * 1.5, 2.2, -2) }, 0.16, C.brique, { pans = 6, rayon = 0.2, segments = 2, uni = true })
		m.metal:tour({ { 0.08, 0 }, { 0.12, 0.14 }, { 0.26, 0.28 }, { 0.2, 0.2 } }, CF(s * 1.5, 2.16, -2.04) * tourne(44, 0, 0), OR, { pans = 8, uni = true })
	end
	-- À l'avant : longue-vue sur son trépied, tonneau, cordage lové, ancre
	local eye = CF(1.5, 1.9, -4)
	m.metal:tour({ { 0.1, -0.7 }, { 0.14, -0.66 }, { 0.12, -0.1 }, { 0.16, -0.1 }, { 0.16, 0.4 }, { 0.2, 0.4 }, { 0.2, 0.8 }, { 0.24, 0.86 }, { 0.2, 0.92 }, { 0, 0.88 } }, eye * tourne(-80, 0, 0), OR, { pans = 8, uni = true })
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		m.bois:tube({ eye.Position + V(0, -0.1, 0), V(1.5 + cos(a) * 0.5, 0, -4 + sin(a) * 0.5) }, 0.11, C.boisSombre, { pans = 4, uni = true })
	end
	m.bois:tour({ { 0.5, 0 }, { 0.62, 0.36 }, { 0.62, 0.84 }, { 0.5, 1.2 }, { 0, 1.2 } }, CF(-1.7, 0, -4), C.bois, { pans = 10 })
	for _, y in { 0.24, 0.92 } do
		m.metal:tour({ { 0.58, y - 0.06 }, { 0.65, y - 0.06 }, { 0.65, y + 0.06 }, { 0.58, y + 0.06 } }, CF(-1.7, 0, -4), C.fer, { pans = 10, boucle = true, uni = true })
	end
	for i = 0, 2 do
		m.lisse:anneau(0.42 - i * 0.07, 0.14, CF(-0.1, 0.08 + i * 0.12, -4.7), C.paille, 10, 5, { uni = true })
	end
	m.metal:tube({ V(3.6, 0.1, -4.2), V(3.9, -1.6, -4.1) }, 0.18, C.fer, { pans = 5, uni = true })
	m.metal:tube({ V(4.6, -1.2, -3.6), V(4.35, -1.75, -3.8), V(3.92, -1.95, -4.1), V(3.4, -1.75, -4.5), V(3.1, -1.2, -4.7) }, 0.22, C.fer, { pans = 5, uni = true })
	m.metal:tube({ V(3.4, -0.2, -4.4), V(4.1, -0.25, -3.9) }, 0.16, C.fer, { pans = 5, uni = true })

	-- Moteur de cuivre, à l'arrière sur son berceau
	local engine = CF(0, 0.4, 12.9) * Roues.DEVANT
	m.metal:tour({ { 0.3, -0.72 }, { 0.62, -0.62 }, { 0.78, -0.4 }, { 0.78, 0.36 }, { 0.6, 0.6 } }, engine, C.brique, { pans = 10 })
	for _, y in { -0.34, 0.24 } do
		m.metal:tour({ { 0.78, y - 0.07 }, { 0.86, y - 0.07 }, { 0.86, y + 0.07 }, { 0.78, y + 0.07 } }, engine, OR, { pans = 10, boucle = true, uni = true })
	end
	for i = 0, 4 do
		local a = rad(-60 + i * 30)
		m.metal:cylindre(0.4, 0.24, CF(sin(a) * 0.94, 0.4 + cos(a) * 0.94, 12.9) * tourne(0, 0, -math.deg(a)), C.acier, 6, { uni = true })
	end
	for _, s in { -1, 1 } do
		m.metal:tube({ V(s * 0.6, -0.2, 13), V(s * 1.1, -0.7, 12.7) }, 0.2, C.fer, { pans = 4, uni = true })
		m.metal:tube({ V(s * 0.74, 0.5, 12.8), V(s * 1.5, 0.6, 12.9), V(s * 1.7, 1, 13.5) }, 0.2, C.fer, { pans = 6, rayon = 0.2, segments = 2, uni = true })
	end

	-- Fanion à l'épi, tout derrière
	m.bois:tube({ V(0, 1.6, 12.4), V(0, 3.9, 13.1) }, 0.13, C.boisSombre, { pans = 5, uni = true })
	m.lisse:contour(profil(0, 0.5, 1.7, 0.36, 1.3, 0, 1.7, -0.36, 0, -0.5), 0.07, CF(0, 3.3, 13) * tourne(0, -90, 0), C.rouge, { uni = true })
end

function Dirigeable.build(model: Model, base: CFrame)
	local car = Config.Vehicles.airship
	local deck = base * CF(0, car.lift, 0)
	-- On remonte par l'échelle : c'est là que se pose l'invite
	Roues.repere(model, base, CF(-5.4, 2.5, 0))
	Bloc.moule(model, "dirigeable:ballon", deck, ballon, { fondre = { "metal" } })
	Bloc.moule(model, "dirigeable", deck, function(m)
		coque(m)
		coq(m)
		bord(m)
		-- Échelle de corde, un peu creuse, jusqu'en bas
		for _, z in { -0.62, 0.62 } do
			m.lisse:tube({ V(-5.1, 0.5, z), V(-5.42, -0.1, z), V(-5.5, -2, z), V(-5.36, -car.lift + 0.4, z) }, 0.12, C.cuir, { pans = 4, uni = true })
		end
		for i = 0, 5 do
			m.bois:pave(V(0.36, 0.14, 1.5), CF(-5.46 + math.abs(i - 2.5) * 0.02, -0.4 - i * 0.74, 0), C.boisClair, { axe = 3, arete = 0.04, uni = true })
		end
	end, { fondre = { "metal" } })

	-- Barre à roue
	local steer = car.rider.steer
	Roues.guidon(model, base, "airship", function(m)
		local axis = CF(0, steer[1], steer[2]) * tourne(steer[3], 0, 0)
		m.bois:anneau(0.84, 0.2, axis, C.bois, 16, 6, { uni = true })
		m.metal:anneau(0.84, 0.07, axis * CF(0, 0.1, 0), OR, 16, 4, { uni = true })
		m.metal:tour({ { 0.16, -0.4 }, { 0.26, -0.16 }, { 0.26, 0.1 }, { 0.16, 0.2 }, { 0, 0.22 } }, axis, OR, { pans = 8, uni = true })
		for i = 0, 7 do
			local spoke = axis * CFrame.Angles(0, i * math.pi / 4, 0)
			m.bois:tour({ { 0.06, 0.2 }, { 0.1, 0.46 }, { 0.06, 0.72 }, { 0.06, 0.92 }, { 0.12, 1.04 }, { 0.09, 1.26 }, { 0, 1.3 } }, spoke * tourne(90, 0, 0), if i == 0 then C.rouge else C.boisSombre, { pans = 5, uni = true })
		end
	end)
	-- Gouvernail, sous la queue du ballon : il penche du côté opposé au virage
	local hinge = CF(0, car.lift + BALLOON.Y - 4.6, BALLOON.Z + 13.3)
	Roues.pivot(model, base, "Gouvernail", hinge, -1, "gouvernail", function(m)
		local at = CF(0, car.lift, 0) * CF(BALLOON) * CFrame.Angles(0, 0, math.pi) * Roues.PROFIL
		m.lisse:contour(profil(-13.3, 1.9, -13.3, 7.6, -15.4, 7, -15.7, 3), 0.28, at, clair(C.bleu, 0.18), { arete = 0.06, uni = true })
		m.lisse:contour(profil(-15.4, 7, -15.7, 3, -15.3, 2.9, -15, 7.1), 0.36, at, OR, { uni = true })
	end)
	-- Hélice : elle tourne avec la distance parcourue
	Roues.roue(model, "Helice", "helice", deck * CF(0, 0.4, 13.7) * CFrame.Angles(0, rad(90), 0), 2, function(m)
		m.lisse:tour({ { 0.34, -0.3 }, { 0.36, 0.1 }, { 0.22, 0.4 }, { 0, 0.56 } }, Roues.COUCHE, OR, { pans = 8, uni = true })
		for i = 0, 3 do
			local blade = CFrame.Angles(i * math.pi / 2, 0, 0)
			local function coupe(y: number, w: number, twist: number): { Vector3 }
				local c = blade * CF(0, y, 0) * CFrame.Angles(0, rad(twist), 0)
				return { c * V(-0.07, 0, -w), c * V(0.07, 0, -w * 0.6), c * V(0.09, 0, w * 0.6), c * V(-0.05, 0, w) }
			end
			m.lisse:peau({ coupe(0.2, 0.16, 62), coupe(0.8, 0.34, 48), coupe(1.7, 0.42, 34), coupe(2.3, 0.3, 26) }, C.boisClair, { boucle = true, bouts = true, uni = true })
			m.lisse:peau({ coupe(2.3, 0.31, 26), coupe(2.62, 0.16, 22) }, OR, { boucle = true, bouts = true, uni = true })
		end
	end)
end

return Dirigeable
