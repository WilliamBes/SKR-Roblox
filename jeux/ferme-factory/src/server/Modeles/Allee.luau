-- L'allée principale d'une ferme et la route du garage : en terre au départ, puis goudronnées, avec trottoirs dallés, angles
-- arrondis, passages piétons aux allées de terre, avaloirs, bornes lumineuses et barrière au bout.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Bloc = require(script.Parent.Bloc)
local Terre = require(script.Parent.Terre)
local Voirie = require(script.Parent.Voirie)

local Allee = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new

-- Barrière au bout : poteaux coiffés, deux lisses à bandes rouges et blanches, feux. cf : au sol, au milieu
local function barriere(parent: Instance, cf: CFrame)
	local width = Config.Farm.laneWidth
	Bloc.moule(parent, "barriere", cf, function(m)
		for _, x in { -width / 2 + 0.4, 0, width / 2 - 0.4 } do
			m.bois:pave(V(0.62, 2.7, 0.62), CF(x, 1.35, 0), C.bois, { arete = 0.08 })
			m.metal:pave(V(0.8, 0.2, 0.8), CF(x, 2.8, 0), C.fer, { arete = 0.05 })
			m.lumiere:boule(V(0.42, 0.42, 0.42), CF(x, 3.08, 0), C.rouge, "boule", { finesse = 0, uni = true })
			m.pierre:pave(V(1.1, 0.35, 1.1), CF(x, 0.17, 0), C.pierre, { arete = 0.1 })
		end
		local stripes = 10
		for _, y in { 1.15, 2.1 } do
			for i = 1, stripes do
				local x = -width / 2 + 0.4 + (i - 0.5) * (width - 0.8) / stripes
				m.bois:pave(V((width - 0.8) / stripes, 0.52, 0.2), CF(x, y, -0.42), if i % 2 == 0 then C.creme else C.rouge, { arete = 0.04, force = 0.5 })
			end
		end
	end, { fondre = { "metal", "pierre" } })
	Bloc.mur(parent, V(width, 2.6, 0.5), cf * CF(0, 1.3, -0.3), Enum.Material.Wood)
end

-- Peinture de la cour du garage : l'axe de la route se partage vers les deux places, une flèche devant chacune ; un trait fait
-- le tour, et des hachures gardent libre le coin où l'on manœuvre. Repère : au milieu de la cour, le garage vers +Z
local function marquage(m: any)
	local road, spots = Config.Farm.garageRoad, Config.Farm.garage.places
	local court = road.court
	local halfWidth, halfDepth = court[3] / 2, court[4] / 2
	local axis = road.z - court[2]
	local high = Config.Ground.road + Config.Ground.paint
	local yellow, white = C.jaune:Lerp(C.orange, 0.2), C.creme
	local up = Vector3.yAxis
	local function trait(a: Vector2, b: Vector2, wide: number, color: Color3)
		local side = Vector2.new(a.Y - b.Y, b.X - a.X).Unit * wide / 2
		m.lisse:face({ V(a.X - side.X, high, a.Y - side.Y), V(b.X - side.X, high, b.Y - side.Y), V(b.X + side.X, high, b.Y + side.Y), V(a.X + side.X, high, a.Y + side.Y) }, up, color)
	end
	-- Pointillés de l'axe, courbés vers la place, puis la pointe de la flèche
	local bend = 6
	for _, spot in spots do
		local x = spot[1] - court[1]
		local path = {}
		for i = 0, 6 do
			local angle = math.rad(i * 15)
			table.insert(path, Vector2.new(x + bend - math.sin(angle) * bend, axis + bend - math.cos(angle) * bend))
		end
		table.insert(path, Vector2.new(x, halfDepth - 1.7))
		for i = 1, #path - 1 do
			if i % 3 ~= 0 then
				trait(path[i], path[i + 1], 0.42, yellow)
			end
		end
		local tip = V(x, high, halfDepth - 0.5)
		m.lisse:face({ tip, tip + V(1.15, 0, -1.7), tip + V(-1.15, 0, -1.7) }, up, yellow)
	end
	local from, to = halfWidth - 1, spots.courier[1] - court[1] + bend
	for i = 0, math.floor((from - to) / 5) do
		trait(Vector2.new(from - i * 5, axis), Vector2.new(math.max(to, from - i * 5 - 3), axis), 0.42, yellow)
	end
	-- Trait de rive, du bord de la route à celui du garage
	local rim = { Vector2.new(halfWidth - 0.8, axis - road.width / 2), Vector2.new(halfWidth - 0.8, 0.8 - halfDepth), Vector2.new(0.8 - halfWidth, 0.8 - halfDepth), Vector2.new(0.8 - halfWidth, halfDepth - 0.8) }
	for i = 1, #rim - 1 do
		trait(rim[i], rim[i + 1], 0.34, white)
	end
	-- Hachures dans le coin du fond
	local corner, size = Vector2.new(1.5 - halfWidth, 1.5 - halfDepth), Vector2.new(13, 11)
	trait(corner, corner + Vector2.new(size.X, 0), 0.34, yellow)
	trait(corner, corner + Vector2.new(0, size.Y), 0.34, yellow)
	for i = 1, 5 do
		trait(corner + Vector2.new(size.X * i / 5, 0), corner + Vector2.new(0, size.Y * i / 5), 0.42, yellow)
	end
	-- Taches d'huile et traces de pneus
	local asphalt = C.goudron
	for i, spot in { V(9, 0, -4.6), V(-6.4, 0, 5.6), V(3.2, 0, 6.6) } do
		m.lisse:tour({ { 0.5 + i * 0.24, 0 }, { 0, 0.002 } }, CF(spot.X, high - 0.012, spot.Z) * CFrame.Angles(0, i, 0), Palette.sombre(asphalt, 0.13), { pans = 7, ouvert = true, uni = true })
	end
