-- Sol de la place centrale : dallage en éventail, rond-point pavé autour de la fontaine, voies pavées vers les rues, et
-- petits chemins fleuris vers les lieux du village. Tout est à plat, à Config.Ground.plaza : rien ne se superpose.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Voirie = require(script.Parent.Voirie)

local Place = {}

local C = Palette.couleurs
local SOL, MAP = Config.Ground, Config.Map
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local UP = Vector3.yAxis

local TOP = SOL.plaza
local RADIUS = MAP.plaza / 2
local HOLE, OUT = MAP.circle[1], MAP.circle[2] -- chaussée du rond-point
local VOIE = 8 -- demi-largeur des voies pavées
local LANE = VOIE + 0.6 -- et de leur bordure
local STREET = MAP.streetWidth / 2 + MAP.sidewalk -- demi-largeur d'une rue, trottoirs compris

-- Pavés de la chaussée : granit chaud, plus sombre que les dalles
local SETT = { C.goudron:Lerp(C.pierre, 0.5), C.goudron:Lerp(C.pierre, 0.62), C.goudron:Lerp(C.pierre, 0.42), C.goudron:Lerp(C.pierre, 0.5):Lerp(C.brique, 0.22), C.goudron:Lerp(C.pierre, 0.55) }
local SLAB = { clair(C.pierre, 0.12), C.pierre:Lerp(C.creme, 0.35), clair(C.pierre, 0.2), C.pierre:Lerp(C.creme, 0.5), C.pierre:Lerp(C.paille, 0.22) }
local ACCENT = { C.brique, clair(C.brique, 0.1), sombre(C.brique, 0.06) }
local KERB = Voirie.BORDURE
local JOINT = sombre(C.pierre, 0.36)

-- Point à r du centre, dans la direction t (degrés) : 0 vers -Z, 90 vers +X
local function polar(r: number, t: number, y: number): Vector3
	local angle = math.rad(t)
	return V(math.sin(angle) * r, y, -math.cos(angle) * r)
end

-- Un pavé ou une dalle : part d'anneau de r0 à r1, de t0 à t1
local function slab(m: any, r0: number, r1: number, t0: number, t1: number, color: Color3, gap: number, y: number?)
	local top = y or TOP
	local g0, g1 = math.deg(gap / math.max(r0, 0.5)), math.deg(gap / r1)
	m.pierre:face({ polar(r0 + gap, t0 + g0, top), polar(r1 - gap, t0 + g1, top), polar(r1 - gap, t1 - g1, top), polar(r0 + gap, t1 - g0, top) }, UP, color)
end

