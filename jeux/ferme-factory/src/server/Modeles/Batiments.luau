-- Modèles des bâtiments, construits selon les rangs achetés dans chaque branche : chaque branche
-- change quelque chose de visible. base : au sol, au centre du bâtiment, façade vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Animaux = require(script.Parent.Animaux)
local Bloc = require(script.Parent.Bloc)
local CuveEau = require(script.Parent.CuveEau)
local Decor = require(script.Parent.Decor)
local Nature = require(script.Parent.Nature)

local Batiments = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local SLATE = Enum.Material.Slate
local METAL = Enum.Material.Metal
local GROUND = Enum.Material.Ground

type Ranks = { [string]: number }

local function rank(ranks: Ranks, key: string): number
	return ranks[key] or 0
end

-- Allure générale : 1 modeste, 2 soignée, 3 cossue, selon le nombre d'améliorations achetées
local function tier(ranks: Ranks): number
	local total = 0
	for _, n in ranks do
		total += n
	end
	return if total >= 12 then 3 elseif total >= 5 then 2 else 1
end

-- Cerclage ou pièce d'acier, avec un léger reflet
local function shine<T>(part: T & BasePart): T & BasePart
	part.Reflectance = 0.08
	return part
end

-- Petite pièce à arête cassée, sans collision. size : toujours de taille fixe
local function trinket(model: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	return Bloc.ghost(Bloc.box(model, size, cf, color, material))
end

-- Pièce mince à arêtes vives, sans collision : grande ou de taille variable
local function thin(model: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	return Bloc.ghost(Bloc.part(model, size, cf, color, material))
end

-- Rangée de larges planches debout, de teintes voisines, un peu décalées. cf : au centre du pan,
-- les planches se suivent le long de X et leur face avant regarde vers -Z
local function boards(model: Instance, width: number, height: number, cf: CFrame, color: Color3)
	local count = math.max(2, math.round(width / 2.2))
	for i = 1, count do
		local x = ((i - 0.5) / count - 0.5) * width
		local tint = color:Lerp(Palette.sombre(color, 0.16), (i * 5 % 4) / 3)
		Bloc.part(model, Vector3.new(width / count, height, 0.3 + (i * 7 % 3) * 0.05), cf * CFrame.new(x, 0, 0), tint, WOOD)
	end
end

-- Murs en planches devant (-Z) et sur les côtés ; le dos reste lisse. cf : au centre du volume
local function plankWalls(model: Instance, width: number, height: number, depth: number, cf: CFrame, color: Color3)
	Bloc.part(model, Vector3.new(width - 0.3, height, depth - 0.3), cf, Palette.sombre(color, 0.12))
	boards(model, width, height, cf * CFrame.new(0, 0, -depth / 2 + 0.15), color)
	for _, side in { -1, 1 } do
		boards(model, depth, height, cf * CFrame.new(side * (width / 2 - 0.15), 0, 0) * CFrame.Angles(0, -side * math.pi / 2, 0), color)
	end
end

-- Rangée de pierres taillées au pied d'une façade. cf : au sol, au milieu de la rangée
local function stones(model: Instance, cf: CFrame, width: number)
	local count = math.floor(width / 2.5)
	for i = 1, count do
		local x = ((i - 0.5) / count - 0.5) * width
		trinket(model, Vector3.new(2.3, 0.85, 0.55), cf * CFrame.new(x, 0.42, 0), Palette.clair(C.pierre, (i * 3 % 4) * 0.08), SLATE)
	end
end

-- Porte en planches à traverses et écharpe. cf : centre de la porte, face avant vers -Z
local function door(model: Instance, cf: CFrame, width: number, height: number)
	Bloc.planks(model, Vector3.new(width, height, 0.3), cf, C.boisClair)
	for _, y in { -height / 2 + 0.3, height / 2 - 0.3 } do
		thin(model, Vector3.new(width, 0.32, 0.14), cf * CFrame.new(0, y, -0.22), C.creme, WOOD)
	end
	local slope = math.atan2(height - 0.9, width - 0.3)
	local length = math.sqrt((height - 0.9) ^ 2 + (width - 0.3) ^ 2)
	thin(model, Vector3.new(length, 0.28, 0.1), cf * CFrame.new(0, 0, -0.21) * CFrame.Angles(0, 0, slope), C.creme, WOOD)
	trinket(model, Vector3.new(0.18, 0.7, 0.24), cf * CFrame.new(width * 0.32, 0, -0.34), C.fer, METAL)
end

-- Tas de caisses vides ou silo : la sortie
local function storage(model: Instance, cf: CFrame, level: number, color: Color3)
	if level <= 0 then
		return
	end
	if level <= 2 then
		for i = 1, level * 2 do
			local y = if i > 2 then 2.9 else 1
			local x = if i % 2 == 0 then 1.1 else -1.1
			local at = cf * CFrame.new(x, y, 0)
			Bloc.box(model, Vector3.new(1.8, 1.8, 1.8), at, C.boisClair, WOOD)
			for _, dy in { -0.5, 0.5 } do
				thin(model, Vector3.new(1.94, 0.26, 1.94), at * CFrame.new(0, dy, 0), C.bois, WOOD)
			end
		end
		return
	end
	local height = 5 + (level - 2) * 3
	Bloc.cylinder(model, 0.5, 5.6, cf * CFrame.new(0, 0.25, 0), C.pierre, SLATE)
	Bloc.cylinder(model, height, 5, cf * CFrame.new(0, height / 2, 0), color)
	for i = 1, math.floor(height / 3) do
		shine(Bloc.ghost(Bloc.cylinder(model, 0.35, 5.3, cf * CFrame.new(0, i * 3 - 1, 0), C.acier, METAL)))
	end
	Bloc.ghost(Bloc.taper(model, 2.2, 5.8, 0, cf * CFrame.new(0, height + 1.1, 0), C.rouge, nil, 12))
	trinket(model, Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(0, height + 2.3, 0), C.jaune)
	trinket(model, Vector3.new(1.5, 1.8, 0.3), cf * CFrame.new(0, 1.5, -2.45), C.boisSombre, WOOD)
end

-- Trémie d'entrée sur pieds, de plus en plus grosse
local function hopper(model: Instance, cf: CFrame, level: number)
	if level <= 0 then
		return
	end
	local size = 2 + level * 0.7
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Bloc.part(model, Vector3.new(0.4, 2.4, 0.4), cf * CFrame.new(x * size * 0.35, 1.2, z * size * 0.35), C.fer, METAL)
		end
	end
	local color = if level >= 3 then C.jaune else C.boisClair
	local top = 2.4 + size * 0.8
	-- Quatre pans évasés : la diagonale vaut 1,41 fois le côté
	Bloc.taper(model, size * 0.8, size * 1.55, 1.55, cf * CFrame.new(0, 2.4 + size * 0.4, 0), color, if level >= 3 then nil else WOOD, 4)
	thin(model, Vector3.new(size * 0.8, 0.3, size * 0.8), cf * CFrame.new(0, 2.5, 0), C.fer, METAL)
	for turn = 0, 3 do
		local side = cf * CFrame.new(0, top, 0) * CFrame.Angles(0, turn * math.pi / 2, 0)
		thin(model, Vector3.new(size * 1.2, 0.3, 0.3), side * CFrame.new(0, 0, size * 0.55), if level >= 3 then Palette.clair(color, 0.25) else C.bois, WOOD)
	end
	thin(model, Vector3.new(size * 0.95, 0.3, size * 0.95), cf * CFrame.new(0, top + 0.05, 0), C.paille)
end

-- Fanions : la vitesse
local PENNANTS = { C.rouge, C.jaune, C.bleu, C.turquoise, C.violet }
local function flags(model: Instance, cf: CFrame, level: number, width: number)
	for i = 1, level do
		local x = -width / 2 + (i - 0.5) * width / level
		thin(model, Vector3.new(0.2, 2.6, 0.2), cf * CFrame.new(x, 1.3, 0), C.boisSombre, WOOD)
		Bloc.ghost(Bloc.wedge(model, Vector3.new(0.15, 0.9, 1.4), cf * CFrame.new(x, 2.1, 0.8), PENNANTS[(i - 1) % #PENNANTS + 1]))
	end
end

-- Presse à caisses : sa matière suit le compacteur (bois, turquoise, or)
local function press(model: Instance, cf: CFrame, level: number)
	if level <= 0 then
		return
	end
	local color = ({ C.bois, C.turquoise, C.jaune })[math.min(level, 3)]
	local material = if level == 1 then WOOD else nil
	Bloc.box(model, Vector3.new(3.2, 1.2, 3.2), cf * CFrame.new(0, 0.6, 0), color, material)
	for _, x in { -1.3, 1.3 } do
		Bloc.box(model, Vector3.new(0.5, 3.6, 0.5), cf * CFrame.new(x, 2.4, 0), C.fer, METAL)
		trinket(model, Vector3.new(0.3, 0.3, 0.3), cf * CFrame.new(x, 4.75, 0), C.acier, METAL)
	end
	Bloc.box(model, Vector3.new(3.4, 0.7, 1.4), cf * CFrame.new(0, 4.3, 0), color, material)
	Bloc.box(model, Vector3.new(2.4, 0.8, 2.4), cf * CFrame.new(0, 3, 0), C.acier, METAL)
	shine(Bloc.ghost(Bloc.cylinder(model, 1.8, 0.45, cf * CFrame.new(0, 4.2, 0), C.acier, METAL)))
	Bloc.ghost(Bloc.cylinder(model, 0.22, 1.4, cf * CFrame.new(0, 5.15, 0), C.rouge))
end

local function smoke(part: BasePart)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(C.creme)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.6) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(2, 3)
	emitter.Rate = 4
	emitter.Speed = NumberRange.new(3)
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.Parent = part
end

-- Toit de grange à pente brisée, faîtage d'avant en arrière : raide en bas, doux en haut.
-- cf : au centre, au niveau du haut des murs
local function barnRoof(model: Instance, width: number, rise: number, depth: number, cf: CFrame, color: Color3)
	local points = { Vector2.new(width / 2, -0.3), Vector2.new(width * 0.36, rise * 0.64), Vector2.new(0, rise) }
	for _, side in { -1, 1 } do
		for segment = 1, 2 do
			local low, high = points[segment], points[segment + 1]
			local run, climb = low.X - high.X, high.Y - low.Y
			local length = math.sqrt(run * run + climb * climb)
			local pane = cf * CFrame.new(side * (low.X + high.X) / 2, (low.Y + high.Y) / 2, 0) * CFrame.Angles(0, 0, -side * math.atan2(climb, run))
			Bloc.part(model, Vector3.new(length, 0.25, depth), pane, Palette.sombre(color, 0.35), WOOD)
			-- Rangées de bardeaux qui se chevauchent
			for row = 1, 2 do
				local x = side * ((row - 0.5) / 2 - 0.5) * length
				local shingle = pane * CFrame.new(x, 0.22, 0) * CFrame.Angles(0, 0, side * 0.07)
				thin(model, Vector3.new(length / 2 + 0.3, 0.22, depth + 0.2), shingle, if row % 2 == 0 then color else Palette.clair(color, 0.16), WOOD)
			end
			for _, z in { -1, 1 } do
				thin(model, Vector3.new(length + 0.3, 0.7, 0.4), pane * CFrame.new(0, 0.1, z * (depth / 2 + 0.15)), C.creme, WOOD)
			end
		end
	end
	thin(model, Vector3.new(1, 0.45, depth + 0.9), cf * CFrame.new(0, rise + 0.25, 0), Palette.sombre(color, 0.15), WOOD)
end

----------------------------------------------------------------------------------------------------

local builders: { [string]: (Model, (number, number, number) -> CFrame, Ranks, any, number) -> () } = {}

-- Réservoir : une cuve à eau, puis deux, puis trois empilées, puis château d'eau ; derrick ; tuyaux
function builders.tank(model, at, ranks, _owned, scale)
	local capacity = rank(ranks, "capacity")
	if capacity == 0 then
		CuveEau.build(model, at(0, 0, 0))
	elseif capacity <= 2 then
		local half = CuveEau.WIDTH / 2 + 0.2
		Bloc.part(model, Vector3.new(half * 4 + 0.8, 0.4, CuveEau.DEPTH + 1), at(0, 0.2, 0), C.pierre, SLATE)
		CuveEau.build(model, at(-half, 0.4, 0))
		CuveEau.build(model, at(half, 0.4, 0))
		if capacity == 2 then
			-- La troisième repose sur les deux autres, reliée à elles par un tuyau
			CuveEau.build(model, at(0, 0.4 + CuveEau.HEIGHT + 0.05, 0))
			shine(Bloc.ghost(Bloc.cylinder(model, CuveEau.HEIGHT, 0.3, at(0, 0.4 + CuveEau.HEIGHT / 2 + 0.9, -CuveEau.DEPTH / 2 - 0.3), C.eau, METAL)))
		end
	else
		local legs = 9 + (capacity - 3) * 3
		for _, x in { -3, 3 } do
			for _, z in { -3, 3 } do
				Bloc.part(model, Vector3.new(0.9, legs, 0.9), at(x, legs / 2, z), C.bois, WOOD)
				Bloc.box(model, Vector3.new(1.5, 0.7, 1.5), at(x, 0.35, z), C.pierre, SLATE)
			end
		end
		-- Écharpes croisées sur les quatre faces
		local length = math.sqrt(36 + (legs - 2) ^ 2)
		local slope = math.atan2(legs - 2, 6)
		for turn = 0, 3 do
			local side = at(0, legs / 2, 0) * CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 0, 3)
			thin(model, Vector3.new(length, 0.35, 0.22), side * CFrame.Angles(0, 0, slope), C.boisClair, WOOD)
		end
		Bloc.planks(model, Vector3.new(8.4, 0.6, 8.4), at(0, legs, 0), C.boisClair)
		local size = 9 + (capacity - 3) * 2
		local body = Bloc.cylinder(model, 7, size, at(0, legs + 3.8, 0), if capacity >= 4 then C.bleu else C.bois, if capacity >= 4 then nil else WOOD)
		body.Name = "Cuve"
		for _, y in { 1.2, 3.8, 6.4 } do
			shine(Bloc.ghost(Bloc.cylinder(model, 0.4, size + 0.25, at(0, legs + y, 0), C.acier, METAL)))
		end
		local face = -size / 2 * math.cos(math.pi / 12)
		thin(model, Vector3.new(2.8, 2.8, 0.14), at(0, legs + 5.1, face - 0.1), C.boisSombre, WOOD)
		Bloc.paint(thin(model, Vector3.new(2.4, 2.4, 0.14), at(0, legs + 5.1, face - 0.19), C.creme), "💧", Enum.NormalId.Front)
		-- Toit conique débordant et son bouton
		Bloc.cylinder(model, 0.35, size + 1.2, at(0, legs + 7.4, 0), C.creme, WOOD)
		Bloc.taper(model, 3.2, size + 1, 0.1, at(0, legs + 9.1, 0), if capacity >= 4 then C.bleuClair else C.rouge, nil, 12)
		trinket(model, Vector3.new(0.9, 0.9, 0.9), at(0, legs + 11.1, 0), C.jaune)
		-- Tuyau de descente, volant et échelle
		shine(Bloc.cylinder(model, legs, 0.75, at(0, legs / 2, -2), C.acier, METAL))
		Bloc.ghost(Bloc.cylinder(model, 0.2, 1.6, at(0, 2.4, -2.55) * CFrame.Angles(math.rad(90), 0, 0), C.rouge))
		for _, x in { 1.2, 2.3 } do
			thin(model, Vector3.new(0.22, legs, 0.22), at(x, legs / 2, -3.5), C.fer, METAL)
		end
		for i = 1, math.floor(legs / 2) do
			thin(model, Vector3.new(1.1, 0.16, 0.16), at(1.75, i * 2 - 0.8, -3.5), C.fer, METAL)
		end
	end

	local drill = rank(ranks, "drill")
	if drill > 0 then
		local height = 5 + drill * 1.5
		local color = if drill >= 3 then C.fer else C.boisSombre
		local material = if drill >= 3 then METAL else WOOD
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local foot = at(-9 + x * 2, 0, z * 2).Position
				local top = at(-9, height, 0).Position
				Bloc.part(model, Vector3.new(0.45, 0.45, (top - foot).Magnitude), CFrame.lookAt((foot + top) / 2, top), color, material)
				Bloc.box(model, Vector3.new(0.9, 0.5, 0.9), at(-9 + x * 2, 0.25, z * 2), C.pierre, SLATE)
			end
		end
		-- Ceinture à mi-hauteur
		for turn = 0, 3 do
			thin(model, Vector3.new(2.5, 0.25, 0.25), at(-9, height * 0.45, 0) * CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 0, 1.1), color, material)
		end
		shine(Bloc.cylinder(model, height - 1, 0.7, at(-9, (height - 1) / 2, 0), C.acier, METAL))
		Bloc.box(model, Vector3.new(1.6, 1, 1.6), at(-9, height, 0), if drill >= 4 then C.jaune else C.rouge)
		trinket(model, Vector3.new(1.9, 0.3, 1.9), at(-9, height + 0.6, 0), C.creme)
		trinket(model, Vector3.new(0.4, 0.8, 0.4), at(-9, height + 1.1, 0), C.fer, METAL)
		shine(Bloc.cylinder(model, 5, 0.65, at(-6, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), C.eau, METAL))
		for _, x in { -7.4, -4.4 } do
			trinket(model, Vector3.new(0.35, 0.95, 0.95), at(x, 0.8, 0), C.fer, METAL)
		end
	end

	local pipes = rank(ranks, "pipes")
	local u = 1 / scale -- les tuyaux gardent leur longueur quand le modèle grandit
	local alongX = CFrame.Angles(0, 0, math.rad(90))
	local alongZ = CFrame.Angles(math.rad(90), 0, 0)
	local function pipe(length: number, cf: CFrame)
		shine(Bloc.ghost(Bloc.cylinder(model, length, 0.65, cf, C.eau, METAL)))
	end
	-- Bouche de passage sous la route : margelle de pierre et bride d'acier. x, z : en studs depuis le
	-- réservoir ; turn : en degrés, pour tourner le +X de la bouche vers la route
	local function mouth(x: number, z: number, turn: number)
		local cf = at(x * u, 0, z * u) * CFrame.Angles(0, math.rad(turn), 0)
		Bloc.ghost(Bloc.box(model, Vector3.new(1, 1.2, 2.2) * u, cf * CFrame.new(0, 0.6 * u, 0), C.pierre, SLATE))
		Bloc.ghost(Bloc.box(model, Vector3.new(1.3, 0.3, 2.5) * u, cf * CFrame.new(0, 1.3 * u, 0), Palette.clair(C.pierre, 0.25), SLATE))
		local collar = cf * CFrame.new(-0.62 * u, 0.5, 0) * alongX
		shine(Bloc.ghost(Bloc.cylinder(model, 0.25 * u, 1, collar, C.acier, METAL)))
	end
	-- Conduite droite, en studs depuis le réservoir, le long de X (z = side) ou de Z (x = side). Sous
	-- chaque passage { milieu, demi-largeur } (dans l'ordre), elle disparaît sous terre et ressort en face.
	local function run(from: number, to: number, side: number, onX: boolean, crossings: { { number } })
		local function segment(a: number, b: number)
			local mid = (a + b) / 2
			local cf = if onX then at(mid * u, 0.5, side * u) * alongX else at(side * u, 0.5, mid * u) * alongZ
			pipe((b - a) * u, cf)
		end
		for _, crossing in crossings do
			local enter, leave = crossing[1] - crossing[2], crossing[1] + crossing[2]
			segment(from, enter)
			if onX then
				mouth(enter, side, 0)
				mouth(leave, side, 180)
			else
				mouth(side, enter, -90)
				mouth(side, leave, 90)
			end
			from = leave
		end
		segment(from, to)
	end
	if pipes > 0 then
		local farm = Config.Farm
		-- L'allée centrale est au milieu de la ferme : x = 0
		run(4, 50, 8, true, { { -farm.buildings.tank.at[1], farm.laneWidth / 2 + 2 } })
		trinket(model, Vector3.new(0.9, 0.9, 0.9), at(24 * u, 0.5, 8 * u), C.acier, METAL)
		-- Chaque rang suivant mène l'eau à la rangée de parcelles d'après : une conduite longe le champ, entre
		-- l'allée et les parcelles, et passe sous les allées de terre
		local tank = farm.buildings.tank.at
		local riser = farm.laneWidth / 2 + 2.5 - tank[1]
		local rows = {}
		for _, parcel in farm.parcels do
			local z = parcel[2] - tank[2] + 8
			if z > 8 and not table.find(rows, z) then
				table.insert(rows, z)
			end
		end
		table.sort(rows)
		local reach = rows[math.min(pipes - 1, #rows)]
		if pipes > 1 and reach then
			local crossings = {}
			for _, path in farm.paths do
				local z = path - tank[2]
				if z > 8 and z < reach then
					table.insert(crossings, { z, farm.pathWidth / 2 + 1 })
				end
			end
			run(8, reach, riser, false, crossings)
			for i = 1, pipes - 1 do
				local z = rows[i]
				if z then
					pipe((50 - riser) * u, at((riser + 50) / 2 * u, 0.5, z * u) * alongX)
					trinket(model, Vector3.new(0.9, 0.9, 0.9), at((riser + 1.5) * u, 0.5, z * u), C.acier, METAL)
				end
			end
		end
	end
	if pipes > 1 then
		local farm = Config.Farm
		local crossings = {}
		for _, path in farm.paths do
			local z = path - farm.buildings.tank.at[2]
			if z > 8 and z < 124 then
				table.insert(crossings, { z, farm.pathWidth / 2 + 1 })
			end
		end
		run(8, 124, 24, false, crossings)
		pipe(10 * u, at(19 * u, 0.5, 124 * u) * alongX)
		trinket(model, Vector3.new(0.9, 0.9, 0.9), at(24 * u, 0.5, 124 * u), C.acier, METAL)
	end
end

-- Les alentours du champ : silo, cabane à graines, épouvantail, râtelier, presse, maison du fermier
function builders.field(model, at, ranks, owned)
	storage(model, at(54, 0, -22), rank(ranks, "output") + 1, C.paille)

	-- Cabane à graines, pancarte vers le champ
	local seeds = rank(ranks, "input")
	local width = 5 + seeds
	local tall = 4 + seeds * 0.5
	plankWalls(model, width, tall, 6, at(54, tall / 2, -78) * CFrame.Angles(0, math.pi / 2, 0), C.boisClair)
	for _, z in { -width / 2, width / 2 } do
		thin(model, Vector3.new(0.5, tall, 0.5), at(51, tall / 2, -78 + z), C.creme, WOOD)
	end
	Bloc.roof(model, 7, 2.5, width + 1, at(54, tall, -78), if seeds >= 2 then C.rouge else C.toit)
	Bloc.paint(thin(model, Vector3.new(0.2, 2.4, 2.4), at(50.9, 2.4, -78), C.creme), "🌱", Enum.NormalId.Left)

	-- Épouvantail, tourné vers le champ
	local speed = rank(ranks, "speed")
	local shirt = if speed >= 3 then C.bleu else C.rouge
	Bloc.part(model, Vector3.new(0.4, 5, 0.4), at(54, 2.5, 2), C.boisSombre, WOOD)
	thin(model, Vector3.new(0.36, 0.36, 3.6), at(54, 3.8, 2), C.boisSombre, WOOD)
	Bloc.box(model, Vector3.new(0.9, 1.8, 1.5), at(54, 3.2, 2), shirt)
	trinket(model, Vector3.new(0.96, 0.3, 1.56), at(54, 2.6, 2), C.cuir)
	for _, z in { -1, 1 } do
		trinket(model, Vector3.new(0.5, 0.55, 1.1), at(54, 3.8, 2 + z * 1.2), shirt)
		trinket(model, Vector3.new(0.36, 0.6, 0.36), at(54, 3.75, 2 + z * 1.95), C.paille)
	end
	Bloc.box(model, Vector3.new(1.2, 1.2, 1.2), at(54, 4.75, 2), C.paille)
	local function poser(part: BasePart)
		part.Parent = model
	end
	for _, z in { -0.26, 0.26 } do
		Visage.oeil(poser, at(53.39, 4.85, 2 + z) * CFrame.Angles(0, math.pi / 2, 0), 0.75)
	end
	local hat = if speed >= 5 then C.jaune else C.cuir
	Bloc.ghost(Bloc.cylinder(model, 0.2, 2.4, at(54, 5.45, 2), hat))
	Bloc.ghost(Bloc.taper(model, 0.8, 1.5, 0.7, at(54, 5.9, 2), hat, nil, 8))

	-- Arroseurs d'engrais au bord du champ : un par rang de vitesse
	for i = 1, speed do
		local z = -86 + i * 26
		Bloc.cylinder(model, 0.3, 1.2, at(46, 0.15, z), C.fer, METAL)
		shine(Bloc.cylinder(model, 2.2, 0.4, at(46, 1.1, z), C.acier, METAL))
		trinket(model, Vector3.new(0.8, 0.7, 0.8), at(46, 2.45, z), Palette.clair(C.feuille, 0.25), Enum.Material.Neon)
		trinket(model, Vector3.new(1.3, 0.2, 0.3), at(46, 2.45, z), C.turquoise)
		trinket(model, Vector3.new(0.9, 0.22, 0.9), at(46, 2.9, z), C.turquoise)
	end

	-- Râtelier à outils
	local tools = rank(ranks, "tools")
	for _, z in { 24.9, 31.1 } do
		Bloc.box(model, Vector3.new(0.6, 3.4, 0.6), at(54, 1.7, z), C.bois, WOOD)
	end
	for _, y in { 1, 2.7 } do
		thin(model, Vector3.new(0.3, 0.4, 6), at(54, y, 28), C.boisClair, WOOD)
	end
	for i = 1, 2 + tools * 2 do
		local z = 25.2 + i * 0.8
		thin(model, Vector3.new(0.25, 3.4, 0.25), at(53.4, 1.9, z) * CFrame.Angles(0, 0, -0.2), C.boisClair, WOOD)
		trinket(model, Vector3.new(0.9, 0.3, 0.5), at(53, 3.5, z), if tools >= 2 then C.jaune else C.acier, METAL)
	end

	press(model, at(54, 0, -52), rank(ranks, "compactor"))

	if owned.farmer then
		local roof = if rank(ranks, "worker") >= 2 then C.bleu else C.rouge
		plankWalls(model, 7, 5, 8, at(54, 2.5, 66) * CFrame.Angles(0, math.pi / 2, 0), C.creme)
		Bloc.timber(model, 8, 5, 7, at(54, 0, 66), C.boisSombre)
		Bloc.roof(model, 9.5, 3, 8.5, at(54, 5, 66), roof)
		local front = CFrame.Angles(0, math.pi / 2, 0) -- façade vers le champ
		door(model, at(49.85, 1.6, 65) * front, 1.8, 3.2)
		Bloc.window(model, at(49.85, 3, 67.6) * front)
		-- Cheminée de pierre
		Bloc.box(model, Vector3.new(1.2, 3, 1.2), at(55.5, 7.5, 67.5), C.pierre, SLATE)
		trinket(model, Vector3.new(1.5, 0.35, 1.5), at(55.5, 9.1, 67.5), C.fer, SLATE)
	end
end

function builders.coop(model, at, ranks)
	local look = tier(ranks)
	local wall = ({ C.vieuxBois, C.paille, C.creme })[look]
	local roof = ({ C.toit, C.rouge, C.bleu })[look]
	plankWalls(model, 13, 7, 8, at(0, 4, 3), wall)
	Bloc.timber(model, 13, 7.5, 8, at(0, 0, 3), C.boisSombre)
	Bloc.part(model, Vector3.new(14, 0.6, 9), at(0, 0.4, 3), C.pierre, SLATE)
	stones(model, at(0, 0, -1.3), 13)
	Bloc.roof(model, 14.5, 4, 10, at(0, 7.5, 3), roof)

	-- Porte à poules, son encadrement et la rampe à tasseaux
	door(model, at(-3, 2.6, -1.15), 2.6, 3)
	for _, x in { -4.5, -1.5 } do
		thin(model, Vector3.new(0.35, 3.3, 0.35), at(x, 2.75, -1.2), C.creme, WOOD)
	end
	thin(model, Vector3.new(3.4, 0.35, 0.4), at(-3, 4.45, -1.2), C.creme, WOOD)
	local ramp = at(-3, 0.7, -2.5) * CFrame.Angles(math.rad(-14), 0, 0)
	Bloc.part(model, Vector3.new(2.4, 0.2, 3.4), ramp, C.boisClair, WOOD)
	for i = -2, 2 do
		thin(model, Vector3.new(2.4, 0.14, 0.2), ramp * CFrame.new(0, 0.16, i * 0.62), C.boisSombre, WOOD)
	end
	Bloc.window(model, at(3, 4.4, -1.15), roof)

	if look == 3 then
		-- Girouette
		thin(model, Vector3.new(0.2, 2.5, 0.2), at(0, 12.6, 3), C.fer, METAL)
		trinket(model, Vector3.new(1.3, 0.7, 0.2), at(-0.1, 13.5, 3), C.jaune, METAL)
		trinket(model, Vector3.new(0.5, 0.6, 0.22), at(0.65, 14, 3), C.jaune, METAL)
		trinket(model, Vector3.new(0.3, 0.2, 0.24), at(0.65, 14.4, 3), C.rouge)
	end

	-- Enclos et poules : chaque rang de poules en ajoute une
	Nature.fence(model, at(-8, 0, -8).Position, at(8, 0, -8).Position)
	Nature.fence(model, at(-8, 0, -8).Position, at(-8, 0, -1).Position)
	Nature.fence(model, at(8, 0, -8).Position, at(8, 0, -1).Position)
	local colors = { C.creme, C.boisClair, C.paille }
	local random = Random.new(11)
	for i = 1, 3 + rank(ranks, "hens") do
		local x = -6.5 + (i * 3.7) % 13
		local hen = Animaux.poule(model, at(x, 0, -3.2 - (i % 3) * 1.4) * CFrame.Angles(0, random:NextNumber(-1.4, 1.4), 0), colors[(i % 3) + 1])
		if i == 1 then
			hen:AddTag("Caquet") -- d'où viennent les bruits de poules (voir client/Sons)
		end
	end
	hopper(model, at(-9.5, 0, 4), rank(ranks, "input"))
	storage(model, at(10, 0, 4), rank(ranks, "output"), C.creme)
	press(model, at(10.5, 0, -2.5), rank(ranks, "compactor"))
	flags(model, at(0, 11.4, 5), rank(ranks, "speed"), 10)

	-- Broyeur : cuve à pans et meule
	local grinder = rank(ranks, "grinder")
	if grinder > 0 then
		local height = 2 + grinder * 0.5
		Bloc.cylinder(model, height, 3, at(-10, 1 + grinder * 0.25, -3.5), C.turquoise)
		for _, y in { 0.3, height - 0.3 } do
			shine(Bloc.ghost(Bloc.cylinder(model, 0.3, 3.2, at(-10, y, -3.5), C.acier, METAL)))
		end
		Bloc.cylinder(model, 1, 2 + grinder * 0.6, at(-10, 2.6 + grinder * 0.5, -3.5), if grinder >= 3 then C.jaune else C.rouge)
		trinket(model, Vector3.new(0.35, 0.9, 0.35), at(-10, 3.5 + grinder * 0.5, -3.5), C.fer, METAL)
		trinket(model, Vector3.new(1.4, 0.25, 0.3), at(-9.5, 3.9 + grinder * 0.5, -3.5), C.boisClair, WOOD)
	end
end

function builders.mill(model, at, ranks)
	local look = tier(ranks)
	local wall = ({ C.boisClair, C.creme, C.pierre })[look]
	local material = ({ WOOD, Enum.Material.SmoothPlastic, SLATE })[look]
	local roof = ({ C.toit, C.rouge, C.bleu })[look]
	-- Profondeur (z) de la face avant de la tour, à la hauteur y ; son axe est à z = 2
	local function front(y: number): number
		return 2 - (5 - 1.25 * y / 14) * math.cos(math.pi / 8)
	end

	-- Tour à huit pans, soubassement, ceintures et blocs en saillie
	Bloc.taper(model, 14, 10, 0.75, at(0, 7, 2), wall, material, 8)
	Bloc.taper(model, 1.4, 10.5, 1, at(0, 0.7, 2), C.pierre, SLATE, 8)
	for _, y in { 5.2, 10.2 } do
		Bloc.ghost(Bloc.taper(model, 0.4, 10.3 - 2.5 * y / 14, 1, at(0, y, 2), C.boisSombre, WOOD, 8))
	end
	for i = 1, 4 do
		local y = 1.8 + i * 2.4
		local turn = CFrame.Angles(0, (if i % 3 == 0 then 1 else -1) * math.pi / 4, 0)
		local x = if i % 2 == 0 then 0.6 else -0.6
		trinket(model, Vector3.new(1, 0.5, 0.2), at(0, y, 2) * turn * CFrame.new(x, 0, front(y) - 2.05), Palette.sombre(wall, 0.12), material)
	end

	-- Toit en trois étages de bardeaux, puis la pointe
	Bloc.taper(model, 0.45, 9.2, 1, at(0, 14.2, 2), C.creme, WOOD, 8)
	for i, size in { 8.8, 6.4, 4.2 } do
		Bloc.taper(model, 1.4, size, 0.7, at(0, 13.6 + i * 1.3, 2), if i == 2 then Palette.clair(roof, 0.16) else roof, WOOD, 8)
	end
	Bloc.taper(model, 1.6, 2.8, 0, at(0, 19, 2), roof, WOOD, 8)
	trinket(model, Vector3.new(0.5, 0.5, 0.5), at(0, 20, 2), C.jaune)

	door(model, at(0, 2.2, front(1) - 0.05), 2.8, 4.4)
	thin(model, Vector3.new(3.6, 0.45, 0.7), at(0, 4.65, front(4.4)), C.creme, WOOD)
	stones(model, at(0, 0, front(0) - 0.5), 3.6)
	Bloc.window(model, at(0, 7.6, front(7) - 0.05))

	-- Ailes : plus longues avec la vitesse. Le client les fait tourner.
	shine(Bloc.ghost(Bloc.cylinder(model, 1.6, 0.7, at(0, 12.4, -1.7) * CFrame.Angles(math.rad(90), 0, 0), C.fer, METAL)))
	local sails = Bloc.model(model, "Ailes")
	local hub = at(0, 12.4, -2.6)
	local axle = trinket(sails, Vector3.new(1.4, 1.4, 1.4), hub, C.boisSombre, WOOD)
	sails.PrimaryPart = axle
	trinket(sails, Vector3.new(0.7, 0.7, 0.5), hub * CFrame.new(0, 0, -0.85), C.jaune, METAL)
	local length = 7 + rank(ranks, "speed") * 0.8
	for i = 0, 3 do
		local arm = hub * CFrame.Angles(0, 0, math.rad(90 * i + 45))
		thin(sails, Vector3.new(0.35, length, 0.3), arm * CFrame.new(0, length / 2, -0.4), C.boisSombre, WOOD)
		thin(sails, Vector3.new(1.9, length - 2.2, 0.12), arm * CFrame.new(1.1, length / 2 + 1, -0.45), if look == 3 then C.jaune else C.creme)
		for j = 0, 2 do
			thin(sails, Vector3.new(2.2, 0.18, 0.18), arm * CFrame.new(1.1, 2.2 + j * (length - 2.4) / 2, -0.55), C.bois, WOOD)
		end
	end
	sails:SetAttribute("Speed", 0.5 + rank(ranks, "speed") * 0.25)
	sails:AddTag("Helice")

	hopper(model, at(-8.5, 0, 3), rank(ranks, "input"))
	storage(model, at(8.5, 0, 3), rank(ranks, "output"), C.creme)
	press(model, at(8.5, 0, -4), rank(ranks, "compactor"))
	-- Sacs de farine noués
	for i = 1, 3 + rank(ranks, "output") do
		local sack = at(-7.5 + (i % 3) * 1.6, 0.65 + (i // 3) * 1.2, -4)
		Bloc.box(model, Vector3.new(1.5, 1.3, 1.3), sack, C.creme, nil, { arete = 0.22, haut = { 0.75, 0.75 } })
		trinket(model, Vector3.new(0.5, 0.4, 0.45), sack * CFrame.new(0, 0.78, 0), C.paille)
	end
end

function builders.bakery(model, at, ranks)
	local look = tier(ranks)
	local wall = ({ C.paille, C.creme, C.brique })[look]
	local roof = ({ C.toit, C.rouge, C.bleu })[look]
	if look == 3 then
		-- Façade en briques : quelques-unes ressortent
		Bloc.part(model, Vector3.new(15, 8, 9), at(0, 4, 3), wall)
		for i = 1, 8 do
			local x = -6.3 + (i * 5 % 13)
			trinket(model, Vector3.new(1.2, 0.5, 0.16), at(x, 1.6 + (i * 3 % 8) * 0.75, -1.52), Palette.sombre(wall, (i % 3) * 0.09))
		end
	else
		plankWalls(model, 15, 8, 9, at(0, 4, 3), wall)
	end
	Bloc.timber(model, 15, 8, 9, at(0, 0, 3), C.boisSombre)
	stones(model, at(0, 0, -1.8), 15)
	Bloc.roof(model, 16.5, 4.5, 11, at(0, 8, 3), roof)

	door(model, at(-4, 2.3, -1.65), 2.8, 4.4)
	for _, x in { -5.6, -2.4 } do
		thin(model, Vector3.new(0.35, 4.7, 0.4), at(x, 2.35, -1.7), C.creme, WOOD)
	end
	Bloc.window(model, at(0.6, 3.6, -1.65), roof)
	Bloc.window(model, at(5, 3.6, -1.65), roof)

	-- Auvent rayé à festons, sur deux bras, et enseigne
	for i = 0, 6 do
		local color = if i % 2 == 0 then C.rouge else C.creme
		local x = -4.65 + i * 1.55
		thin(model, Vector3.new(1.55, 0.25, 3), at(x, 5.6, -2.8) * CFrame.Angles(math.rad(-20), 0, 0), color)
	end
	for _, x in { -5.6, 5.6 } do
		thin(model, Vector3.new(0.2, 0.2, 3), at(x, 4.9, -2.8) * CFrame.Angles(math.rad(14), 0, 0), C.fer, METAL)
	end
	thin(model, Vector3.new(4.5, 2.6, 0.25), at(0, 7.4, -1.62), C.boisSombre, WOOD)
	local sign = thin(model, Vector3.new(4, 2.2, 0.3), at(0, 7.4, -1.75), if look == 3 then C.jaune else C.creme, WOOD)
	Bloc.paint(sign, "🍞", Enum.NormalId.Front)
	for _, x in { -1.7, 1.7 } do
		trinket(model, Vector3.new(0.24, 0.24, 0.16), at(x, 7.4, -1.95), C.fer, METAL)
	end

	-- Un four, donc une cheminée fumante, par rang
	for i = 0, rank(ranks, "ovens") do
		local x = 5.4 - i * 3.6
		Bloc.box(model, Vector3.new(1.6, 5, 1.6), at(x, 11.5, 5), C.brique)
		trinket(model, Vector3.new(0.7, 0.35, 0.14), at(x - 0.3, 12.8, 4.17), Palette.sombre(C.brique, 0.18))
		trinket(model, Vector3.new(2, 0.4, 2), at(x, 14.1, 5), C.pierre, SLATE)
		smoke(trinket(model, Vector3.new(1.1, 0.3, 1.1), at(x, 14.45, 5), C.fer, SLATE))
	end
	hopper(model, at(-10, 0, 3), rank(ranks, "input"))
	storage(model, at(10.5, 0, 3), rank(ranks, "output"), C.boisClair)
	press(model, at(10.5, 0, -4), rank(ranks, "compactor"))
	flags(model, at(0, 12.4, 1), rank(ranks, "speed"), 10)
end

function builders.barn(model, at, ranks)
	local capacity = rank(ranks, "capacity")
	local width = 12 + capacity * 1.4
	local height = 7 + capacity * 0.8
	local rise = 4 + capacity * 0.4
	Bloc.part(model, Vector3.new(width + 1, 0.4, 11), at(0, 0.2, 2), C.pierre, SLATE)
	stones(model, at(0, 0, 7.3), width)
	-- Ouvert devant : on voit les caisses rangées
	boards(model, width, height, at(0, height / 2, 6.6), C.rouge)
	for _, x in { -width / 2, width / 2 } do
		boards(model, 9, height, at(x, height / 2, 2.5) * CFrame.Angles(0, math.pi / 2, 0), C.rouge)
		Bloc.part(model, Vector3.new(1, height, 1), at(x, height / 2, -2), C.creme, WOOD)
		Bloc.part(model, Vector3.new(1, height, 1), at(x, height / 2, 7), C.creme, WOOD)
		Bloc.box(model, Vector3.new(1.4, 0.9, 1.4), at(x, 0.45, -2), C.pierre, SLATE)
	end
	Bloc.part(model, Vector3.new(width + 1, 0.9, 0.9), at(0, height - 0.4, -2), C.creme, WOOD)

	-- Pignons en planches sous le toit brisé, avec la fenêtre du grenier
	for _, z in { -2, 6.6 } do
		for i = 1, 3 do
			local y = (i - 0.5) * rise / 3.3
			local t = y / rise
			local half = if t < 0.64 then width / 2 * (1 - 0.28 * t / 0.64) else width / 2 * 0.72 * (1 - t) / 0.36
			Bloc.part(model, Vector3.new(half * 2, rise / 3.3, 0.5), at(0, height + y, z), if i % 2 == 0 then C.rouge else C.rougeSombre, WOOD)
		end
	end
	barnRoof(model, width + 1.6, rise + 0.3, 11, at(0, height, 2), if capacity >= 3 then C.bleu else C.toit)
	Bloc.window(model, at(0, height + 1.75, -2.35))

	-- Grandes portes coulissées de part et d'autre, sur leur rail
	local tall = height - 1.3
	for _, side in { -1, 1 } do
		local leaf = at(side * (width / 2 - 1.6), 0.5 + tall / 2, -2.65)
		Bloc.planks(model, Vector3.new(2.4, tall, 0.25), leaf, C.boisClair)
		for _, y in { -tall / 2 + 0.3, tall / 2 - 0.3 } do
			thin(model, Vector3.new(2.5, 0.35, 0.14), leaf * CFrame.new(0, y, -0.2), C.creme, WOOD)
		end
		local brace = math.atan2(tall / 2 - 0.5, 2.1)
		local long = math.sqrt((tall / 2 - 0.5) ^ 2 + 2.1 ^ 2)
		for _, s in { -1, 1 } do
			thin(model, Vector3.new(long, 0.3, 0.1), leaf * CFrame.new(0, s * tall / 4, -0.2) * CFrame.Angles(0, 0, s * side * brace), C.creme, WOOD)
		end
		trinket(model, Vector3.new(0.18, 0.9, 0.24), leaf * CFrame.new(-side * 0.85, 0, -0.34), C.fer, METAL)
		-- Lanterne au-dessus de la porte
		local lamp = at(side * (width / 2 - 0.1), height - 1.5, -3.2)
		thin(model, Vector3.new(0.2, 0.2, 0.9), lamp * CFrame.new(0, 0.6, 0.4), C.fer, METAL)
		trinket(model, Vector3.new(0.55, 0.8, 0.55), lamp, C.lampe, Enum.Material.Neon)
		trinket(model, Vector3.new(0.85, 0.3, 0.85), lamp * CFrame.new(0, 0.52, 0), C.fer, METAL)
	end
	thin(model, Vector3.new(width - 0.6, 0.22, 0.22), at(0, height - 0.9, -2.7), C.fer, METAL)

	-- Bottes de paille ficelées : une de plus par rang
	for i = 1, 2 + capacity do
		local bale = at(-width / 2 - 2.5, 0.95 + ((i - 1) // 3) * 1.9, 5 - ((i - 1) % 3) * 2.6)
		Bloc.box(model, Vector3.new(2.4, 1.9, 2.3), bale, C.paille, nil, { arete = 0.25 })
		thin(model, Vector3.new(0.22, 1.98, 2.38), bale, C.cuir)
	end
	flags(model, at(0, height + rise * 0.8, 2), rank(ranks, "speed"), 8)

	-- Charrette à bras des porteurs
	local cart = rank(ranks, "cart")
	if cart > 0 then
		local x = width / 2 + 3
		local color = if cart >= 2 then C.turquoise else C.boisClair
		local material = if cart >= 2 then nil else WOOD
		Bloc.box(model, Vector3.new(3, 0.3, 4), at(x, 1.2, 1), color, material)
		for _, s in { -1, 1 } do
			Bloc.box(model, Vector3.new(0.3, 0.9, 4), at(x + s * 1.35, 1.75, 1), color, material)
			Bloc.box(model, Vector3.new(2.4, 0.9, 0.3), at(x, 1.75, 1 + s * 1.85), color, material)
			local wheel = at(x + s * 1.75, 1, 1) * CFrame.Angles(0, 0, math.rad(90))
			Bloc.cylinder(model, 0.45, 2, wheel, C.fer, METAL)
			Bloc.ghost(Bloc.cylinder(model, 0.7, 0.5, wheel, C.jaune))
			thin(model, Vector3.new(0.22, 0.22, 2.2), at(x + s * 0.9, 1.3, -1.9), C.boisSombre, WOOD)
		end
	end
end

----------------------------------------------------------------------------------------------------

-- owned : achats du joueur (certains employés ajoutent un détail au bâtiment)
function Batiments.build(parent: Instance, key: string, base: CFrame, ranks: Ranks, owned: any, scale: number): Model
	local model = Bloc.model(parent, key)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	builders[key](model, at, ranks, owned, scale)
	model.WorldPivot = base
	model:ScaleTo(scale)
	return model
end

-- Construit puis jette chaque bâtiment à plusieurs rangs, pour fabriquer toutes ses formes.
-- À appeler au démarrage, avant Formes.fermer().
function Batiments.chauffer()
	local bin = Instance.new("Folder")
	for key in builders do
		for _, level in { 0, 1, 99 } do
			local ranks: Ranks = {}
			for _, branch in Config.Trees[key] do
				ranks[branch.key] = math.min(level, #branch.costs)
			end
			Batiments.build(bin, key, CFrame.identity, ranks, { farmer = true }, 1)
		end
	end
	bin:Destroy()
end

-- Abri à véhicules, à l'entrée de la ferme
function Batiments.garage(parent: Instance, base: CFrame): Model
	local model = Bloc.model(parent, "Garage")
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	Bloc.part(model, Vector3.new(36, 0.5, 32), at(0, 0.1, 0), C.goudron)
	for _, x in { -15, -5, 5, 15 } do
		thin(model, Vector3.new(0.4, 0.05, 20), at(x, 0.38, -4), C.creme)
	end
	for _, x in { -16.5, 0, 16.5 } do
		for _, z in { 2, 14 } do
			Bloc.part(model, Vector3.new(0.9, 9, 0.9), at(x, 4.5, z), C.bois, WOOD)
			Bloc.box(model, Vector3.new(1.5, 0.9, 1.5), at(x, 0.75, z), C.pierre, SLATE)
		end
		thin(model, Vector3.new(0.6, 0.6, 12), at(x, 8.6, 8), C.boisSombre, WOOD)
	end
	for _, z in { 2, 14 } do
		thin(model, Vector3.new(34, 0.6, 0.6), at(0, 8.6, z), C.boisSombre, WOOD)
	end
	Bloc.roof(model, 36, 3.5, 16, at(0, 9, 8), C.rouge)
	return model
end

-- Bâtiment pas encore racheté : murs écroulés, planches et mauvaises herbes
function Batiments.ruin(parent: Instance, key: string, base: CFrame, scale: number): Model
	local model = Bloc.model(parent, key .. "Ruine")
	local random = Random.new(#key * 97 + string.byte(key, 1))
	local function spot(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	-- Pans de mur : trois planches de hauteurs inégales
	for _, wall in { { -6, 6, 0 }, { -2, 6.5, 0 }, { 4, 6, 0 }, { -7, 3, 90 }, { 7, 2, 90 }, { 7, -2, 90 } } do
		local turn = spot(wall[1], 0, wall[2]) * CFrame.Angles(0, math.rad(wall[3]), 0)
		for i = -1, 1 do
			local height = random:NextNumber(0.8, 4)
			local tilt = CFrame.Angles(0, 0, random:NextNumber(-0.12, 0.12))
			local color = Palette.varie(random, C.vieuxBois, Palette.sombre(C.vieuxBois, 0.2))
			Bloc.part(model, Vector3.new(1.15, height, 0.6), turn * CFrame.new(i * 1.2, height / 2, 0) * tilt, color, WOOD)
		end
	end
	for _ = 1, 6 do
		local cf = spot(random:NextNumber(-6, 6), 0.4, random:NextNumber(-5, 5)) * CFrame.Angles(random:NextNumber(-0.15, 0.15), random:NextNumber(0, 6), random:NextNumber(-0.15, 0.15))
		thin(model, Vector3.new(random:NextNumber(3, 6), 0.3, 0.9), cf, C.vieuxBois, WOOD)
	end
	-- Pierres tombées du soubassement
	for _ = 1, 4 do
		local cf = spot(random:NextNumber(-7, 7), 0.35, random:NextNumber(-4, 6)) * CFrame.Angles(random:NextNumber(-0.25, 0.25), random:NextNumber(0, 6), 0)
		trinket(model, Vector3.new(1.6, 0.85, 0.55), cf, C.pierre, SLATE)
	end
	for _ = 1, 11 do
		Nature.weeds(model, spot(random:NextNumber(-9, 9), 0, random:NextNumber(-7, 7)).Position, random)
	end
	for _ = 1, 4 do
		Nature.rock(model, spot(random:NextNumber(-8, 8), 0, random:NextNumber(-6, 6)).Position, random)
	end
	model.WorldPivot = base
	model:ScaleTo(math.min(scale, 1.8))
	return model
end

-- Parcelle pas encore défrichée
function Batiments.fallow(parent: Instance, center: CFrame, size: number, seed: number): Model
	local model = Bloc.model(parent, "Friche")
	local random = Random.new(seed)
	local ground = Bloc.part(model, Vector3.new(size, 0.1, size), center * CFrame.new(0, 0.06, 0), Palette.sombre(C.herbe, 0.12))
	ground.CastShadow = false
	local half = size / 2 - 2
	for _ = 1, 22 do
		Nature.weeds(model, (center * CFrame.new(random:NextNumber(-half, half), 0, random:NextNumber(-half, half))).Position, random)
	end
	local function somewhere(): Vector3
		return (center * CFrame.new(random:NextNumber(-half, half), 0, random:NextNumber(-half, half))).Position
	end
	for _ = 1, 5 do
		Nature.rock(model, somewhere(), random)
	end
	-- Terre retournée par endroits, souches, tronc couché et piquets de la future parcelle
	for i = 1, 7 do
		Bloc.ghost(Bloc.cylinder(model, 0.02, random:NextNumber(4, 9), CFrame.new(somewhere() + Vector3.new(0, 0.11 + i * 0.004, 0)), C.terre, GROUND))
	end
	for _ = 1, 2 do
		Decor.stump(model, somewhere(), random)
	end
	Decor.log(model, somewhere(), random)
	local edge = size / 2
	for _, x in { -edge, 0, edge } do
		for _, z in { -edge, 0, edge } do
			if x ~= 0 or z ~= 0 then
				local stake = center * CFrame.new(x, 0, z)
				trinket(model, Vector3.new(0.4, 1.5, 0.4), stake * CFrame.new(0, 0.75, 0), C.bois, WOOD)
				trinket(model, Vector3.new(0.52, 0.3, 0.52), stake * CFrame.new(0, 1.4, 0), C.rouge)
			end
		end
	end
	for turn = 0, 3 do
		thin(model, Vector3.new(size, 0.08, 0.08), center * CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 1.15, edge), C.creme)
	end
	return model
end

return Batiments
