-- Les petites bêtes du décor, autour du joueur : canards et poissons des mares, moineaux qui picorent, papillons qui vont de
-- fleur en fleur, abeilles autour des ruches. Dessins : Bestiaire ; réglages : Config.Wildlife. La nuit et sous la pluie,
-- les moineaux, les papillons et les abeilles se cachent ; les canards dorment la nuit et se moquent de la pluie.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Ronde = require(ReplicatedStorage.Shared.Ronde)
local Bestiaire = require(script.Parent.Bestiaire)
local Figurine = require(script.Parent.Figurine)
local Regard = require(script.Parent.Regard)
local UI = require(script.Parent.Composants)

local Faune = {}

local SET = Config.Wildlife
local V, CF = Vector3.new, CFrame.new
local rad, rgb = math.rad, UI.rgb
local PHONE = UserInputService.TouchEnabled
local VIEW = if PHONE then SET.view.phone else SET.view.computer
local FLAT = V(1, 0, 1)
local REST = 0.1 -- secondes entre deux images d'un groupe hors du champ

-- Ce que chaque groupe reçoit à chaque image. seconds : temps depuis l'ouverture du serveur, le même pour tous les joueurs ;
-- me : où est le joueur ; awake : il fait jour, il ne pleut pas ; parts, frames : ce qui bouge
type Instant = { dt: number, seconds: number, eye: Vector3, me: Vector3, awake: boolean, night: boolean, parts: { BasePart }, frames: { CFrame } }

local function toward(from: Vector3, to: Vector3, most: number): Vector3
	local gap = to - from
	return if gap.Magnitude <= most then to else from + gap.Unit * most
end

local function turn(from: number, to: number, rate: number, dt: number): number
	return from + ((to - from + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-rate * dt))
end

local function approach(from: number, to: number, rate: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-rate * dt))
end

-- Le cap qui regarde dans cette direction
local function heading(along: Vector3): number
	return math.atan2(-along.X, -along.Z)
end

----------------------------------------------------------------------------------------------------
-- Une mare : deux parents, leurs canetons et un poisson qui saute

local LOOP = Ronde.new(SET.ducks.loop)
local SWIM = 2.6 -- studs par seconde, au plus : quand ils rejoignent leur ronde ou leur nid

type Canard = { bete: Bestiaire.Bete, small: boolean, behind: number, nest: Vector3, rank: number, at: Vector3?, yaw: number, speed: number, sleep: number, dip: number }