-- Anneau de n dalles sur span degrés, décalé d'une demi-dalle si shift (les demies restent aux bouts)
local function ring(m: any, r0: number, r1: number, from: number, to: number, n: number, colors: { Color3 }, seed: number, gap: number, shift: boolean?, y: number?)
	local step = (to - from) / n
	local first = if shift then -0.5 else 0
	for i = 0, if shift then n else n - 1 do
		local a = math.max(from, from + (i + first) * step)
		local b = math.min(to, from + (i + first + 1) * step)
		slab(m, r0, r1, a, b, colors[(i * 7 + seed * 3 + (i * seed) % 3) % #colors + 1], gap, y)
	end
end

-- Un huitième du cœur de la place : dalles autour de la fontaine, puis chaussée pavée du rond-point
local function coeur(m: any)
	for k = 0, 2 do
		m.pierre:face({ polar(0, 0, TOP - 0.03), polar(OUT + 0.9, k * 15, TOP - 0.03), polar(OUT + 0.9, k * 15 + 15, TOP - 0.03) }, UP, JOINT)
	end
	ring(m, 6, 10.6, 0, 45, 3, SLAB, 1, 0.05)
	ring(m, 10.6, 11.5, 0, 45, 7, ACCENT, 2, 0.04)
	ring(m, 11.5, 14, 0, 45, 4, SLAB, 3, 0.05, true)
	ring(m, 14, 16.4, 0, 45, 5, SLAB, 4, 0.05)
	ring(m, 16.4, 17.4, 0, 45, 10, ACCENT, 1, 0.04)
	ring(m, 17.4, HOLE, 0, 45, 5, KERB, 2, 0.04)
	local rows = 6
	for i = 0, rows - 1 do
		local r0 = HOLE + i * (OUT - HOLE) / rows
		ring(m, r0, r0 + (OUT - HOLE) / rows, 0, 45, 9 + i // 2, SETT, i + 1, 0.05, i % 2 == 1)
	end
	ring(m, OUT, OUT + 0.6, 0, 45, 8, KERB, 1, 0.03)
end

-- Voie pavée du rond-point jusqu'à la rue, le long de -Z, et sa pente vers la chaussée
local function voie(m: any)
	local pitch = 1.42
	local from, to = OUT + 0.6, RADIUS
	local function start(x: number): number
		return math.sqrt(from * from - x * x)
	end
	-- Joint sous les pavés, en bandes qui suivent l'arrondi
	for i = -4, 3 do
		local x0, x1 = i * LANE / 4, (i + 1) * LANE / 4
		m.pierre:face({ V(x0, TOP - 0.03, -start(x0)), V(x1, TOP - 0.03, -start(x1)), V(x1, TOP - 0.03, -to), V(x0, TOP - 0.03, -to) }, UP, JOINT)
	end
	local columns = 9
	local wide = VOIE * 2 / columns
	local rows = math.ceil((to - start(VOIE)) / pitch)
	for r = 0, rows - 1 do
		local far = to - r * pitch
		for c = 0, if r % 2 == 1 then columns else columns - 1 do
			local shift = if r % 2 == 1 then -0.5 else 0
			local x0, x1 = math.max(-VOIE, -VOIE + (c + shift) * wide), math.min(VOIE, -VOIE + (c + shift + 1) * wide)
			local near0, near1 = math.max(far - pitch, start(x0)), math.max(far - pitch, start(x1))
			if far - math.min(near0, near1) > 0.25 then
				local g = 0.05
				m.pierre:face({ V(x0 + g, TOP, -math.min(near0 + g, far - g)), V(x1 - g, TOP, -math.min(near1 + g, far - g)), V(x1 - g, TOP, -far + g), V(x0 + g, TOP, -far + g) }, UP, SETT[(c * 7 + r * 3 + (c * r) % 4) % #SETT + 1])
			end
		end
	end
	-- Bordures affleurantes
	for _, s in { -1, 1 } do
		local near = start(LANE)
		local n = 9
		for i = 0, n - 1 do
			local a, b = near + (to - near) * i / n + 0.03, near + (to - near) * (i + 1) / n - 0.03
			m.pierre:face({ V(s * VOIE, TOP, -a), V(s * LANE, TOP, -a), V(s * LANE, TOP, -b), V(s * VOIE, TOP, -b) }, UP, KERB[i % #KERB + 1])
		end
	end
	-- Pente : la rue est plus basse que la place
	local drop = Voirie.PENTE
	m.pierre:face({ V(-LANE, TOP - 0.03, -to), V(LANE, TOP - 0.03, -to), V(LANE, TOP - 0.03, -to - 0.2), V(-LANE, TOP - 0.03, -to - 0.2) }, UP, JOINT)
	m.pierre:face({ V(-LANE - 0.4, TOP, -to), V(LANE + 0.4, TOP, -to), V(LANE + 0.4, SOL.road, -to - drop), V(-LANE - 0.4, SOL.road, -to - drop) }, V(0, 1, -0.12), SETT[1])
	for i = 0, 8 do
		local x = -VOIE + i * wide
		m.pierre:face({ V(x + 0.05, TOP + 0.015, -to - 0.05), V(x + wide - 0.05, TOP + 0.015, -to - 0.05), V(x + wide - 0.05, SOL.road + 0.02, -to - drop + 0.1), V(x + 0.05, SOL.road + 0.02, -to - drop + 0.1) }, V(0, 1, -0.12), SETT[(i * 3) % #SETT + 1])
	end
end

-- Dallage entre deux voies : de la direction 0 à la direction span (90 ou 45)
local function quartier(span: number): (any) -> ()
	return function(m)
		local function edge(r: number): number
			return math.deg(math.asin(LANE / r))
		end
		-- Joint : bandes entre les deux voies, jusqu'au bord de la place
		local bounds = { OUT + 0.6, 32, 40, 48, RADIUS - 0.7 }
		for i = 1, #bounds - 1 do
			local r0, r1 = bounds[i], bounds[i + 1]
			local n = if span > 45 then 6 else 3
			for k = 0, n - 1 do
				local function t(r: number, j: number): number
					return edge(r) + (span - 2 * edge(r)) * j / n
				end
				m.pierre:face({ polar(r0, t(r0, k), TOP - 0.03), polar(r1, t(r1, k), TOP - 0.03), polar(r1, t(r1, k + 1), TOP - 0.03), polar(r0, t(r0, k + 1), TOP - 0.03) }, UP, JOINT)
			end
		end
		-- Dalles : leur nombre suit la longueur de l'arc, si bien qu'elles gardent la même taille
		local rings = { { 27.6, 30.2, SLAB, 3 }, { 30.2, 31.1, ACCENT, 1.7 }, { 31.1, 34.6, SLAB, 3.6 }, { 34.6, 38.1, SLAB, 3.3 }, { 38.1, 39, ACCENT, 1.7 }, { 39, 42.6, SLAB, 3.7 }, { 42.6, 46.2, SLAB, 3.4 }, { 46.2, 47.1, ACCENT, 1.7 }, { 47.1, 50.7, SLAB, 3.8 }, { 50.7, RADIUS - 0.7, SLAB, 3.5 } }
		for i, row in rings do
			local r0, r1, colors, size = row[1] :: number, row[2] :: number, row[3] :: { Color3 }, row[4] :: number
			local middle = (r0 + r1) / 2
			local from, to = edge(middle), span - edge(middle)
			local n = math.max(1, math.round(math.rad(to - from) * middle / size))
			local gap = 0.05
			for k = 0, n - 1 do
				-- Les dalles du bord suivent la voie, les autres un rayon
				local function t(r: number, j: number): number
					if j == 0 then
						return edge(r)
					elseif j == n then
						return span - edge(r)
					end
					return from + (to - from) * j / n
				end
				local g0, g1 = math.deg(gap / r0), math.deg(gap / r1)
				m.pierre:face({ polar(r0 + gap, t(r0, k) + g0, TOP), polar(r1 - gap, t(r1, k) + g1, TOP), polar(r1 - gap, t(r1, k + 1) - g1, TOP), polar(r0 + gap, t(r0, k + 1) - g0, TOP) }, UP, colors[(k * 7 + i * 5 + (k * i) % 3) % #colors + 1])
			end
		end
		-- Bord de la place : bordure de pierre, son chant, et le raccord aux trottoirs des deux rues
		local corner = math.deg(math.asin(STREET / RADIUS))
		local n = math.round(math.rad(span - 2 * corner) * RADIUS / 3)
		for k = 0, n - 1 do
			local a, b = corner + (span - 2 * corner) * k / n, corner + (span - 2 * corner) * (k + 1) / n
			local tint = KERB[(k * 5) % #KERB + 1]
			slab(m, RADIUS - 0.75, RADIUS + 0.02, a, b, tint, 0.02, TOP + 0.03)
			m.pierre:face({ polar(RADIUS, a, 0), polar(RADIUS, a, TOP + 0.03), polar(RADIUS, b, TOP + 0.03), polar(RADIUS, b, 0) }, polar(1, (a + b) / 2, 0), sombre(tint, 0.15))
		end
		for _, side in { 0, 1 } do
			-- Repère de la rue : z le long d'elle, x vers le dallage
			local function at(x: number, z: number, y: number): Vector3
				local t = math.deg(math.atan2(x, z))
				return polar(math.sqrt(x * x + z * z), if side == 0 then t else span - t, y)
			end
			local inner = RADIUS - 0.7
			local z0, z1 = math.sqrt(inner * inner - LANE * LANE), math.sqrt(inner * inner - STREET * STREET)
			m.pierre:face({ at(LANE, z0 - 0.8, TOP - 0.03), at(LANE, RADIUS, TOP - 0.03), at(STREET, RADIUS, TOP - 0.03), at(STREET, z1 - 0.8, TOP - 0.03) }, UP, JOINT)
			m.pierre:face({ at(LANE, z0, TOP), at(LANE, RADIUS, TOP), at(STREET, RADIUS, TOP), at(STREET, z1, TOP) }, UP, SLAB[2])
			m.pierre:face({ at(STREET, z1, 0), at(STREET, z1, TOP), at(STREET, RADIUS, TOP), at(STREET, RADIUS, 0) }, at(1, 0, 0), sombre(KERB[1], 0.15))
		end
	end
end

-- Petit chemin fleuri : dalles irrégulières entre deux bordures basses, fleurs des deux côtés
local ALLEE = 8
-- Place d'une des six fleurs d'un côté, le long du chemin
local function rang(i: number): number
	return -ALLEE / 2 + 0.7 + i * ALLEE / 6
end

-- bare : celles qui manquent, là où un pas-japonais traverse la plate-bande
local function allee(width: number, bare: { [string]: boolean }): (any) -> ()
	return function(m)
		local half = width / 2
		local y = SOL.path
		local random = Random.new(21)
		m.pierre:face({ V(-half, y - 0.03, -ALLEE / 2), V(half, y - 0.03, -ALLEE / 2), V(half, y - 0.03, ALLEE / 2), V(-half, y - 0.03, ALLEE / 2) }, UP, C.chemin:Lerp(C.pierre, 0.35))
		-- Trois rangées de dalles, aux joints décalés
		local wide = (width - 1.1) / 3
		for c = 0, 2 do
			local x0 = -half + 0.55 + c * wide
			local cuts = if c == 1 then { 0, 2.9, 5.1, 8 } else { 0, 2, 4.6, 6.4, 8 }
			for i = 1, #cuts - 1 do
				local a, b = cuts[i] - ALLEE / 2 + 0.07, cuts[i + 1] - ALLEE / 2 - 0.07
				local function near(): number
					return random:NextNumber(0, 0.12)
				end
				m.pierre:face({ V(x0 + near(), y, a + near()), V(x0 + wide - 0.1 - near(), y, a + near()), V(x0 + wide - 0.1 - near(), y, b - near()), V(x0 + near(), y, b - near()) }, UP, SLAB[(i * 3 + c * 2) % #SLAB + 1])
			end
		end
		for _, s in { -1, 1 } do
			for i = 0, 4 do
				local z = (i - 2) * ALLEE / 5
				m.pierre:carreau(V(0.5, ALLEE / 5 - 0.1, 0.32), CF(s * (half - 0.22), 0.16, z) * CFrame.Angles(math.rad(90), 0, 0), KERB[(i * 2 + s) % #KERB + 1], { arete = 0.09, force = 0.4, cotes = true })
			end
			-- Plate-bande : terre, herbe et fleurs cubiques
			m.lisse:face({ V(s * half, 0.05, -ALLEE / 2), V(s * (half + 1.5), 0.05, -ALLEE / 2), V(s * (half + 1.5), 0.05, ALLEE / 2), V(s * half, 0.05, ALLEE / 2) }, UP, sombre(C.terre, 0.05))
			for i = 0, 5 do
				if bare[s .. "/" .. i] then
					continue
				end
				local at = V(s * (half + 0.45 + (i % 2) * 0.6), 0.05, rang(i))
				local petal = ({ C.rose, C.jaune, C.creme, C.violet, C.rouge })[(i * 2 + s + 1) % 5 + 1]
				local tall = 0.62 + (i * 5 % 3) * 0.14
				m.lisse:tube({ at, at + V(0, tall, 0) }, 0.09, C.feuille, { pans = 3, uni = true, ouvert = true })
				m.lisse:tour({ { 0.36, 0.06 }, { 0.14, 0.17 }, { 0, 0.27, if petal == C.jaune then C.orange else C.jaune } }, CF(at + V(0, tall - 0.03, 0)) * CFrame.Angles(0, i, 0.15 * s), petal, { pans = 5, uni = true, ouvert = true })
				Voirie.touffe(m.lisse, at + V(s * 0.25, 0, 0.55), 0.6, i)
			end
		end
	end
end

-- Chemin fleuri entre deux points au sol. gates : là où d'autres chemins le rejoignent, sans marcher sur les fleurs
function Place.allee(parent: Instance, from: Vector3, to: Vector3, width: number, gates: { Vector3 }?)
	local openings: { Vector3 } = gates or {}
	local cf, length = Voirie.entre(from, to)
	Bloc.mur(parent, V(width, 1, length), cf * CF(0, SOL.path - 0.5, 0), Enum.Material.Slate)
	Voirie.repeter(from, to, ALLEE, function(at, stretch)
		local bare: { [string]: boolean } = {}
		local names = {}
		for _, gate in openings do
			local spot = at:PointToObjectSpace(gate)
			local side = if spot.X > 0 then 1 else -1
			for i = 0, 5 do
				if math.abs(math.abs(spot.X) - width / 2) < 2 and math.abs(rang(i) * stretch.Z - spot.Z) < 1.75 then
					bare[side .. "/" .. i] = true
					table.insert(names, side .. "/" .. i)
				end
			end
		end
		Bloc.moule(parent, `allee:{width}:{table.concat(names, " ")}`, at, allee(width, bare), { etire = stretch, ombre = false })
	end)
end

-- Petite place ronde, pavée en cercles et bordée de fleurs. at : son centre, au sol
function Place.placette(parent: Instance, at: Vector3, radius: number)
	local y = SOL.path
	local ground = Bloc.mur(parent, V(1, radius * 2, radius * 2), CF(at.X, y - 0.5, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate)
	ground.Shape = Enum.PartType.Cylinder
	for i = 0, 3 do
		Bloc.moule(parent, `placette:{radius}`, CF(at) * CFrame.Angles(0, math.rad(-i * 90), 0), function(m)
			for k = 0, 5 do
				m.pierre:face({ polar(0, 0, y - 0.03), polar(radius, k * 15, y - 0.03), polar(radius, k * 15 + 15, y - 0.03) }, UP, JOINT)
			end
			local bounds = { 2.4, 3.6, 4.9, 6.2, 7.4, radius - 0.6 }
			for r = 1, #bounds - 1 do
				ring(m, bounds[r], bounds[r + 1], 0, 90, 3 + r * 2, if r == 3 then ACCENT else SETT, r, 0.05, r % 2 == 0, y)
			end
			ring(m, radius - 0.6, radius, 0, 90, 11, KERB, 3, 0.03, false, y)
		end, { ombre = false })
	end
end

-- Esplanade rectangulaire : dalles de toutes tailles, quelques briques, bordure de pierre. cf : au sol, au milieu
local OPUS = { { 0, 0, 2, 2 }, { 2, 0, 1, 2 }, { 3, 0, 1, 1 }, { 3, 1, 1, 1 }, { 0, 2, 1, 1 }, { 0, 3, 2, 1 }, { 1, 2, 2, 1 }, { 2, 3, 1, 1 }, { 3, 2, 1, 2 } }
local CARREAU, BORD = 8, 0.7
Place.ESPLANADE = 0.35 -- hauteur de son dessus
function Place.esplanade(parent: Instance, cf: CFrame, width: number, depth: number)
	local top = Place.ESPLANADE
	Bloc.mur(parent, V(width, 1, depth), cf * CF(0, top - 0.5, 0), Enum.Material.Slate)
	local inside = Vector2.new(width - BORD * 2, depth - BORD * 2)
	local columns, rows = math.round(inside.X / CARREAU), math.round(inside.Y / CARREAU)
	local wide, deep = inside.X / columns, inside.Y / rows
	for c = 0, columns - 1 do
		for r = 0, rows - 1 do
			local quarter = (c * 3 + r * 5) % 4
			local at = cf * CF((c + 0.5) * wide - inside.X / 2, 0, (r + 0.5) * deep - inside.Y / 2) * CFrame.Angles(0, quarter * math.pi / 2, 0)
			local stretch = if quarter % 2 == 0 then V(wide / CARREAU, 1, deep / CARREAU) else V(deep / CARREAU, 1, wide / CARREAU)
			Bloc.moule(parent, "esplanade", at, function(m)
				local half, unit = CARREAU / 2, CARREAU / 4
				m.pierre:face({ V(-half, top - 0.03, -half), V(half, top - 0.03, -half), V(half, top - 0.03, half), V(-half, top - 0.03, half) }, UP, JOINT)
				for i, tile in OPUS do
					local x0, z0 = -half + tile[1] * unit + 0.05, -half + tile[2] * unit + 0.05
					local x1, z1 = x0 + tile[3] * unit - 0.1, z0 + tile[4] * unit - 0.1
					local small = tile[3] * tile[4] == 1
					local color = if small and i % 2 == 0 then ACCENT[i % #ACCENT + 1] else SLAB[(i * 2) % #SLAB + 1]
					m.pierre:face({ V(x0, top, z0), V(x1, top, z0), V(x1, top, z1), V(x0, top, z1) }, UP, color)
				end
			end, { etire = stretch, ombre = false })
		end
	end
	-- Bordure : de grosses pierres, un bouquet d'herbe de temps en temps
	for side = 0, 3 do
		local face = cf * CFrame.Angles(0, side * math.pi / 2, 0)
		local length, away = if side % 2 == 0 then width else depth - BORD * 2, (if side % 2 == 0 then depth else width) / 2 - BORD / 2
		local count = math.round(length / CARREAU)
		for i = 0, count - 1 do
			Bloc.moule(parent, "esplanade:bord", face * CF((i + 0.5) * length / count - length / 2, 0, -away), function(m)
				for k = 0, 3 do
					m.pierre:pave(V(CARREAU / 4 - 0.07, top + 0.09, BORD), CF((k - 1.5) * CARREAU / 4, (top + 0.09) / 2, 0), KERB[(k * 3) % #KERB + 1], { arete = 0.09, force = 0.5 })
				end
				for k = 0, 2 do
					Voirie.touffe(m.lisse, V(-3 + k * 2.7, 0.05, -BORD / 2 - 0.3), 0.8, k)
				end
			end, { etire = V(length / count / CARREAU, 1, 1), ombre = false })
		end
	end
end

-- Direction d'un point du village, en degrés : 0 vers -Z, 90 vers +X
function Place.direction(spot: { number }): number
	return math.deg(math.atan2(spot[1], -spot[2])) % 360
end

function Place.build(parent: Instance)
	local model = Bloc.model(parent, "Place")
	-- Ce qui porte le joueur : un vrai disque, invisible
	local ground = Bloc.mur(model, V(1, RADIUS * 2, RADIUS * 2), CF(0, TOP - 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate)
	ground.Shape = Enum.PartType.Cylinder
	ground.Name = "SolDeLaPlace"
	local function turned(t: number): CFrame
		return CFrame.Angles(0, math.rad(-t), 0)
	end
	-- Vers chaque rue : le disque s'arrête avant les trottoirs, et la chaussée est plus basse que la place
	local function raccord(t: number)
		local from, to = turned(t) * V(0, TOP, -RADIUS), turned(t) * V(0, SOL.road, -RADIUS - Voirie.PENTE)
		Bloc.mur(model, V(STREET * 2, 1, 4), turned(t) * CF(0, TOP - 0.5, 2 - RADIUS), Enum.Material.Slate)
		Bloc.mur(model, V(LANE * 2 + 0.8, 1, (to - from).Magnitude + 0.1), CFrame.lookAt((from + to) / 2, to) * CF(0, -0.5, 0), Enum.Material.Slate)
	end
	for i = 0, 7 do
		Bloc.moule(model, "place:coeur", turned(i * 45), coeur, { ombre = false })
	end
	local shop = Place.direction(MAP.vehicleShop)
	for i = 0, 3 do
		Bloc.moule(model, "place:voie", turned(i * 90), voie, { ombre = false })
		raccord(i * 90)
		if shop > i * 90 and shop < i * 90 + 90 then
			-- La route du magasin coupe ce quartier en deux
			Bloc.moule(model, "place:voie", turned(shop), voie, { ombre = false })
			raccord(shop)
			Bloc.moule(model, "place:quartier:45", turned(i * 90), quartier(45), { ombre = false })
			Bloc.moule(model, "place:quartier:45", turned(shop), quartier(45), { ombre = false })
		else
			Bloc.moule(model, "place:quartier:90", turned(i * 90), quartier(90), { ombre = false })
		end
	end
end

return Place
