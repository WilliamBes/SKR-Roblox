-- L'allée principale d'une ferme et la route du garage : en terre au départ, puis goudronnées, avec trottoirs dallés, angles
-- arrondis, passages piétons aux allées de terre, avaloirs, bornes lumineuses et barrière au bout.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plan = require(ReplicatedStorage.Shared.Plan)
local Bloc = require(script.Parent.Bloc)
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

-- Route du garage, de l'allée à la cour devant l'abri. x0 : où elle part, depuis l'axe de l'allée
local function garage(parent: Instance, cf: CFrame, x0: number, paved: boolean)
	local road = Config.Farm.garageRoad
	local court, half = road.court, road.width / 2
	local left, right = court[1] - court[3] / 2, court[1] + court[3] / 2
	local back, front = court[2] + court[4] / 2, court[2] - court[4] / 2
	local function at(x: number, z: number): Vector3
		return (cf * CF(x, 0, z)).Position
	end
	if not paved then
		Voirie.cour(parent, cf * CF(court[1], 0, court[2]), court[3], court[4])
		Voirie.chemin(parent, at(x0, road.z), at(right - 1, road.z), road.width)
		return
	end
	Voirie.route(parent, at(x0, road.z), at(right, road.z), road.width)
	Voirie.carrefour(parent, at(right, court[2]), at(left, court[2]), court[4])
	-- Bordures : le long de la route, ouvertes devant le véhicule garé, puis autour de la cour
	local ahead, aside = cf.LookVector, cf.RightVector
	Voirie.bordure(parent, at(x0, road.z + half), at(right, road.z + half), -ahead)
	Voirie.bordure(parent, at(x0, road.z - half), at(road.gap[2], road.z - half), ahead)
	Voirie.bordure(parent, at(road.gap[1], road.z - half), at(right, road.z - half), ahead)
	Voirie.bordure(parent, at(right, road.z - half), at(right, front), aside)
	Voirie.bordure(parent, at(right, road.z + half), at(right, back), aside)
	Voirie.bordure(parent, at(right, front), at(left, front), ahead)
	Voirie.bordure(parent, at(left, front), at(left, back), -aside)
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

	-- Au départ : simple chemin de terre, sans marquages ni bordures
	if not paved then
		Voirie.chemin(model, at(0, from), at(0, to), farm.laneWidth + 1)
		garage(model, cf, -half, false)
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