end

-- Route du garage, de l'allée à la cour devant lui. x0 : où elle part, depuis l'axe de l'allée
local function garage(parent: Instance, cf: CFrame, x0: number, paved: boolean)
	local road = Config.Farm.garageRoad
	local court, half = road.court, road.width / 2
	local left, right = court[1] - court[3] / 2, court[1] + court[3] / 2
	local back, front = court[2] + court[4] / 2, court[2] - court[4] / 2
	local slab = Config.Farm.garage
	local function at(x: number, z: number): Vector3
		return (cf * CF(x, 0, z)).Position
	end
	if not paved then
		Terre.cour(parent, cf * CF(court[1], 0, court[2]), court[3], court[4])
		Terre.chemin(parent, at(x0, road.z), at(right - 1, road.z), road.width, cf, true)
		return
	end
	Voirie.route(parent, at(x0, road.z), at(right, road.z), road.width)
	Voirie.carrefour(parent, at(right, court[2]), at(left, court[2]), court[4])
	-- Bordures : le long de la route, puis autour de la cour
	local ahead, aside = cf.LookVector, cf.RightVector
	Voirie.bordure(parent, at(x0, road.z + half), at(right, road.z + half), -ahead)
	Voirie.bordure(parent, at(x0, road.z - half), at(right, road.z - half), ahead)
	Voirie.bordure(parent, at(right, road.z - half), at(right, front), aside)
	Voirie.bordure(parent, at(right, road.z + half), at(right, back), aside)
	Voirie.bordure(parent, at(right, front), at(left, front), ahead)
	Voirie.bordure(parent, at(left, front), at(left, back), -aside)
	Bloc.moule(parent, "cour:marquage", cf * CF(court[1], 0, court[2]), marquage, { ombre = false })
	Voirie.plaque(parent, at(court[1] + 3, court[2] - 5.4))
	-- Deux lampadaires l'éclairent, côté rue
	for _, spot in road.lamps do
		Voirie.lampadaire(parent, at(spot[1], spot[2]) + V(0, Config.Ground.lawn, 0), -ahead)
	end
	-- Au fond de la cour, de part et d'autre de la dalle du garage
	Voirie.bordure(parent, at(left, back), at(slab.at[1] - slab.size[1] / 2, back), -ahead)
	Voirie.bordure(parent, at(slab.at[1] + slab.size[1] / 2, back), at(right, back), -ahead)
