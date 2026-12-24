-- Ce qui avance sur les convoyeurs (tag « Convoyeur ») : les caisses de l'article porté, les tasseaux du tapis et les poulies
-- des moteurs, dessinés sur chaque appareil. Le serveur dit seulement le chemin fait par le tapis et s'il tourne (attributs
-- Avance, Depuis et Active) : tous les joueurs voient la même chose, et à l'arrêt tout reste en place. De loin ou hors du champ,
-- les caisses avancent moins souvent ; elles ne disparaissent que très loin, ou sous terre.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

-- Un objet du tapis, en quelques pièces. at : à quelle distance du départ il est posé ; far : il est loin ou hors du champ, on le
-- bouge moins souvent ; away : il est rangé
type Thing = { parts: { BasePart }, offsets: { CFrame }, rim: BasePart?, number: number, at: number, far: boolean, away: boolean }
type Belt = {
	model: Instance,
	folder: Folder,
	base: CFrame,
	trace: Tapis.Trace,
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
		}
	end
	local function forget(model: Instance)
		if belts[model] then
			belts[model].folder:Destroy()
			belts[model] = nil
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
		if distance >= INSIDE and distance <= belt.trace.length - INSIDE and not hidden(belt, distance) then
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

	local count = 0
	RunService.Heartbeat:Connect(function(dt)
		table.clear(parts)
		table.clear(frames)
		eye = Regard.suivre()
		count += 1
		local now = workspace:GetServerTimeNow()
		for model, belt in belts do
			-- Un tapis entier au loin ou hors du champ n'est regardé que de temps en temps
			belt.late += dt
			local turn = (count + belt.rank) % REST == 0
			local away = (eye - eye:Max(belt.low):Min(belt.high)).Magnitude
			local calm = away > near or not Regard.voit(belt.middle, belt.reach)
			if calm and not turn then
				continue
			end
			local active = model:GetAttribute("Active") == true
			local target = Tapis.avance((model:GetAttribute("Avance") :: number?) or 0, (model:GetAttribute("Depuis") :: number?) or now, active, now, look.speed)
			local before = belt.way
			local way = follow(before, target, active, belt.late)
			belt.way, belt.late = way, 0
			if turn then
				hum(belt, active)
			end
			local gone = away > far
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
				local rank = (model:GetAttribute("Rang") :: number?) or 1
				for n = math.max(oldest, belt.newest + 1), newest do
					local crate = belt.crates[n % pool + 1]
					crate.number = n
					if crate.rim then
						crate.rim.Color = rarities[rank] or rarities[1]
					end
				end
				belt.newest = newest
			end
			for i, crate in belt.crates do
				place(belt, crate, if crate.number >= oldest then way - crate.number * look.gap else -1, all or (count + i) % REST == 0)
			end
			for i, cleat in belt.cleats do
				place(belt, cleat, way % look.gap + (i - 1.5) * look.gap, all or (count + i) % REST == 0)
			end
			if belt.pulleys and not gone and way ~= belt.turned then
				belt.turned = way
				for _, pulley in belt.pulleys do
					if Regard.voit(pulley.rest.Position, PULLEY) then
						table.insert(parts, pulley.part)
						table.insert(frames, pulley.rest * CFrame.Angles(-pulley.side * (way / PULLEY) % (2 * math.pi), 0, 0) * pulley.from)
					end
				end
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Convoyeurs
