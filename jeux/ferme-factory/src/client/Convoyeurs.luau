-- Ce qui avance sur les convoyeurs (tag « Convoyeur ») : les caisses de l'article porté, les tasseaux du tapis et les poulies
-- des moteurs, dessinés sur chaque appareil. Le serveur dit seulement le chemin fait par le tapis et s'il tourne (attributs
-- Avance, Depuis et Active) : tous les joueurs voient la même chose, et à l'arrêt tout reste en place. De loin ou hors du champ,
-- les caisses avancent moins souvent ; elles ne disparaissent que très loin, ou sous terre. Deux tapis qui se séparent à un
-- aiguillage sont dessinés ensemble : le bras envoie chaque caisse d'un côté ou de l'autre (voir shared/Aiguillage).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Aiguillage = require(ReplicatedStorage.Shared.Aiguillage)
local Config = require(ReplicatedStorage.Shared.Config)
local Tapis = require(ReplicatedStorage.Shared.Convoyeurs)
local Regard = require(script.Parent.Regard)

local Convoyeurs = {}

local AWAY = CFrame.new(0, -500, 0) -- là où attendent les objets qui ne servent pas
local SIDEWAYS = CFrame.Angles(0, math.rad(90), 0) -- une caisse avance de côté : on voit ses logos des deux bords
local REST = Regard.REPOS -- au loin, une image sur six
local SHADE = 10 -- une caisse et son ombre, du haut d'un pont
local PAS = 0.5 -- studs entre deux points relevés le long d'un tapis
local TUNNEL = 3.6 -- d'aussi loin dans la bouche du tunnel, on devine encore ce qui passe
local INSIDE = 1.35 -- à chaque bout, une caisse n'apparaît qu'une fois tout entière dans son carter
local HUM = Config.Ambience.belt -- son ronron
local PULLEY = 0.9 -- rayon d'une poulie, plus grand que nature : l'œil suit ses rayons
local CLEAT = 0.8 -- un tasseau ne dépasse pas du bout de son tapis
local TRAVERS = math.rad(45) -- le bras de l'aiguillage, quand il pousse de côté

-- Un objet du tapis, en quelques pièces. at : à quelle distance du départ il est posé ; far : il est loin ou hors du champ, on le
-- bouge moins souvent ; away : il est rangé
type Thing = { parts: { BasePart }, offsets: { CFrame }, rim: BasePart?, number: number, at: number, far: boolean, away: boolean }
type Belt = {
	model: Instance,
	folder: Folder,
	base: CFrame,
	trace: Tapis.Trace,
	start: number, -- à partir d'où l'on voit ses caisses : une dérivation n'a pas de carter à son départ
	path: { CFrame }, -- le tapis tous les PAS studs, dans le repère de la ferme
	rank: number, -- à quelle image on s'en occupe, s'il est au repos
	late: number, -- secondes écoulées depuis la dernière fois
	buried: { { number } },
	low: Vector3, -- le volume qui contient tout le tapis
	high: Vector3,
	middle: Vector3, -- et la boule
	reach: number,
	item: string,
	crates: { Thing },
	cleats: { Thing },
	pulleys: { { part: BasePart, rest: CFrame, from: CFrame, side: number } }?,
	way: number?, -- le chemin fait par le tapis, tel qu'on le montre
	newest: number,
	turned: number, -- et là où en sont les poulies
	noise: Sound?, -- son ronron, une fois qu'on l'a entendu
	partage: Partage?, -- sa dérivation, dessinée avec lui
	shared: boolean, -- il est lui-même la dérivation d'un autre
}
-- Un tapis et sa dérivation, side. trunk : le chemin fait par leur partie commune ; crates : le dessin de chaque caisse en route,
-- free : ceux qui attendent ; cleats : les tasseaux du tronc, puis de chaque tapis d'après ; arm : le bras, swing : de 0, rangé, à 1
type Partage = {
	side: Belt,
	plan: Aiguillage.Plan,
	etat: Aiguillage.Etat?,
	trunk: number?,
	crates: { [Aiguillage.Objet]: Thing },
	free: { Thing },
	cleats: { { Thing } },
	arm: { { part: BasePart, rest: CFrame, from: CFrame } },
	swing: number,
	low: Vector3, -- le volume et la boule des deux tapis
	high: Vector3,
	middle: Vector3,
	reach: number,
}