end

-- cf : centre de la ferme au sol ; from, to : début et fin de l'allée, en z depuis ce centre
-- paved : goudronnée (employés et charrette en service) ; sinon en terre
function Allee.build(parent: Instance, cf: CFrame, from: number, to: number, paved: boolean): Model
	local farm = Config.Farm
	local half, walk = farm.laneWidth / 2, farm.sidewalk
	local model = Bloc.model(parent, "Allee")
	local function at(x: number, z: number): Vector3
		return (cf * CF(x, 0, z)).Position
	end
	barriere(model, cf * CF(0, 0, to + 0.9))

	-- Au départ : simple chemin de terre, sans marquages ni bordures ; les autres chemins s'évasent pour le rejoindre
	if not paved then
		Terre.poser(model, cf, Plan.allee(Config), true)
		garage(model, cf, -Plan.abord(Config, farm.garageRoad.width), false)
		return model
	end

	-- Chaussée, coupée par un passage piéton à l'entrée et à chaque allée de terre
	local gutter = Voirie.CANIVEAU
	local width = farm.laneWidth - gutter * 2
	local crossings = { { from + 7, 6 } }
	for _, z in farm.paths do
		table.insert(crossings, { z, 6 })
	end
	local z = from
	for _, crossing in crossings do
		local before, after = crossing[1] - crossing[2] / 2, crossing[1] + crossing[2] / 2
		Voirie.route(model, at(0, z), at(0, before), width, gutter)
		Voirie.passage(model, at(0, before), at(0, after), width, gutter)
		z = after
	end
	Voirie.route(model, at(0, z), at(0, to), width, gutter)

	for _, side in { -1, 1 } do
		local out = cf.RightVector * side
		for _, piece in Plan.trottoirs(Config, side) do
			Voirie.trottoir(model, at(side * half, piece[1]), at(side * half, piece[2]), out, walk, true)
			-- Avaloirs, à bonne distance des ouvertures
			local length = piece[2] - piece[1]
			if length > 20 then
				for i = 1, math.floor(length / 34) + 1 do
					local spot = CFrame.fromMatrix(at(side * half, piece[1] + (i - 0.5) * length / (math.floor(length / 34) + 1)), out, Vector3.yAxis)
					Voirie.grille(model, spot)
				end
			end
		end
		-- Ouvertures : goudron nu entre deux angles arrondis
		for _, opening in Plan.ouvertures(Config, side) do
			local middle = (opening[1] + opening[2]) / 2
			Voirie.carrefour(model, at(side * (half - gutter), middle), at(side * (half + walk), middle), opening[2] - opening[1])
			for i, edge in opening do
				local toward = cf.LookVector * (if i == 1 then -1 else 1)
				Voirie.coin(model, at(side * (half + walk), edge), -out, toward, walk)
			end
		end
	end
	-- Le bout de terre qui relie chaque ouverture à son chemin
	for _, depart in Plan.departs(Config) do
		if depart.width == farm.pathWidth then
			for _, side in depart.sides do
				Terre.chemin(model, at(side * (half + walk - 0.4), depart.z), at(side * Plan.abord(Config, depart.width), depart.z), depart.width, cf, false)
			end
		end
	end
	garage(model, cf, -half - walk, true)
	-- Bordure au bout de l'allée
	Voirie.bordure(model, at(-half - walk, to), at(half + walk, to), -cf.LookVector)

	-- Bornes lumineuses sur la bande d'herbe, entre le trottoir et les convoyeurs
	for _, piece in Plan.trottoirs(Config, -1) do
		local length = piece[2] - piece[1]
		local n = math.floor(length / 24)
		for i = 1, n do
			Voirie.borne(model, at(-half - walk - 0.75, piece[1] + (i - 0.5) * length / n))
		end
	end
	for _, spot in { { 3.6, from + 46 }, { -3.8, from + 142 }, { 3.2, to - 22 } } do
		Voirie.plaque(model, at(spot[1], spot[2]))
	end
	return model
end

return Allee
