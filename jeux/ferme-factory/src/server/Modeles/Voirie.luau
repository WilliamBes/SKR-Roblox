-- Voirie : tout ce qui couvre le sol et borde les routes. Chaussées marquées, trottoirs dallés et leurs bordures de
-- pierre, angles arrondis, passages piétons, chemins de terre, cours, dalles, lampadaires et bornes.
-- Chaque morceau est un moule (voir shared/Moule) répété et un peu étiré pour tomber juste ; un sol invisible, très
-- simple, porte le joueur et les véhicules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Moule = require(ReplicatedStorage.Shared.Moule)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Voirie = {}

local C = Palette.couleurs
local SOL = Config.Ground
local SLATE = Enum.Material.Slate
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre

local GOUDRON = C.goudron
local ROUE = clair(C.goudron, 0.07) -- traces polies par les roues
local BORD = sombre(C.goudron, 0.12) -- goudron sale, le long des caniveaux
local RUSTINE = sombre(C.goudron, 0.2)
local BLANC = clair(C.creme, 0.2)
local JAUNE = C.jaune
local JOINT = sombre(C.pierre, 0.34)
local PAVE = { C.pierre, clair(C.pierre, 0.1), sombre(C.pierre, 0.07), clair(C.pierre, 0.18), C.pierre:Lerp(C.creme, 0.35) }
local BORDURE = { clair(C.pierre, 0.24), clair(C.pierre, 0.12), clair(C.pierre, 0.32) }
local CANIVEAU = { sombre(C.pierre, 0.2), sombre(C.pierre, 0.28), sombre(C.pierre, 0.13) }
local HERBES = { sombre(C.herbe, 0.12), C.feuille, sombre(C.herbe, 0.04) }

Voirie.LONGUEUR = 24 -- longueur d'un module de route ou de trottoir, avant étirement

local UP = Vector3.yAxis

-- Rectangle plat vu du dessus, à la hauteur y
local function plat(couche: any, x0: number, x1: number, z0: number, z1: number, y: number, color: Color3)
	couche:face({ V(x0, y, z0), V(x1, y, z0), V(x1, y, z1), V(x0, y, z1) }, UP, color)
end