-- aside : comment il est tourné sur le tapis
local function thing(template: Model, parent: Instance, aside: CFrame): Thing
	local parts, offsets, rim = {}, {}, nil
	for _, child in template:GetChildren() do
		if child:IsA("BasePart") then
			local part = child:Clone()
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CFrame = AWAY
			part.Parent = parent
			table.insert(parts, part)
			table.insert(offsets, aside * child.CFrame) -- le modèle attend à l'origine du monde, comme posé sur un tapis
			if child.Name == "Rarete" then
				rim = part
			end
		end
	end
	return { parts = parts, offsets = offsets, rim = rim, number = -1, at = -1, far = false, away = true }
end

-- Le tapis relevé d'avance : retrouver sa place sur le tracé à chaque image coûterait bien plus
local ways: { [string]: { CFrame } } = {}
local function relever(key: string, trace: Tapis.Trace): { CFrame }
	local list = ways[key]
	if not list then
		list = {}
		for i = 0, math.ceil(trace.length / PAS) do
			local at, sens = Tapis.lieu(trace, math.min(i * PAS, trace.length))
			local position = Vector3.new(at[1], at[2], at[3])
			list[i + 1] = CFrame.lookAt(position, position + Vector3.new(sens[1], sens[2], sens[3]))
		end
		ways[key] = list
	end
	return list
end

-- Le tapis sur ce morceau de chemin est-il sous terre ?
local function hidden(belt: Belt, distance: number): boolean
	for _, stretch in belt.buried do
		if distance > stretch[1] and distance < stretch[2] then
			return true
		end
	end
	return false
end

-- Suit le chemin annoncé par le serveur sans jamais reculer : un peu plus vite ou un peu moins vite, et d'un coup si l'écart
-- est grand
local function follow(way: number?, target: number, active: boolean, dt: number): number
	local look = Config.BeltLook
	if not way or math.abs(target - way) > look.gap then
		return target
	elseif active then
		return way + dt * look.speed * math.clamp(1 + (target - way) * 0.6, 0.4, 1.6)
	end
	return math.max(way, math.min(target, way + dt * look.speed))
end