local function mare(folder: Instance, mark: BasePart, ctx: any): (Instant) -> ()
	local ducks = SET.ducks
	local origin = mark.CFrame
	local flock: { Canard } = {}
	local nest = V(ducks.nest[1], 0, ducks.nest[2])
	local function add(name: string, behind: number, place: Vector3)
		table.insert(flock, { bete = Bestiaire.canard(nil, name), small = name == "caneton", behind = behind, nest = nest + place, rank = #flock, at = nil, yaw = 0, speed = 0, sleep = 0, dip = 0 })
	end
	-- La nuit : les petits contre le flanc de leur mère, le père de l'autre côté
	add("cane", 0, V(0, 0, 0))
	for i = 1, ducks.young do
		add("caneton", 0.5 + i * ducks.gap, V(1.3 + (i % 2) * 0.15, 0, (i - 2) * 1.05 + 0.1))
	end
	add("canard", LOOP.length * 0.45, V(-2.6, 0, -0.5))
	local fish = Bestiaire.seul(nil, "poisson")
	local splash = Instance.new("Part")
	splash.Name = "Gerbe"
	splash.Size = V(0.8, 0.1, 0.8)
	splash.Transparency = 1
	splash.Anchored = true
	splash.CanCollide, splash.CanQuery, splash.CanTouch = false, false, false
	local drops = UI.make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Palette.clair(Palette.couleurs.eau, 0.6)),
		Size = NumberSequence.new(0.3, 0.05),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(4, 7),
		SpreadAngle = Vector2.new(34, 34),
		Acceleration = V(0, -26, 0),
		LightEmission = 0.2,
		Enabled = false,
		Parent = splash,
	})
	local plouf = ctx.near("Plouf", Config.Ambience.splash, splash, "effects")
	local shown, leap = false, 0
	-- Dans l'air ou non, à l'image d'avant : l'eau jaillit quand il sort et quand il retombe
	local flying = false

	return function(now)
		local near = (origin.Position - now.eye).Magnitude < VIEW
		if near ~= shown then
			shown = near
			for _, duck in flock do
				duck.at = nil
				duck.bete.model.Parent = if near then folder else nil
			end
			splash.Parent = if near then folder else nil
			fish.model.Parent = nil
		end
		if not near then
			return
		end
		local travelled, push = Ronde.advance(now.seconds, ducks.move, ducks.pause, ducks.stride)
		for _, duck in flock do
			local x, z, dx, dz = Ronde.at(LOOP, travelled - duck.behind)
			local goal = if now.night then duck.nest else V(x, 0, z)
			local before = duck.at or goal
			local at = if duck.at then toward(before, goal, SWIM * now.dt) else goal
			local moved = at - before
			local speed = moved.Magnitude / math.max(now.dt, 1e-3)
			duck.at = at
			local yaw = if speed > 0.25 then heading(moved) else heading(V(dx, 0, dz))
			if now.night and speed <= 0.25 then
				yaw = duck.rank * 1.3
			end
			duck.yaw = if duck.sleep == 0 and duck.speed == 0 then yaw else turn(duck.yaw, yaw, 5, now.dt)
			duck.speed = approach(duck.speed, math.clamp(speed / 1.6, 0, 1), 6, now.dt)
			duck.sleep = approach(duck.sleep, if now.night and speed < 0.25 then 1 else 0, 1.5, now.dt)
			-- Arrêté, il plonge la tête, chacun à son tour
			local rest = now.seconds % (ducks.move + ducks.pause) - ducks.move - duck.rank * 0.5
			local turnOf = (now.seconds // (ducks.move + ducks.pause) + duck.rank) % 2 == 0
			local dive = rest > 0 and rest < 2.4 and turnOf and push < 0.05 and not now.night
			duck.dip = math.clamp(duck.dip + (if dive then now.dt else -now.dt) * 2.2, 0, 1)
			local dip = duck.dip
			local clock = now.seconds + duck.rank * 2.3
			local base = origin * CF(at) * CFrame.Angles(0, duck.yaw, 0)
			local look = math.sin(clock * 0.7) * 24 * (1 - duck.speed)
			Figurine.poser(duck.bete.pieces, Bestiaire.nager(base, duck.small, clock, duck.speed, dip * dip * (3 - 2 * dip), duck.sleep, look), now.parts, now.frames)
		end
		-- Le poisson
		local jump = SET.fish
		local number = math.floor(now.seconds / jump.every)
		local t = (now.seconds - number * jump.every) / jump.seconds
		local air = t < 1 and not now.night
		if air then
			local spot = jump.spots[(number * 7 + math.floor(origin.X)) % #jump.spots + 1]
			local start = origin * CF(spot[1], 0, spot[2]) * CFrame.Angles(0, rad(spot[3]), 0)
			local pitch = math.atan2(jump.height * 4 * (1 - 2 * t), jump.reach)
			fish.model.Parent = folder
			Figurine.poser(fish.pieces, { corps = start * CF(0, jump.height * 4 * t * (1 - t) - 0.2, -jump.reach * t) * CFrame.Angles(pitch, 0, math.sin(t * 20) * 0.2) }, now.parts, now.frames)
			leap = t
			if not flying then
				splash.CFrame = start
				drops:Emit(10)
			end
		elseif flying then
			fish.model.Parent = nil
			if leap > 0.5 then
				splash.CFrame *= CF(0, 0, -jump.reach)
				drops:Emit(14)
				plouf:Play()
			end
		end
		flying = air
	end
end

----------------------------------------------------------------------------------------------------
-- Les abeilles d'un groupe de ruches

local function ruche(folder: Instance, mark: BasePart): (Instant) -> ()
	local origin = mark.CFrame
	local bees: { Bestiaire.Bete } = {}
	for i = 1, SET.bees.count do
		bees[i] = Bestiaire.seul(nil, "abeille")
	end
	-- Des ruches aux fleurs, chacune sa boucle
	local function place(i: number, t: number): Vector3
		local c = t * (0.8 + i * 0.07) + i * 2.4
		return V(math.sin(c) * 2.6 + (i % 3 - 1) * 1.2, 1.7 + math.sin(c * 2.1 + i) * 0.6, -1.5 - math.cos(c * 1.3) * 1.7) + V(math.sin(t * 9 + i), math.sin(t * 11 + i * 2), math.cos(t * 10)) * 0.07
	end
	local shown = false
	return function(now)
		local near = now.awake and (origin.Position - now.eye).Magnitude < SET.bees.near
		if near ~= shown then
			shown = near
			for _, bee in bees do
				bee.model.Parent = if near then folder else nil
			end
		end
		if near then
			for i, bee in bees do
				local at, ahead = place(i, now.seconds), place(i, now.seconds + 0.12)
				Figurine.poser(bee.pieces, { corps = origin * CF(at) * CFrame.Angles(0, heading(ahead - at), 0) }, now.parts, now.frames)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Des moineaux qui picorent, sautillent, et s'envolent quand on approche

type Oiseau = { bete: Bestiaire.Bete, at: Vector3, from: Vector3, to: Vector3, hop: number, next: number, peck: number, yaw: number, face: number, clock: number, sky: Vector3 }

local function moineaux(folder: Instance, mark: BasePart, ctx: any): (Instant) -> ()
	local set = SET.sparrows
	local random = Random.new()
	local origin = mark.Position
	local birds: { Oiseau } = {}
	-- Un point du sol, à most studs de from au plus, où il ne gêne aucun autre ; nil s'il n'en trouve pas
	local function spot(me: Oiseau?, from: Vector3?, most: number): Vector3?
		for _ = 1, 8 do
			local a, r = random:NextNumber(0, 6.28), math.sqrt(random:NextNumber()) * set.reach
			local at = origin + V(math.cos(a) * r, 0, math.sin(a) * r)
			if from then
				at = toward(V(from.X, origin.Y, from.Z), at, most)
			end
			local free = true
			for _, other in birds do
				free = free and (other == me or (other.to - at).Magnitude > set.apart)
			end
			if free then
				return at
			end
		end
		return nil
	end
	for i = 1, if PHONE then set.phone else set.count do
		local at = spot(nil, nil, 0) or origin
		birds[i] = { bete = Bestiaire.moineau(nil), at = at, from = at, to = at, hop = 1, next = i * 0.4, peck = 0, yaw = i * 1.7, face = i * 1.7, clock = i * 5.1, sky = Vector3.zero }
	end
	local wings = ctx.near("Envol", Config.Ambience.wings, mark, "effects")
	local shown = false
	local fly, gone = 0, 0 -- fly : de 0, au sol, à 1, au loin ; gone : secondes avant leur retour
	return function(now)
		local far = (origin - now.eye).Magnitude > VIEW
		-- Le joueur, à pied ou au volant, ou la nuit : tous s'envolent
		if not now.awake or ((now.me - origin) * FLAT).Magnitude < set.flee then
			if gone <= 0 then
				if fly == 0 and shown then
					wings:Play()
				end
				for _, bird in birds do
					local out = (bird.at - now.me) * FLAT
					local angle = math.atan2(out.Z, out.X) + random:NextNumber(-0.7, 0.7)
					bird.sky = V(math.cos(angle) * 34, random:NextNumber(18, 26), math.sin(angle) * 34)
					bird.from = bird.at
				end
			end
			gone = set.away
		end
		gone -= now.dt
		fly = math.clamp(fly + (if gone > 0 then now.dt / 2.2 else -now.dt / 3), 0, 1)
		local visible = not far and fly < 1
		if visible ~= shown then
			shown = visible
			for _, bird in birds do
				bird.bete.model.Parent = if visible then folder else nil
				-- Partis : ils se poseront ailleurs, bien au sol
				if fly == 1 then
					bird.to = spot(bird, nil, 0) or bird.to
					bird.from = bird.to
				end
			end
		end
		if not visible then
			return
		end
		for i, bird in birds do
			bird.clock += now.dt
			local lift, look, base = 0, 0, nil
			if fly > 0 then
				-- Un arc : il s'écarte de plus en plus vite ; au retour, il se pose en douceur
				local t = math.clamp(fly * 1.25 - i * 0.05, 0, 1)
				bird.peck = 0
				lift = math.min(1, t * 8)
				local at = bird.from + bird.sky * V(1, 0, 1) * t ^ 1.4 + V(0, bird.sky.Y * t, 0)
				local yaw = heading(if gone > 0 then bird.sky else -bird.sky)
				bird.at, bird.to, bird.hop = bird.from, bird.from, 1
				bird.yaw = turn(bird.yaw, yaw, 12, now.dt)
				bird.face = bird.yaw
				base = CF(at) * CFrame.Angles(0, bird.yaw, 0) * CFrame.Angles(rad((if gone > 0 then 24 else -10) * lift), 0, 0)
			else
				if bird.hop < 1 then
					bird.hop = math.min(1, bird.hop + now.dt / 0.22)
					bird.at = bird.from:Lerp(bird.to, bird.hop) + V(0, math.sin(bird.hop * math.pi) * 0.32, 0)
				elseif bird.clock > bird.next then
					-- Un petit saut, puis deux ou trois coups de bec
					bird.next = bird.clock + random:NextNumber(0.9, 2.6)
					local goal = spot(bird, bird.at, random:NextNumber(0.4, 0.9))
					if goal then
						bird.from, bird.to, bird.hop = bird.at, goal, 0
						bird.face = heading(goal - bird.from)
					end
				end
				bird.yaw = turn(bird.yaw, bird.face, 14, now.dt)
				local since = bird.next - bird.clock
				bird.peck = approach(bird.peck, if bird.hop == 1 and since > 0.35 and since < 1.5 then math.abs(math.sin(bird.clock * 9)) else 0, 22, now.dt)
				look = math.sin(bird.clock * 1.7) * 34 * (1 - bird.peck)
				base = CF(bird.at) * CFrame.Angles(0, bird.yaw, 0)
			end
			Figurine.poser(bird.bete.pieces, Bestiaire.voleter(base, bird.clock, bird.peck, lift, look), now.parts, now.frames)
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Les papillons, autour du joueur : ils vont de bouquet en bouquet

type Papillon = { bete: Bestiaire.Bete, from: Vector3, to: Vector3, t: number, long: number, rest: number, yaw: number, clock: number, shown: boolean }

local function papillons(folder: Instance): (Instant) -> ()
	local set = SET.butterflies
	local random = Random.new()
	local swarm: { Papillon } = {}
	for i = 1, if PHONE then set.phone else set.count do
		local bete = Bestiaire.papillon(nil, rgb(set.tints[(i - 1) % #set.tints + 1]))
		swarm[i] = { bete = bete, from = Vector3.zero, to = Vector3.zero, t = 1, long = 1, rest = i * 0.6, yaw = 0, clock = i * 3.3, shown = false }
	end
	-- Un bouquet au hasard à moins de reach studs, ou nil
	local function bloom(around: Vector3, reach: number): Vector3?
		local found, count = nil, 0
		for _, part in CollectionService:GetTagged("Bouquet") do
			if part:IsA("BasePart") and (part.Position - around).Magnitude < reach then
				count += 1
				if random:NextInteger(1, count) == 1 then
					found = part.Position + V(0, part.Size.Y / 2 + 0.08, 0)
				end
			end
		end
		return found
	end
	return function(now)
		for _, fly in swarm do
			fly.clock += now.dt
			if fly.shown and (not now.awake or (fly.from - now.me).Magnitude > set.reach * 1.6) then
				fly.shown = false
				fly.bete.model.Parent = nil
				fly.rest = random:NextNumber(0.5, 3)
			end
			if fly.t >= 1 then
				fly.rest -= now.dt
				if fly.rest <= 0 and now.awake then
					local goal = bloom(if fly.shown then fly.to else now.me, if fly.shown then set.reach * 0.5 else set.reach)
					fly.rest = random:NextNumber(set.rest[1], set.rest[2])
					if goal then
						if not fly.shown then
							-- Il arrive d'un peu plus loin, en hauteur
							fly.to = goal + V(random:NextNumber(-7, 7), random:NextNumber(5, 8), random:NextNumber(-7, 7))
							fly.shown = true
							fly.bete.model.Parent = folder
						end
						fly.from, fly.to, fly.t = fly.to, goal, 0
						fly.long = math.max((goal - fly.from).Magnitude, 1)
					end
				end
			end
			if fly.shown then
				local at, open = fly.to, 0.5 + 0.5 * math.sin(fly.clock * 1.6)
				if fly.t < 1 then
					fly.t = math.min(1, fly.t + now.dt * set.speed / fly.long)
					local t = fly.t
					local arc = 4 * t * (1 - t)
					-- Un vol hésitant : une cloche, des écarts et des sautillements
					at = fly.from:Lerp(fly.to, t) + V(math.sin(fly.clock * 2.3) * 0.9, math.min(3, fly.long * 0.18) + math.sin(fly.clock * 5) * 0.35, math.cos(fly.clock * 1.9) * 0.9) * arc
					open = 0.5 + 0.5 * math.sin(fly.clock * 24)
					fly.yaw = turn(fly.yaw, heading(fly.to - fly.from) + math.sin(fly.clock * 2.3) * 0.5, 6, now.dt)
				end
				Figurine.poser(fly.bete.pieces, Bestiaire.battre(CF(at) * CFrame.Angles(0, fly.yaw, 0) * CFrame.Angles(rad(12), 0, 0), open), now.parts, now.frames)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------

function Faune.start(ctx: any)
	local folder = Instance.new("Folder")
	folder.Name = "Faune"
	folder.Parent = workspace

	-- Un groupe par endroit marqué, dès qu'il arrive du serveur. wide : jusqu'où vont ses bêtes, en studs, même quand elles
	-- s'envolent ; late : secondes écoulées depuis sa dernière image
	local groups: { [Instance]: { move: (Instant) -> (), at: Vector3?, wide: number, late: number } } = {}
	for tag, kind in { Mare = { mare, 14 }, Ruche = { ruche, 8 }, Moineaux = { moineaux, 40 } } :: { [string]: any } do
		local function add(mark: Instance)
			groups[mark] = { move = kind[1](folder, mark, ctx), at = (mark :: BasePart).Position, wide = kind[2], late = 0 }
		end
		for _, mark in CollectionService:GetTagged(tag) do
			add(mark)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(mark)
			groups[mark] = nil
		end)
	end
	groups[folder] = { move = papillons(folder), at = nil, wide = 0, late = 0 } -- autour du joueur, toujours

	local parts: { BasePart }, frames: { CFrame } = {}, {}
	RunService.Heartbeat:Connect(function(dt)
		table.clear(parts)
		table.clear(frames)
		local eye = Regard.suivre()
		local character = ctx.player.Character
		local root = character and character.PrimaryPart
		local night = ctx.night > 0.6
		local now: Instant = {
			dt = 0,
			seconds = workspace:GetServerTimeNow() - ((workspace:GetAttribute("Ouverture") :: number?) or 0),
			eye = eye,
			me = if root then root.Position else eye,
			awake = not night and workspace:GetAttribute("Pluie") ~= true,
			night = night,
			parts = parts,
			frames = frames,
		}
		for _, group in groups do
			group.late += dt
			if group.late < REST and group.at and not Regard.voit(group.at, group.wide) then
				continue
			end
			now.dt = math.min(group.late, 0.1)
			group.late = 0
			group.move(now)
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Faune