local function choix<T>(list: { T }, i: number): T
	return list[i % #list + 1]
end

-- Repère au sol entre deux points : -Z vers to
local function entre(from: Vector3, to: Vector3): (CFrame, number)
	local along = to - from
	return CFrame.lookAt((from + to) / 2, (from + to) / 2 + along), along.Magnitude
end

-- Répète un moule de longueur unit de from à to, étiré pour tomber juste. poser(cf, étirement, numéro)
local function repeter(from: Vector3, to: Vector3, unit: number, poser: (CFrame, Vector3, number) -> ())
	local cf, length = entre(from, to)
	if length < 0.05 then
		return
	end
	local n = math.max(1, math.round(length / unit))
	local piece = length / n
	for i = 1, n do
		poser(cf * CF(0, 0, -length / 2 + (i - 0.5) * piece), V(1, 1, piece / unit), i)
	end
end

----------------------------------------------------------------------------------------------------
-- Chaussée

-- Moule d'une chaussée à double sens, large de width : traces de roues, lignes de rive, pointillés
local function chaussee(width: number, variant: number): (any) -> ()
	return function(m)
		local half, L = width / 2, Voirie.LONGUEUR
		local lane = half / 2
		local track = math.min(1.55, half * 0.2)
		local random = Random.new(variant * 7 + 11)
		-- Colonnes, du milieu vers le bord : x, couleur ; deux fois le même x : couleur qui change net
		local columns: { { any } } = {
			{ 0, "axe" },
			{ 0.24, "axe" },
			{ 0.24, GOUDRON },
			{ lane - track - 0.75, GOUDRON },
			{ lane - track, ROUE },
			{ lane, GOUDRON },
			{ lane + track, ROUE },
			{ half - 0.98, GOUDRON },
			{ half - 0.98, BLANC },
			{ half - 0.63, BLANC },
			{ half - 0.63, GOUDRON },
			{ half, BORD },
		}
		local rows = { { 0, false }, { 3, false }, { 3, true }, { 9, true }, { 9, false }, { 15, false }, { 15, true }, { 21, true }, { 21, false }, { L, false } }
		for _, side in { -1, 1 } do
			local grid = {}
			for r, row in rows do
				local line = {}
				-- Le même mélange aux deux bouts : les modules se suivent sans couture
				local wear = if r == 1 or r == #rows then 0 else (random:NextNumber() - 0.5) * 0.05
				for c, column in columns do
					local color = column[2]
					if color == "axe" then
						color = if row[2] then JAUNE else GOUDRON
					elseif color == ROUE or color == GOUDRON then
						color = if wear > 0 then clair(color, wear) else sombre(color, -wear)
					end
					line[c] = { V(side * column[1], SOL.road, row[1] - L / 2), color }
				end
				grid[r] = line
			end
			m.lisse:nappe(grid, CFrame.identity)
		end
		-- Rustines et fissures, à peine au-dessus
		for i = 1, if width > 12 then 2 else 1 do
			local x, z = random:NextNumber(1.6, half - 2.6) * (if i % 2 == 0 then 1 else -1), random:NextNumber(-L / 2 + 3, L / 2 - 3)
			local w, d = random:NextNumber(0.7, 1.4), random:NextNumber(0.9, 2)
			local color = if (i + variant) % 2 == 0 then RUSTINE else clair(GOUDRON, 0.05)
			m.lisse:face({ V(x - w, SOL.road + 0.012, z - d), V(x + w * 0.9, SOL.road + 0.012, z - d * 0.9), V(x + w, SOL.road + 0.012, z + d), V(x - w * 0.95, SOL.road + 0.012, z + d * 0.95) }, UP, color)
		end
		local z = random:NextNumber(-6, 2)
		local x = random:NextNumber(-half + 2, half - 2)
		for _ = 1, 3 do
			local nx, nz = x + random:NextNumber(-0.8, 0.8), z + random:NextNumber(1, 2)
			m.lisse:face({ V(x - 0.05, SOL.road + 0.014, z), V(x + 0.05, SOL.road + 0.014, z), V(nx + 0.05, SOL.road + 0.014, nz), V(nx - 0.05, SOL.road + 0.014, nz) }, UP, RUSTINE)
			x, z = nx, nz
		end
	end
end

-- Route entre deux points, large de width sans ses caniveaux. gutters : largeur des caniveaux, portés par les trottoirs,
-- que le sol invisible couvre aussi
function Voirie.route(parent: Instance, from: Vector3, to: Vector3, width: number, gutters: number?)
	local cf, length = entre(from, to)
	if length < 0.05 then
		return
	end
	Bloc.mur(parent, V(width + (gutters or 0) * 2, 1, length), cf * CF(0, SOL.road - 0.5, 0))
	repeter(from, to, Voirie.LONGUEUR, function(at, stretch, i)
		local variant = i % 2 + 1
		Bloc.moule(parent, `route:{width}:{variant}`, at, chaussee(width, variant), { etire = stretch, ombre = false })
	end)
end

-- Goudron nu entre deux points : carrefour, entrée
function Voirie.carrefour(parent: Instance, from: Vector3, to: Vector3, width: number)
	local cf, length = entre(from, to)
	local part = Bloc.part(parent, V(width, 1, length), cf * CF(0, SOL.road - 0.5, 0), GOUDRON)
	part.CastShadow = false
	part.Name = "Goudron"
end

-- Passage piéton en travers d'une route qui va de from à to
local PASSAGE = { 16, 6 }
function Voirie.passage(parent: Instance, from: Vector3, to: Vector3, width: number, gutters: number?)
	local cf, length = entre(from, to)
	Bloc.mur(parent, V(width + (gutters or 0) * 2, 1, length), cf * CF(0, SOL.road - 0.5, 0))
	Bloc.moule(parent, "passage", cf, function(m)
		local half, depth = PASSAGE[1] / 2, PASSAGE[2] / 2
		local rows = { {}, {}, {}, {} }
		local random = Random.new(5)
		local function column(x: number, color: Color3)
			for r, z in { -depth, -depth + 0.7, depth - 0.7, depth } do
				local worn = if r == 2 or r == 3 then color else GOUDRON
				rows[r][#rows[r] + 1] = { V(x, SOL.road, z), worn }
			end
		end
		column(-half, BORD)
		for i = 0, 7 do
			local x = -half + 1.15 + i * 1.82
			local white = BLANC:Lerp(GOUDRON, random:NextNumber(0, 0.14))
			column(x, GOUDRON)
			column(x, white)
			column(x + 0.96, white)
			column(x + 0.96, GOUDRON)
		end
		column(half, BORD)
		-- Bandes nettes en long : les rangées des bouts sont doublées
		m.lisse:nappe({ rows[1], rows[1] }, CFrame.identity)
		local first, last = {}, {}
		for i, p in rows[2] do
			first[i], last[i] = { V(p[1].X, SOL.road, -depth + 0.7), GOUDRON }, { V(p[1].X, SOL.road, depth - 0.7), GOUDRON }
		end
		m.lisse:nappe({ rows[1], first }, CFrame.identity)
		m.lisse:nappe({ rows[2], rows[3] }, CFrame.identity)
		m.lisse:nappe({ last, rows[4] }, CFrame.identity)
	end, { etire = V(width / PASSAGE[1], 1, length / PASSAGE[2]), ombre = false })
end

----------------------------------------------------------------------------------------------------
-- Trottoirs

local CURB, GUTTER, EDGE = 0.75, 1, 0.42
Voirie.CANIVEAU = GUTTER
-- Longueur de la pente entre la place et la chaussée d'une rue, plus basse
Voirie.PENTE = 2.4

-- Moule d'un trottoir le long de Z : caniveau pour x < 0, bordure de pierre, dalles, liseré du côté de l'herbe
local function trottoir(width: number, gutter: boolean): (any) -> ()
	return function(m)
		local L = Voirie.LONGUEUR
		local z0 = -L / 2
		if gutter then
			plat(m.pierre, -GUTTER, 0, z0, -z0, SOL.road, JOINT)
			local n = 16
			for i = 0, n - 1 do
				for row = 0, 1 do
					local a = z0 + (i + row * 0.5) * L / n
					local b = math.min(a + L / n - 0.1, -z0)
					plat(m.pierre, -GUTTER + 0.04 + row * 0.5, -GUTTER + 0.48 + row * 0.5, a + 0.03, b, SOL.road + 0.018, choix(CANIVEAU, i * 2 + row))
				end
			end
		end
		-- Bordure : huit blocs taillés, à l'arête cassée du côté de la route
		local top, bevel = SOL.curb, 0.13
		local dark = JOINT
		m.pierre:face({ V(0.03, 0.1, z0), V(0.03, top - 0.05, z0), V(0.03, top - 0.05, -z0), V(0.03, 0.1, -z0) }, V(-1, 0, 0), dark)
		plat(m.pierre, 0.03, CURB, z0, -z0, top - 0.035, dark)
		for i = 0, 7 do
			local a, b = z0 + i * L / 8 + 0.045, z0 + (i + 1) * L / 8 - 0.045
			local tint = choix(BORDURE, i * 5 + 1)
			m.pierre:face({ V(0, 0.1, a), V(0, top - bevel, a), V(0, top - bevel, b), V(0, 0.1, b) }, V(-1, 0, 0), sombre(tint, 0.12))
			m.pierre:face({ V(0, top - bevel, a), V(bevel, top, a), V(bevel, top, b), V(0, top - bevel, b) }, V(-1, 1, 0), clair(tint, 0.1))
			plat(m.pierre, bevel, CURB - 0.04, a, b, top, tint)
		end
		m.pierre:face({ V(CURB, SOL.walk - 0.03, z0), V(CURB, top - 0.03, z0), V(CURB, top - 0.03, -z0), V(CURB, SOL.walk - 0.03, -z0) }, V(1, 0, 0), dark)
		-- Dalles en quinconce, chacune sa nuance
		local from, to = CURB, width - EDGE
		plat(m.pierre, from, width, z0, -z0, SOL.walk - 0.02, JOINT)
		local columns = math.max(1, math.round((to - from) / 2.4))
		local size = (to - from) / columns
		local rows = 8
		for c = 0, columns - 1 do
			for r = 0, rows - 1 do
				local a = z0 + (r + (c % 2) * 0.5) * L / rows
				local b = a + L / rows
				local tint = choix(PAVE, r * 3 + c * 2 + (r // 3))
				local function dalle(z1: number, z2: number)
					plat(m.pierre, from + c * size + 0.05, from + (c + 1) * size - 0.05, z1 + 0.05, z2 - 0.05, SOL.walk, tint)
				end
				if b > -z0 + 0.01 then
					-- La dernière dalle d'une rangée décalée passe d'un module au suivant : deux moitiés de même teinte
					dalle(a, -z0 + 0.05)
					dalle(z0 - 0.05, z0 + (b + z0))
				else
					dalle(a, b)
				end
			end
		end
		-- Liseré côté herbe
		for i = 0, 7 do
			local a, b = z0 + i * L / 8 + 0.03, z0 + (i + 1) * L / 8 - 0.03
			plat(m.pierre, width - EDGE + 0.03, width, a, b, SOL.walk + 0.02, choix(BORDURE, i * 3))
		end
		m.pierre:face({ V(width, 0, z0), V(width, SOL.walk + 0.02, z0), V(width, SOL.walk + 0.02, -z0), V(width, 0, -z0) }, V(1, 0, 0), sombre(C.pierre, 0.18))
	end
end

-- Trottoir de from à to, le long d'une route. from et to sont au ras de la chaussée ; out : direction qui s'en éloigne.
-- gutter : avec un caniveau d'un stud, pris sur la chaussée
function Voirie.trottoir(parent: Instance, from: Vector3, to: Vector3, out: Vector3, width: number, gutter: boolean?)
	local cf, length = entre(from, to)
	if length < 0.05 then
		return
	end
	if cf.RightVector:Dot(out) < 0 then
		from, to = to, from
		cf = entre(from, to)
	end
	Bloc.mur(parent, V(width, 1, length), cf * CF(width / 2, SOL.walk - 0.5, 0), SLATE)
	local kind = if gutter then "caniveau" else "sec"
	repeter(from, to, Voirie.LONGUEUR, function(at, stretch)
		Bloc.moule(parent, `trottoir:{width}:{kind}`, at, trottoir(width, gutter == true), { etire = stretch, ombre = false })
	end)
end

-- Bordure seule, sans trottoir (route du garage)
local BORDURE_LONGUEUR = 12
function Voirie.bordure(parent: Instance, from: Vector3, to: Vector3, out: Vector3)
	local cf, length = entre(from, to)
	if length < 0.05 then
		return
	end
	if cf.RightVector:Dot(out) < 0 then
		from, to = to, from
		cf = entre(from, to)
	end
	Bloc.mur(parent, V(CURB, 1, length), cf * CF(CURB / 2, SOL.curb - 0.5, 0), SLATE)
	repeter(from, to, BORDURE_LONGUEUR, function(at, stretch)
		Bloc.moule(parent, "bordure", at, function(m)
			local profil = { Vector2.new(0, 0), Vector2.new(CURB, 0), Vector2.new(CURB, SOL.curb - 0.1), Vector2.new(CURB - 0.1, SOL.curb), Vector2.new(0.13, SOL.curb), Vector2.new(0, SOL.curb - 0.13) }
			for i = 0, 3 do
				local z = -BORDURE_LONGUEUR / 2 + (i + 0.5) * BORDURE_LONGUEUR / 4
				m.pierre:contour(profil, BORDURE_LONGUEUR / 4 - 0.09, CF(0, 0, z), choix(BORDURE, i * 5 + 1), { force = 0.5 })
			end
			plat(m.pierre, 0.04, CURB - 0.04, -BORDURE_LONGUEUR / 2, BORDURE_LONGUEUR / 2, SOL.curb - 0.08, JOINT)
		end, { etire = stretch, ombre = false })
	end)
end

-- Angle arrondi : quart de disque dallé et sa bordure. centre : au sol ; a et b : les deux directions qu'il touche
function Voirie.coin(parent: Instance, centre: Vector3, a: Vector3, b: Vector3, radius: number)
	-- Repère direct : X le long d'une des deux directions, -Z le long de l'autre
	local x, z = a, b
	if x:Cross(z).Y < 0 then
		x, z = z, x
	end
	local cf = CFrame.fromMatrix(centre, x, UP, x:Cross(UP))
	Bloc.moule(parent, `coin:{radius}`, cf, function(m)
		local steps = 6
		local top, bevel = SOL.curb, 0.13
		local function at(r: number, y: number, i: number): Vector3
			local angle = math.rad(90 * i / steps)
			return V(math.cos(angle) * r, y, -math.sin(angle) * r)
		end
		for i = 0, steps - 1 do
			local tint = choix(BORDURE, i * 5 + 1)
			local middle = at(1, 0, i + 0.5)
			m.pierre:face({ at(radius, 0, i), at(radius, top - bevel, i), at(radius, top - bevel, i + 1), at(radius, 0, i + 1) }, middle, sombre(tint, 0.12))
			m.pierre:face({ at(radius, top - bevel, i), at(radius - bevel, top, i), at(radius - bevel, top, i + 1), at(radius, top - bevel, i + 1) }, middle + UP, clair(tint, 0.1))
			m.pierre:face({ at(radius - bevel, top, i + 0.02), at(radius - CURB, top, i + 0.02), at(radius - CURB, top, i + 0.98), at(radius - bevel, top, i + 0.98) }, UP, tint)
			-- Dalles en éventail
			local rings = if radius > 5 then { radius - CURB - 0.05, (radius - CURB) * 0.52 } else { radius - CURB - 0.05 }
			for k, outer in rings do
				local inner = if rings[k + 1] then rings[k + 1] + 0.1 else 0
				local tone = choix(PAVE, i * 3 + k * 2)
				if inner > 0 then
					m.pierre:face({ at(outer, SOL.walk, i + 0.03), at(inner, SOL.walk, i + 0.03), at(inner, SOL.walk, i + 0.97), at(outer, SOL.walk, i + 0.97) }, UP, tone)
				else
					m.pierre:face({ at(outer, SOL.walk, i + 0.03), V(0, SOL.walk, 0), at(outer, SOL.walk, i + 0.97) }, UP, tone)
				end
			end
			m.pierre:face({ at(radius - 0.02, SOL.walk - 0.02, i), V(0, SOL.walk - 0.02, 0), at(radius - 0.02, SOL.walk - 0.02, i + 1) }, UP, JOINT)
		end
	end, { solide = { "pierre" }, ombre = false })
end

----------------------------------------------------------------------------------------------------
-- Virages de la boucle : parts de cercle identiques

local PART = 15 -- angle d'une part, en degrés

-- Une part de virage : route, trottoir du dedans ou du dehors. inner, outer : rayons de la chaussée
local function part(kind: string, inner: number, outer: number, walk: number): (any) -> ()
	return function(m)
		local function at(r: number, y: number, t: number): Vector3
			local angle = math.rad(PART * t)
			return V(math.cos(angle) * r, y, -math.sin(angle) * r)
		end
		if kind == "route" then
			local middle, half = (inner + outer) / 2, (outer - inner) / 2 - GUTTER
			local lane, track = half / 2, math.min(1.55, half * 0.2)
			local columns: { { any } } = { { -half, BORD }, { -half + 0.63, GOUDRON }, { -half + 0.63, BLANC }, { -half + 0.98, BLANC }, { -half + 0.98, GOUDRON }, { -lane - track, ROUE }, { -lane, GOUDRON }, { -lane + track, ROUE }, { -0.24, GOUDRON }, { -0.24, "axe" }, { 0.24, "axe" }, { 0.24, GOUDRON }, { lane - track, ROUE }, { lane, GOUDRON }, { lane + track, ROUE }, { half - 0.98, GOUDRON }, { half - 0.98, BLANC }, { half - 0.63, BLANC }, { half - 0.63, GOUDRON }, { half, BORD } }
			local grid = {}
			for r, row in { { 0, true }, { 0.25, true }, { 0.25, false }, { 0.75, false }, { 0.75, true }, { 1, true } } do
				grid[r] = {}
				for c, column in columns do
					local color = if column[2] == "axe" then (if row[2] then JAUNE else GOUDRON) else column[2]
					grid[r][c] = { at(middle + column[1], SOL.road, row[1]), color }
				end
			end
			m.lisse:nappe(grid, CFrame.identity)
			-- Le dessous donne son épaisseur au sol qui porte le joueur
			m.lisse:face({ at(inner, 0, 0), at(outer, 0, 0), at(outer, 0, 1), at(inner, 0, 1) }, -UP, GOUDRON)
			return
		end
		-- Trottoir : la bordure est du côté de la chaussée
		local edge, back, sign = inner, inner - walk, -1
		if kind == "dehors" then
			edge, back, sign = outer, outer + walk, 1
		end
		local top, bevel = SOL.curb, 0.13
		local steps = if kind == "dehors" then 3 else 2
		for i = 0, steps - 1 do
			local a, b = i / steps, (i + 1) / steps
			local tint = choix(BORDURE, i * 5 + 1)
			local facing = at(1, 0, (a + b) / 2) * -sign
			local gap = 0.02 / steps
			m.pierre:face({ at(edge - sign * GUTTER, SOL.road, a), at(edge, SOL.road, a), at(edge, SOL.road, b), at(edge - sign * GUTTER, SOL.road, b) }, UP, choix(CANIVEAU, i))
			m.pierre:face({ at(edge, 0, a), at(edge, top - bevel, a), at(edge, top - bevel, b), at(edge, 0, b) }, facing, sombre(tint, 0.12))
			m.pierre:face({ at(edge, top - bevel, a), at(edge + sign * bevel, top, a), at(edge + sign * bevel, top, b), at(edge, top - bevel, b) }, facing + UP, clair(tint, 0.1))
			m.pierre:face({ at(edge + sign * bevel, top, a + gap), at(edge + sign * CURB, top, a + gap), at(edge + sign * CURB, top, b - gap), at(edge + sign * bevel, top, b - gap) }, UP, tint)
			local near, far = edge + sign * CURB, back - sign * EDGE
			m.pierre:face({ at(near, SOL.walk - 0.02, a), at(back, SOL.walk - 0.02, a), at(back, SOL.walk - 0.02, b), at(near, SOL.walk - 0.02, b) }, UP, JOINT)
			for k = 0, 1 do
				local r1, r2 = near + (far - near) * k / 2 + sign * 0.05, near + (far - near) * (k + 1) / 2 - sign * 0.05
				m.pierre:face({ at(r1, SOL.walk, a + gap), at(r2, SOL.walk, a + gap), at(r2, SOL.walk, b - gap), at(r1, SOL.walk, b - gap) }, UP, choix(PAVE, i * 3 + k * 2))
			end
			m.pierre:face({ at(far + sign * 0.03, SOL.walk + 0.02, a), at(back, SOL.walk + 0.02, a), at(back, SOL.walk + 0.02, b), at(far + sign * 0.03, SOL.walk + 0.02, b) }, UP, choix(BORDURE, i * 3))
			m.pierre:face({ at(back, 0, a), at(back, SOL.walk + 0.02, a), at(back, SOL.walk + 0.02, b), at(back, 0, b) }, facing * -1, sombre(C.pierre, 0.18))
		end
	end
end

-- Virage d'un quart de tour, trottoirs compris. centre : celui de l'arc ; a et b : les directions de ses deux bouts
function Voirie.virage(parent: Instance, centre: Vector3, a: Vector3, b: Vector3, inner: number, outer: number, walk: number)
	local x, z = a, b
	if x:Cross(z).Y < 0 then
		x, z = z, x
	end
	local base = CFrame.fromMatrix(centre, x, UP, x:Cross(UP))
	for i = 0, 90 / PART - 1 do
		local cf = base * CFrame.Angles(0, math.rad(i * PART), 0)
		for _, kind in { "route", "dedans", "dehors" } do
			local layer = if kind == "route" then "lisse" else "pierre"
			Bloc.moule(parent, `virage:{kind}`, cf, part(kind, inner, outer, walk), { solide = { layer }, ombre = false })
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Terre

-- Touffe d'herbe : trois brins pointus
local function touffe(couche: any, at: Vector3, size: number, seed: number)
	for i = 0, 2 do
		local angle = seed * 1.7 + i * 2.1
		local lean = V(math.cos(angle), 0, math.sin(angle))
		local side = V(-lean.Z, 0, lean.X) * 0.13 * size
		local tip = at + lean * 0.42 * size + V(0, (0.75 + (i % 2) * 0.35) * size, 0)
		local color = choix(HERBES, seed + i)
		for _, s in { 1, -1 } do
			couche:face({ at - side, at + side, tip }, (lean + V(0, 0.4, 0)) * s, if s > 0 then color else sombre(color, 0.1))
		end
	end
end

-- Pierre plate prise dans la terre, à fleur de sol. y : hauteur du dessus
local function galet(couche: any, at: Vector3, size: number, seed: number)
	local color = choix(PAVE, seed)
	local top, foot = {}, {}
	for k = 0, 5 do
		local angle = k / 6 * math.pi * 2 + seed
		local r = size * (0.86 + ((k * 7 + seed * 3) % 5) * 0.06)
		local way = V(math.cos(angle) * r, 0, math.sin(angle) * r * 0.78)
		top[k + 1], foot[k + 1] = at + way * 0.86, at + way * 1.06 - V(0, 0.1, 0)
	end
	couche:face(top, UP, color)
	for k = 1, 6 do
		local j = k % 6 + 1
		couche:face({ foot[k], foot[j], top[j], top[k] }, top[k] + top[j] - at * 2 + V(0, 0.2, 0), sombre(color, 0.22))
	end
end

-- Moule d'un chemin de terre le long de Z : bords irréguliers mangés par l'herbe, deux ornières (quatre si large) marquées
-- par les pneus, herbe au milieu, cailloux et pierres plates
local function chemin(width: number, length: number, variant: number): (any) -> ()
	return function(m)
		local random = Random.new(variant * 31 + math.floor(width))
		local half = width / 2
		local earth, rut = C.chemin, sombre(C.chemin, 0.16)
		local border = C.chemin:Lerp(sombre(C.herbe, 0.25), 0.38)
		local middle = C.chemin:Lerp(C.herbe, if width > 5 then 0.3 else 0)
		-- Colonnes : part de la demi-largeur, hauteur, couleur
		local columns: { { any } }
		if width > 12 then
			columns = { { -1, 0, border }, { -0.86, 0.12, earth }, { -0.68, 0.09, rut }, { -0.5, 0.13, earth }, { -0.27, 0.09, rut }, { -0.1, 0.14, earth }, { 0, 0.15, middle }, { 0.1, 0.14, earth }, { 0.27, 0.09, rut }, { 0.5, 0.13, earth }, { 0.68, 0.09, rut }, { 0.86, 0.12, earth }, { 1, 0, border } }
		elseif width > 5 then
			columns = { { -1, 0, border }, { -0.78, 0.13, earth }, { -0.52, 0.09, rut }, { -0.3, 0.13, earth }, { 0, 0.16, middle }, { 0.3, 0.13, earth }, { 0.52, 0.09, rut }, { 0.78, 0.13, earth }, { 1, 0, border } }
		else
			columns = { { -1, 0, border }, { -0.6, 0.11, earth }, { 0, 0.09, rut }, { 0.6, 0.11, earth }, { 1, 0, border } }
		end
		local rows = math.max(4, math.round(length / 1.9))
		local grid = {}
		local drift = 0
		for r = 0, rows do
			local z = -length / 2 + r * length / rows
			local ends = r == 0 or r == rows
			local line = {}
			drift = if ends then 0 else random:NextNumber(-0.22, 0.22)
			for c, column in columns do
				local rim = c == 1 or c == #columns
				local x = column[1] * half + (if rim then 0 else drift)
				if rim then
					x += math.sign(column[1]) * (0.35 + (if ends then 0.1 else random:NextNumber(-0.35, 0.55)))
				end
				local color = column[3]
				if not ends then
					local shade = random:NextNumber(-0.06, 0.06)
					color = if shade > 0 then clair(color, shade) else sombre(color, -shade)
				end
				line[c] = { V(x, column[2] + (if rim then 0.02 else 0), z), color }
			end
			grid[r + 1] = line
		end
		m.lisse:nappe(grid, CFrame.identity)
		-- Traces de pneus au fond des ornières, par endroits
		local tread = sombre(C.chemin, 0.27)
		for c, column in columns do
			if width > 5 and column[3] == rut then
				for r = 1, rows do
					local a, b = grid[r][c][1], grid[r + 1][c][1]
					for i = 0, 1 do
						if random:NextNumber() < 0.8 then
							local at = a:Lerp(b, (i + 0.5) / 2) + V(0, 0.035, 0)
							for _, s in { -1, 1 } do
								local out = V(s * 0.42, 0.012, 0)
								m.lisse:face({ at + V(0, 0, -0.1), at + V(0, 0, 0.1), at + out + V(0, 0, 0.36), at + out + V(0, 0, 0.17) }, Vector3.yAxis, tread)
							end
						end
					end
				end
			end
		end
		-- L'herbe avance sur les bords en petites langues pointues
		for _, c in { 1, #columns } do
			local inward = if c == 1 then 1 else -1
			for r = 1, rows do
				local a, b = grid[r][c][1], grid[r + 1][c][1]
				for i = 0, 2 do
					local from, to = a:Lerp(b, i / 3), a:Lerp(b, (i + 1) / 3)
					local tip = (from + to) / 2 + V(inward * random:NextNumber(0.3, 0.75), 0.06, random:NextNumber(-0.15, 0.15))
					local back = V(-inward * 0.12, 0.015, 0)
					m.lisse:face({ from + back, to + back, tip }, Vector3.yAxis, choix(HERBES, r + i))
				end
			end
		end
		for i = 1, if width > 5 then 5 else 3 do
			local x = (random:NextNumber() - 0.5) * width * 0.78
			galet(m.lisse, V(x, 0.155, random:NextNumber(-length / 2 + 0.8, length / 2 - 0.8)), random:NextNumber(0.2, 0.46), i + variant)
		end
		-- Cailloux et touffes le long des bords
		for i = 1, math.round(length / 3) do
			local side = if i % 2 == 0 then 1 else -1
			local z = -length / 2 + (i - 0.5) * length / math.round(length / 3) + random:NextNumber(-0.6, 0.6)
			local x = side * (half + random:NextNumber(-0.15, 0.5))
			if i % 3 == 1 then
				local size = random:NextNumber(0.35, 0.8)
				m.lisse:boule(V(size, size * 0.6, size * 0.8), CF(x, 0.1, z) * CFrame.Angles(0, i, 0), choix(PAVE, i), "rocher", { graine = variant * 5 + i, finesse = 0 })
			else
				touffe(m.lisse, V(x, 0.05, z), random:NextNumber(0.8, 1.35), variant * 3 + i)
			end
		end
		if width > 5 then
			for i = 1, 2 do
				touffe(m.lisse, V(random:NextNumber(-0.3, 0.3), 0.14, random:NextNumber(-length / 2 + 1, length / 2 - 1)), 0.6, i + variant)
			end
		end
	end
end

local CHEMIN = 14
-- Chemin de terre entre deux points : deux dessins s'y suivent en alternance
function Voirie.chemin(parent: Instance, from: Vector3, to: Vector3, width: number)
	local cf, length = entre(from, to)
	if length < 0.05 then
		return
	end
	Bloc.mur(parent, V(width, 1, length), cf * CF(0, SOL.path - 0.5, 0), Enum.Material.Ground)
	repeter(from, to, CHEMIN, function(at, stretch, i)
		local variant = i % 2 + 1
		Bloc.moule(parent, `chemin:{width}:{variant}`, at, chemin(width, CHEMIN, variant), { etire = stretch, ombre = false })
	end)
end

-- Bout arrondi d'un petit chemin de terre, ou coin entre deux. at : au sol, au bout de son axe
function Voirie.bout(parent: Instance, at: Vector3, width: number)
	Bloc.moule(parent, `chemin:bout:{width}`, CF(at), function(m)
		local random = Random.new(9)
		local half, count = width / 2, 12
		local border = C.chemin:Lerp(sombre(C.herbe, 0.25), 0.38)
		local rows: { { any } } = { {}, {}, {} }
		for i = 0, count do
			local a = i / count * math.pi * 2
			local reach = if i % count == 0 then half + 0.35 else half + random:NextNumber(0.1, 0.65)
			rows[1][i + 1] = { V(0, 0.1, 0), sombre(C.chemin, 0.12) }
			rows[2][i + 1] = { V(math.cos(a), 0, math.sin(a)) * half * 0.6 + V(0, 0.115, 0), C.chemin }
			rows[3][i + 1] = { V(math.cos(a), 0, math.sin(a)) * reach + V(0, 0.02, 0), border }
		end
		m.lisse:nappe(rows, CFrame.identity)
		for i = 0, count - 1 do
			local from, to = rows[3][i + 1][1], rows[3][i + 2][1]
			m.lisse:face({ from, to, (from + to) / 2 * 0.72 + V(0, 0.06, 0) }, Vector3.yAxis, choix(HERBES, i))
		end
	end, { ombre = false })
end

-- Cour en terre battue, aux bords irréguliers. cf : au sol, au milieu
local COUR = { 44, 25 }
function Voirie.cour(parent: Instance, cf: CFrame, width: number, depth: number): Part
	local ground = Bloc.mur(parent, V(width - 2, 1, depth - 2), cf * CF(0, SOL.yard - 0.5, 0), Enum.Material.Ground)
	Bloc.moule(parent, "cour", cf, function(m)
		local random = Random.new(77)
		local columns, rows = 14, 8
		local border = C.chemin:Lerp(sombre(C.herbe, 0.2), 0.42)
		local grid = {}
		for r = 0, rows do
			local line = {}
			for c = 0, columns do
				local x, z = (c / columns - 0.5) * COUR[1], (r / rows - 0.5) * COUR[2]
				local rim = c == 0 or r == 0 or c == columns or r == rows
				-- Coins rognés, bords ondulés
				if rim then
					local corner = (c == 0 or c == columns) and (r == 0 or r == rows)
					local pull = if corner then 0.88 else random:NextNumber(0.95, 1.02)
					x, z = x * pull, z * pull
				else
					x += random:NextNumber(-0.7, 0.7)
					z += random:NextNumber(-0.6, 0.6)
				end
				local shade = random:NextNumber(-0.09, 0.07)
				local color = if rim then border elseif shade > 0 then clair(C.chemin, shade) else sombre(C.chemin, -shade)
				line[c + 1] = { V(x, if rim then 0.02 else SOL.yard, z), color }
			end
			grid[r + 1] = line
		end
		m.lisse:nappe(grid, CFrame.identity)
		-- Pierres plates et brins de paille
		for i = 1, 11 do
			galet(m.lisse, V((random:NextNumber() - 0.5) * COUR[1] * 0.86, SOL.yard + 0.02, (random:NextNumber() - 0.5) * COUR[2] * 0.84), random:NextNumber(0.28, 0.62), i)
		end
		for i = 1, 26 do
			local at = V((random:NextNumber() - 0.5) * COUR[1] * 0.9, SOL.yard + 0.03, (random:NextNumber() - 0.5) * COUR[2] * 0.88)
			local along = CFrame.Angles(0, i * 1.3, 0) * V(0.42, 0, 0)
			local across = CFrame.Angles(0, i * 1.3, 0) * V(0, 0, 0.05)
			m.lisse:face({ at - along - across, at - along + across, at + along + across, at + along - across }, Vector3.yAxis, choix({ C.paille, clair(C.paille, 0.15), sombre(C.paille, 0.12) }, i))
		end
		for i = 1, 14 do
			local angle = i / 14 * math.pi * 2
			local x, z = math.cos(angle) * COUR[1] * 0.49, math.sin(angle) * COUR[2] * 0.49
			if i % 3 == 0 then
				m.lisse:boule(V(0.7, 0.45, 0.6), CF(x, 0.1, z) * CFrame.Angles(0, i, 0), choix(PAVE, i), "rocher", { graine = i, finesse = 0 })
			else
				touffe(m.lisse, V(x, 0.05, z), 1.1, i)
			end
		end
	end, { etire = V(width / COUR[1], 1, depth / COUR[2]), ombre = false })
	return ground
end

-- Petit chemin de dalles irrégulières posées dans l'herbe
local DALLES = 7
function Voirie.dalles(parent: Instance, from: Vector3, to: Vector3, width: number)
	local cf, length = entre(from, to)
	Bloc.mur(parent, V(width, 1, length), cf * CF(0, SOL.path - 0.5, 0), SLATE)
	repeter(from, to, DALLES, function(at, stretch, i)
		local flip = if i % 2 == 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
		Bloc.moule(parent, `dalles:{width}`, at * flip, function(m)
			local random = Random.new(9)
			for row = 0, 2 do
				for side = 0, 1 do
					local cx = (side - 0.5) * width * 0.5
					local cz = -DALLES / 2 + (row + 0.5 + side * 0.16) * DALLES / 3
					local points = {}
					for k = 0, 5 do
						local angle = k / 6 * math.pi * 2 + row
						local r = random:NextNumber(0.86, 1.06)
						table.insert(points, Vector2.new(math.cos(angle) * width * 0.25 * r, math.sin(angle) * DALLES / 6.3 * r))
					end
					m.pierre:contour(points, 0.2, CF(cx, SOL.path - 0.08, cz) * CFrame.Angles(math.rad(-90), 0, 0), choix(PAVE, row * 2 + side), { arete = 0.05, force = 0.6 })
				end
			end
			for k = 1, 4 do
				touffe(m.lisse, V((k % 2 - 0.5) * width * 1.05, 0.05, (k / 4 - 0.6) * DALLES), 0.9, k)
			end
		end, { etire = stretch, ombre = false })
	end)
end

----------------------------------------------------------------------------------------------------
-- Mobilier

-- Lampadaire de fonte à lanterne, avec sa corbeille fleurie. position : au sol ; bras : direction de la lanterne
function Voirie.lampadaire(parent: Instance, position: Vector3, bras: Vector3?): Model
	local model = Bloc.model(parent, "Lampadaire")
	local cf = CFrame.lookAt(position, position + (bras or Vector3.zAxis))
	local iron, light = C.fer, clair(C.fer, 0.12)
	Bloc.mur(model, V(0.9, 9, 0.9), cf * CF(0, 4.5, 0), Enum.Material.Metal)
	local parts = Bloc.moule(model, "lampadaire", cf, function(m)
		-- Socle mouluré, fût cannelé, bague, puis crosse qui porte la lanterne
		m.metal:tour({ { 0.95, 0 }, { 0.95, 0.35 }, { 0.72, 0.5 }, { 0.72, 1 }, { 0.44, 1.4 }, { 0.42, 1.9 }, { 0.52, 2.05 }, { 0.3, 2.4 }, { 0.24, 7.9 }, { 0.4, 8.15 }, { 0.2, 8.5 }, { 0.16, 10.2 }, { 0.3, 10.35 }, { 0, 10.9 } }, CFrame.identity, iron, { pans = 6, force = 0.5, ouvert = true })
		for i = 0, 3 do
			local turn = CFrame.Angles(0, math.rad(45 + i * 90), 0)
			m.metal:pave(V(0.16, 0.9, 0.5), turn * CF(0, 0.55, -0.85), light, { haut = { 1, 0.4 }, uni = true })
		end
		m.metal:tube({ V(0, 8.2, 0), V(0, 9.6, -0.5), V(0, 10.3, -1.7), V(0, 9.9, -2.7), V(0, 9.35, -2.6) }, 0.2, iron, { rayon = 0.8, segments = 2, pans = 5, uni = true, ouvert = true })
		m.metal:tube({ V(0, 8.5, -0.1), V(0, 8.9, -0.9), V(0, 9.75, -1.1) }, 0.13, light, { rayon = 0.5, segments = 2, pans = 4, uni = true, ouvert = true })
		m.metal:tube({ V(0, 8.4, 0.1), V(0, 8.5, 0.8), V(0, 8.2, 1.25) }, 0.14, iron, { rayon = 0.4, segments = 2, pans = 4, uni = true, ouvert = true })
		-- Lanterne à six pans : chapeau, montants, fond
		local lamp = CF(0, 8.2, -2.6)
		m.metal:tour({ { 0.98, 0.72 }, { 0.98, 0.84 }, { 0.5, 1.12 }, { 0.2, 1.2 }, { 0.12, 1.42 }, { 0, 1.5 } }, lamp, iron, { pans = 6, uni = true })
		m.metal:tour({ { 0, -0.72 }, { 0.36, -0.72 }, { 0.52, -0.56 }, { 0.52, -0.48 } }, lamp, iron, { pans = 6, uni = true })
		for i = 0, 5 do
			local angle = math.rad(30 + i * 60)
			local low, high = V(math.cos(angle) * 0.52, -0.5, math.sin(angle) * 0.52), V(math.cos(angle) * 0.86, 0.74, math.sin(angle) * 0.86)
			m.metal:tube({ lamp * low, lamp * high }, 0.1, iron, { pans = 3, uni = true, ouvert = true })
		end
		m.lumiere:tour({ { 0.44, -0.46 }, { 0.76, 0.7 } }, lamp, C.lampe, { pans = 6, uni = true })
		-- Corbeille de fleurs à l'arrière
		local basket = CF(0, 7.35, 1.25)
		m.metal:tube({ basket * V(0, 0.95, 0), basket * V(0, 0.2, 0) }, 0.06, iron, { pans = 4, uni = true })
		m.lisse:boule(V(1.25, 0.95, 1.25), basket * CF(0, -0.05, 0), C.feuille, "feuillage", { graine = 3, finesse = 0 })
		for i = 0, 6 do
			local angle = i * 2.4
			local petal = choix({ C.rose, C.jaune, C.creme, C.violet }, i)
			m.lisse:losange(V(0.4, 0.36, 0.4), basket * CF(math.cos(angle) * 0.52, 0.18 - (i % 3) * 0.2, math.sin(angle) * 0.52), petal, { uni = true })
		end
	end, { fondre = { "metal" } })
	local lamp = parts.lumiere
	if lamp then
		lamp:AddTag("Lampe")
	end
	return model
end

-- Borne basse en pierre et fonte, à la tête lumineuse
function Voirie.borne(parent: Instance, position: Vector3)
	local parts = Bloc.moule(parent, "borne", CF(position), function(m)
		m.pierre:tour({ { 0.5, 0 }, { 0.5, 0.3 }, { 0.4, 0.42 } }, CFrame.identity, clair(C.pierre, 0.1), { pans = 8 })
		m.metal:tour({ { 0.3, 0.4 }, { 0.22, 0.6 }, { 0.2, 1.7 }, { 0.32, 1.8 }, { 0.32, 1.92 } }, CFrame.identity, C.fer, { pans = 8, uni = true })
		m.lumiere:tour({ { 0.27, 1.92 }, { 0.27, 2.36 } }, CFrame.identity, C.lampe, { pans = 8, uni = true })
		m.metal:tour({ { 0.36, 2.36 }, { 0.42, 2.46 }, { 0.2, 2.68 }, { 0, 2.74 } }, CFrame.identity, C.fer, { pans = 8, uni = true })
	end, { ombre = false, fondre = { "metal", "pierre" } })
	if parts.lumiere then
		parts.lumiere:AddTag("Lampe")
	end
end

-- Avaloir de fonte au ras du caniveau. cf : au sol, au milieu, la bordure vers +X
function Voirie.grille(parent: Instance, cf: CFrame)
	Bloc.moule(parent, "grille", cf, function(m)
		plat(m.metal, -0.95, -0.05, -1.3, 1.3, SOL.road + 0.03, C.fer)
		for i = -4, 4 do
			plat(m.metal, -0.82, -0.18, i * 0.27 - 0.07, i * 0.27 + 0.07, SOL.road + 0.045, sombre(C.fer, 0.55))
		end
	end, { ombre = false })
end

-- Plaque d'égout ronde, au motif en étoile
function Voirie.plaque(parent: Instance, position: Vector3)
	Bloc.moule(parent, "plaque", CF(position), function(m)
		m.metal:tour({ { 1.3, SOL.road + 0.02 }, { 1.2, SOL.road + 0.045, sombre(C.fer, 0.25) }, { 1.02, SOL.road + 0.045 }, { 0, SOL.road + 0.045 } }, CFrame.identity, C.fer, { pans = 14, uni = true, ouvert = true })
		for i = 0, 7 do
			local cf = CFrame.Angles(0, math.rad(i * 45), 0)
			m.metal:face({ cf * V(-0.06, SOL.road + 0.055, -0.3), cf * V(0.06, SOL.road + 0.055, -0.3), cf * V(0.11, SOL.road + 0.055, -0.92), cf * V(-0.11, SOL.road + 0.055, -0.92) }, UP, clair(C.fer, 0.18))
		end
	end, { ombre = false })
end

----------------------------------------------------------------------------------------------------
-- Herbe

-- Pelouse nuancée, moulée en blanc et teintée à la pose : une seule forme couvre toute la carte. Ses bords ont partout la
-- même valeur, deux pelouses se suivent donc sans couture. cf : au sol, au milieu. Elle ne porte personne.
-- trous : rectangles { x0, x1, z0, z1 } laissés ouverts, leur bord à la même valeur que celui de la pelouse
local PELOUSE = { 240, 320 }
Voirie.LISIERE = 0.93

-- Lignes de la grille le long d'un côté : régulières, et passant par les bords des trous
local function lignes(size: number, count: number, bounds: { number }): { number }
	local list = {}
	for i = 0, count do
		list[i + 1] = (i / count - 0.5) * size
	end
	local held: { [number]: boolean } = {}
	for _, bound in bounds do
		local best, gap = 0, size / count * 0.4
		for i = 2, count do
			if math.abs(list[i] - bound) < gap and not held[i] then
				best, gap = i, math.abs(list[i] - bound)
			end
		end
		if best > 0 then
			list[best], held[best] = bound, true
		else
			table.insert(list, bound)
		end
	end
	table.sort(list)
	return list
end

function Voirie.pelouse(parent: Instance, cf: CFrame, width: number, depth: number, color: Color3, trous: { { number } }?)
	local holes: { { number } } = trous or {}
	Bloc.moule(parent, if trous then "pelouse:trous" else "pelouse", cf, function(m)
		local random = Random.new(12)
		local besideX, besideZ = {}, {}
		for _, hole in holes do
			table.insert(besideX, hole[1])
			table.insert(besideX, hole[2])
			table.insert(besideZ, hole[3])
			table.insert(besideZ, hole[4])
		end
		local xs, zs = lignes(PELOUSE[1], 20, besideX), lignes(PELOUSE[2], 26, besideZ)
		-- (x, z) est-il dans un trou ? strict : ses bords n'en sont pas
		local function open(x: number, z: number, strict: boolean): boolean
			local room = if strict then -0.01 else 0.01
			for _, hole in holes do
				if x > hole[1] - room and x < hole[2] + room and z > hole[3] - room and z < hole[4] + room then
					return true
				end
			end
			return false
		end
		local grid = {}
		for r, z0 in zs do
			local line = {}
			for c, x0 in xs do
				local x, z, tone = x0, z0, Voirie.LISIERE
				if c > 1 and r > 1 and c < #xs and r < #zs and not open(x0, z0, false) then
					-- Grandes taches douces, puis un grain plus fin
					tone += math.sin(x * 0.055 + 1.3) * math.cos(z * 0.043 - 0.7) * 0.035 + random:NextNumber(-0.055, 0.055)
					x += random:NextNumber(-0.3, 0.3) * math.min(xs[c + 1] - x0, x0 - xs[c - 1])
					z += random:NextNumber(-0.3, 0.3) * math.min(zs[r + 1] - z0, z0 - zs[r - 1])
				end
				tone = math.min(tone, 1)
				line[c] = { V(x, 0, z), Color3.new(tone, tone, tone * 0.98) }
			end
			grid[r] = line
		end
		-- D'un seul tenant, sauf les rangs où s'ouvre un trou
		local from = 1
		for r = 1, #zs - 1 do
			local z = (zs[r] + zs[r + 1]) / 2
			local start, cut = 1, false
			for c = 1, #xs - 1 do
				if open((xs[c] + xs[c + 1]) / 2, z, true) then
					if not cut and r > from then
						m.lisse:nappe({ table.unpack(grid, from, r) }, CFrame.identity)
					end
					if c > start then
						m.lisse:nappe({ { table.unpack(grid[r], start, c) }, { table.unpack(grid[r + 1], start, c) } }, CFrame.identity)
					end
					cut, start = true, c + 1
				end
			end
			if cut then
				m.lisse:nappe({ { table.unpack(grid[r], start) }, { table.unpack(grid[r + 1], start) } }, CFrame.identity)
				from = r + 1
			end
		end
		if from < #zs then
			m.lisse:nappe({ table.unpack(grid, from) }, CFrame.identity)
		end
	end, { etire = V(width / PELOUSE[1], 1, depth / PELOUSE[2]), ombre = false, teinte = { lisse = color } })
end

Voirie.touffe = touffe
Voirie.plat = plat
Voirie.entre = entre
Voirie.repeter = repeter
Voirie.PAVE = PAVE
Voirie.BORDURE = BORDURE
Voirie.JOINT = JOINT

return Voirie