function Convoyeurs.start(ctx: any)
	local look = Config.BeltLook
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local near, far = table.unpack(if phone then look.phone else look.view)
	local rarities = {}
	for i, rarity in Config.Rarities do
		rarities[i] = Color3.fromRGB(rarity.color[1], rarity.color[2], rarity.color[3])
	end
	local root = Instance.new("Folder")
	root.Name = "SurConvoyeurs"
	root.Parent = workspace
	local belts: { [Instance]: Belt } = {}
	local laid = 0 -- tapis reçus

	-- Rapproche chaque dérivation du tapis dont elle part, dans la même ferme
	local function link()
		for _, belt in belts do
			local from = Config.Belts[belt.folder.Name].fork
			belt.shared = false
			for _, trunk in belts do
				if from and trunk.folder.Name == from and trunk.base == belt.base then
					belt.shared = true
					if not trunk.partage or trunk.partage.side ~= belt then
						local low, high = trunk.low:Min(belt.low), trunk.high:Max(belt.high)
						trunk.partage = {
							side = belt,
							plan = Aiguillage.plan(Config, belt.folder.Name) :: Aiguillage.Plan,
							etat = nil,
							trunk = nil,
							crates = {},
							free = {},
							cleats = {},
							arm = {},
							swing = 0,
							low = low,
							high = high,
							middle = (low + high) / 2,
							reach = (high - low).Magnitude / 2 + SHADE,
						}
					end
				end
			end
		end
	end
	local function track(model: Instance)
		local key = model:GetAttribute("Key") :: string?
		local base = model:GetAttribute("Base") :: CFrame?
		if not key or not base or not Config.Belts[key] or belts[model] then
			return
		end
		local trace = Tapis.trace(Config, key)
		local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, point in trace.points do
			local at = base * Vector3.new(point[1], point[2], point[3])
			low, high = low:Min(at), high:Max(at)
		end
		local folder = Instance.new("Folder")
		folder.Name = key
		folder.Parent = root
		laid += 1
		belts[model] = {
			model = model,
			folder = folder,
			base = base,
			trace = trace,
			start = if Config.Belts[key].fork then 0 else INSIDE,
			path = {},
			rank = laid,
			late = 0,
			buried = Tapis.enterre(Config, trace, TUNNEL),
			low = low,
			high = high,
			middle = (low + high) / 2,
			reach = (high - low).Magnitude / 2 + SHADE,
			item = Config.Belts[key].item,
			crates = {},
			cleats = {},
			way = nil,
			newest = -1,
			turned = 0,
			noise = nil,
			partage = nil,
			shared = false,
		}
		link()
	end
	local function forget(model: Instance)
		if belts[model] then
			for _, belt in belts do
				if belt.partage and belt.partage.side == belts[model] then
					belt.partage = nil
					belt.newest = -1
				end
			end
			belts[model].folder:Destroy()
			belts[model] = nil
			link()
		end
	end
	CollectionService:GetInstanceAddedSignal("Convoyeur"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Convoyeur"):Connect(forget)
	for _, model in CollectionService:GetTagged("Convoyeur") do
		track(model)
	end

	-- Les objets d'un tapis sont fabriqués la première fois qu'on s'en approche
	local function fill(belt: Belt): boolean
		if #belt.crates > 0 then
			return true
		end
		local templates = ReplicatedStorage:FindFirstChild("ObjetsPorteurs")
		local crate, cleat = templates and templates:FindFirstChild("Tapis." .. belt.item), templates and templates:FindFirstChild("Tapis.tasseau")
		if not crate or not cleat then
			return false
		end
		belt.path = relever(belt.folder.Name, belt.trace)
		for i = 1, math.floor(belt.trace.length / look.gap) + 1 do
			belt.crates[i] = thing(crate :: Model, belt.folder, SIDEWAYS)
			belt.cleats[i] = thing(cleat :: Model, belt.folder, CFrame.identity)
		end
		local pulleys = {}
		for _, part in belt.model:GetChildren() do
			if part.Name == "Poulie" and part:IsA("BasePart") then
				table.insert(pulleys, { part = part, rest = part:GetPivot(), from = part.PivotOffset:Inverse(), side = (part:GetAttribute("Side") :: number?) or 1 })
			end
		end
		belt.pulleys = pulleys
		return true
	end

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local eye = Vector3.zero

	-- Un tapis qui tourne ronronne, de l'endroit le plus proche de l'œil
	local function hum(belt: Belt, active: boolean)
		local heard = active and (eye - eye:Max(belt.low):Min(belt.high)).Magnitude < HUM.range
		local noise = belt.noise
		if not noise then
			if not heard then
				return
			end
			local spot = Instance.new("Part")
			spot.Name = "Ronron"
			spot.Size = Vector3.one
			spot.Transparency = 1
			spot.Anchored = true
			spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.CastShadow = false, false, false, false
			spot.Parent = belt.folder
			noise = ctx.near("Tapis", HUM, spot) :: Sound
			belt.noise = noise
		end
		if heard then
			local best, least = eye, math.huge
			local from: Vector3? = nil
			for _, point in belt.trace.points do
				local to = belt.base * Vector3.new(point[1], point[2], point[3])
				local start = from or to
				local along = to - start
				local at = start + along * math.clamp((eye - start):Dot(along) / math.max(along:Dot(along), 1e-6), 0, 1)
				if (at - eye).Magnitude < least then
					best, least = at, (at - eye).Magnitude
				end
				from = to
			end
			(noise.Parent :: BasePart).Position = best
		end
		if noise.Playing ~= heard then
			noise.Playing = heard
		end
	end

	-- Pose un objet à cette distance du départ. turn : c'est son tour, même loin
	local function place(belt: Belt, object: Thing, distance: number, turn: boolean)
		if object.far and not turn then
			return
		end
		local cf: CFrame? = nil
		if distance >= belt.start and distance <= belt.trace.length - INSIDE and not hidden(belt, distance) then
			local step = distance / PAS
			local i = step // 1
			local at = belt.base * belt.path[i + 1]:Lerp(belt.path[i + 2], step - i)
			local away = (at.Position - eye).Magnitude
			object.far = away > near or not Regard.voit(at.Position, SHADE)
			if away <= far then
				cf = at
			end
		else
			object.far = false
		end
		if (cf == nil) == object.away and (object.away or object.at == distance) then
			return -- il y est déjà
		end
		object.away, object.at = cf == nil, distance
		for i, part in object.parts do
			table.insert(parts, part)
			table.insert(frames, if cf then cf * object.offsets[i] else AWAY)
		end
	end

	-- Le chemin fait par un tapis, tel qu'on le montre, s'il tourne, et s'il a fallu le reprendre d'un coup. what : "" pour lui-même,
	-- "Tronc" pour la partie qu'il partage avec sa dérivation
	local function advance(model: Instance, what: string, before: number?, late: number, now: number): (number, boolean, boolean)
		local active = model:GetAttribute(what .. "Active") == true
		local target = Tapis.avance((model:GetAttribute(what .. "Avance") :: number?) or 0, (model:GetAttribute(what .. "Depuis") :: number?) or now, active, now, look.speed)
		return follow(before, target, active, late), active, not before or math.abs(target - before) > look.gap
	end

	local function turnPulleys(belt: Belt, way: number)
		if belt.pulleys and way ~= belt.turned then
			belt.turned = way
			for _, pulley in belt.pulleys do
				if Regard.voit(pulley.rest.Position, PULLEY) then
					table.insert(parts, pulley.part)
					table.insert(frames, pulley.rest * CFrame.Angles(-pulley.side * (way / PULLEY) % (2 * math.pi), 0, 0) * pulley.from)
				end
			end
		end
	end

	local function paint(crate: Thing, model: Instance)
		if crate.rim then
			crate.rim.Color = rarities[(model:GetAttribute("Rang") :: number?) or 1] or rarities[1]
		end
	end

	local count = 0

	-- Un tapis et sa dérivation, ensemble. Mêmes règles que pour un tapis seul (voir plus bas)
	local function split(belt: Belt, partage: Partage, now: number, turn: boolean, calm: boolean, gone: boolean)
		local side, late = partage.side, belt.late
		local trunkBefore, wayBefore, sideBefore = partage.trunk, belt.way, side.way
		local trunk, trunkActive, a = advance(belt.model, "Tronc", trunkBefore, late, now)
		local way, active, b = advance(belt.model, "", wayBefore, late, now)
		local sideWay, sideActive, c = advance(side.model, "", sideBefore, late, now)
		partage.trunk, belt.way, side.way, belt.late = trunk, way, sideWay, 0
		if turn then
			hum(belt, trunkActive)
			hum(side, sideActive)
		end
		if gone and #belt.crates == 0 or not fill(belt) or not fill(side) then
			partage.etat = nil
			return
		end
		local plan = partage.plan
		local suites, actives = { way, sideWay }, { active, sideActive }
		local etat = partage.etat
		if not etat or a or b or c then
			-- On les découvre, ou ils ont bougé d'un coup : tout est remis en place
			local crates = {}
			for _, line in { belt, side } do
				for _, crate in line.crates do
					place(line, crate, -1, true)
					table.insert(crates, crate)
				end
			end
			partage.free = crates
			partage.crates = {}
			if #partage.cleats == 0 then
				local cleats = {}
				for _, line in { belt, side } do
					table.move(line.cleats, 1, #line.cleats, #cleats + 1, cleats)
				end
				local lengths = { plan.fourche.suite, plan.longueurs[1] - plan.fourche.suite, plan.longueurs[2] - plan.fourche.bord }
				local from = 0
				for k, length in lengths do
					local n = length // look.gap + 1
					partage.cleats[k] = table.move(cleats, from + 1, from + n, 1, {})
					from += n
				end
				for k = from + 1, #cleats do
					place(belt, cleats[k], -1, true)
				end
				for _, part in side.model:GetDescendants() do
					if part.Name == "Bras" and part:IsA("BasePart") then
						table.insert(partage.arm, { part = part, rest = part:GetPivot(), from = part.PivotOffset:Inverse() })
					end
				end
			end
			etat = Aiguillage.nouveau(plan, trunk, suites)
			partage.etat = etat
		end
		local current = etat :: Aiguillage.Etat
		local still = trunk == trunkBefore and way == wayBefore and sideWay == sideBefore
		if still and not turn then
			return
		end
		for _, objet in Aiguillage.avance(plan, current, trunk, suites, actives) do
			local crate = partage.crates[objet]
			if crate then
				place(belt, crate, -1, true)
				table.insert(partage.free, crate)
				partage.crates[objet] = nil
			end
		end
		local all = calm or still
		for i, objet in current.objets do
			local crate = partage.crates[objet] or table.remove(partage.free)
			if crate then
				if not partage.crates[objet] then
					partage.crates[objet] = crate
					paint(crate, if active or not sideActive then belt.model else side.model)
				end
				local trace, distance = Aiguillage.place(plan, current, objet, trunk, suites)
				place(if trace == Aiguillage.COTE then side else belt, crate, distance, all or (count + i) % REST == 0)
			end
		end
		-- Les tasseaux de chaque morceau vont avec lui ; sur le tronc, à mi-chemin entre deux caisses
		local function lay(line: Belt, cleats: { Thing }, progress: number, from: number, to: number)
			for i, cleat in cleats do
				local distance = from + (progress - from) % look.gap + (i - 1) * look.gap
				place(line, cleat, if distance <= to then distance else -1, all or (count + i) % REST == 0)
			end
		end
		lay(belt, partage.cleats[1], trunk + look.gap / 2, CLEAT, plan.fourche.suite - CLEAT)
		lay(belt, partage.cleats[2], Aiguillage.chemin(current, Aiguillage.DROIT, suites), plan.fourche.suite + CLEAT, plan.longueurs[1])
		lay(side, partage.cleats[3], Aiguillage.chemin(current, Aiguillage.COTE, suites), plan.fourche.bord + CLEAT, plan.longueurs[2])
		if not gone then
			turnPulleys(belt, trunk)
			turnPulleys(side, sideWay)
		end
		-- Le bras bascule d'un côté à l'autre
		local goal = if Aiguillage.bras(current) == Aiguillage.COTE then 1 else 0
		if partage.swing ~= goal then
			local step = late / look.fork.swing
			partage.swing = math.clamp(goal, partage.swing - step, partage.swing + step)
			local t = partage.swing
			for _, arm in partage.arm do
				table.insert(parts, arm.part)
				table.insert(frames, arm.rest * CFrame.Angles(0, -TRAVERS * t * t * (3 - 2 * t), 0) * arm.from)
			end
		end
	end

	RunService.Heartbeat:Connect(function(dt)
		table.clear(parts)
		table.clear(frames)
		eye = Regard.suivre()
		count += 1
		local now = workspace:GetServerTimeNow()
		for model, belt in belts do
			if belt.shared then
				continue -- dessinée avec le tapis dont elle part
			end
			-- Un tapis entier au loin ou hors du champ n'est regardé que de temps en temps
			belt.late += dt
			local turn = (count + belt.rank) % REST == 0
			local volume = belt.partage or belt
			local away = (eye - eye:Max(volume.low):Min(volume.high)).Magnitude
			local calm = away > near or not Regard.voit(volume.middle, volume.reach)
			if calm and not turn then
				continue
			end
			local gone = away > far
			if belt.partage then
				split(belt, belt.partage, now, turn, calm, gone)
				continue
			end
			local before = belt.way
			local way, active = advance(model, "", before, belt.late, now)
			belt.way, belt.late = way, 0
			if turn then
				hum(belt, active)
			end
			if gone and #belt.crates == 0 or not fill(belt) then
				continue
			end
			-- À l'arrêt, rien ne bouge : on regarde seulement de temps en temps ce qui sort de la vue. En marche, chaque objet
			-- lointain a son tour, pour que toutes les images se valent
			local still = way == before
			if still and not turn then
				continue
			end
			local all = calm or still
			local pool = #belt.crates
			local newest, oldest = Tapis.poses(way, belt.trace.length, look.gap)
			-- Chaque nouvelle caisse prend la couleur de la rareté portée à ce moment
			if newest ~= belt.newest then
				for n = math.max(oldest, belt.newest + 1), newest do
					local crate = belt.crates[n % pool + 1]
					crate.number = n
					paint(crate, model)
				end
				belt.newest = newest
			end
			for i, crate in belt.crates do
				place(belt, crate, if crate.number >= oldest then way - crate.number * look.gap else -1, all or (count + i) % REST == 0)
			end
			for i, cleat in belt.cleats do
				place(belt, cleat, way % look.gap + (i - 1.5) * look.gap, all or (count + i) % REST == 0)
			end
			if not gone then
				turnPulleys(belt, way)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Convoyeurs
