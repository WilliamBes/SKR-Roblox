-- Les habitants du village : chacun suit son emploi du temps à l'heure du serveur (voir shared/Promenade et Config.Villagers), et
-- regarde puis salue le joueur qui passe près de lui. Ils ne sont dessinés que de près, et n'arrêtent personne.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Promenade = require(ReplicatedStorage.Shared.Promenade)
local Accessoires = require(script.Parent.Accessoires)
local Arrosage = require(script.Parent.Arrosage)
local Chien = require(script.Parent.Chien)
local Figurine = require(script.Parent.Figurine)
local ModeleFermier = require(script.Parent.ModeleFermier)
local Poses = require(script.Parent.Poses)
local Regard = require(script.Parent.Regard)
local Tenues = require(script.Parent.Tenues)
local UI = require(script.Parent.Composants)

local Villageois = {}

local SET = Config.Villagers
local V, CF = Vector3.new, CFrame.new
local rad = math.rad

local WIDE = 10 -- un habitant, son chien et leur ombre
local STRIDE = 4.5 -- studs d'un pas complet, pour un adulte
local SNAP = 7 -- studs : plus loin de sa place, il s'y retrouve aussitôt
local BLEND = 0.35 -- secondes d'une pose à la suivante
local LONG = { post = 3, jump = 0.95 } -- durée d'un geste, en secondes
-- La main qui salue ou tient le parapluie : celle que n'occupe pas ce qu'il porte. Rien : il a les deux mains prises
local FREE: { [string]: string } = { cane = "L", basket = "R", can = "L", satchel = "L", none = "R" }
local GREETS = { stroll = true, look = true, sit = true, chat = true }
local NOTES = 3

type Rig = {
	day: Promenade.Emploi,
	tenue: Tenues.Tenue,
	scale: number,
	free: string?,
	model: Model,
	pieces: { Figurine.Piece },
	prop: { Figurine.Piece }, -- ce qu'il a en main
	drops: ParticleEmitter?, -- l'eau de son arrosoir
	canopy: Model?, -- son parapluie, dès la première averse
	umbrella: { Figurine.Piece },
	unfurl: ((number) -> ())?,
	unfurled: number, -- de 0 à 1 : sa toile est tendue
	notes: { BillboardGui },
	dog: { model: Model, pieces: { Figurine.Piece }, at: Vector3, yaw: number, stride: number, trot: number, sit: number, bark: Sound }?,
	rank: number,
	shown: boolean,
	at: Vector3,
	yaw: number,
	stride: number,
	clock: number,
	late: number,
	act: string,
	pose: any, -- celle de l'image d'avant
	from: any, -- celle d'où il vient, quand il change de geste
	blend: number,
	look: number, -- de 0 à 1 : il regarde le joueur
	gaze: number, -- degrés dont il tourne alors la tête
	wave: number, -- de 0 à 1 : il salue
	until_: number, -- fin du salut
	again: number, -- pas d'autre salut avant
	shelter: number, -- de 0 à 1 : il lève son parapluie, et l'ouvre
}

----------------------------------------------------------------------------------------------------

-- Ce que change à sa pose l'objet qu'il ne quitte pas
local function hold(p: any, holds: string?, act: string, moving: boolean, phase: number)
	local swing = math.sin(phase * math.pi * 2)
	if holds == "basket" and moving then
		p.armL, p.foreL, p.rollL = swing * -8, 8, -12
	elseif holds == "cane" and moving then
		-- La canne avance, touche le sol et repart
		p.armR, p.foreR, p.rollR = 12 + swing * 16, 28 - swing * 6, 6
	elseif holds == "cane" then
		p.armR, p.foreR, p.rollR = 8, 32, 6
	elseif holds == "can" and moving then
		p.armR, p.foreR, p.rollR = swing * 8, 6, 13
	elseif holds == "guitar" and moving then
		p.armL, p.foreL, p.rollL, p.armR, p.foreR, p.rollR = 34, 74, -26, 14, 58, -8
	elseif act == "sit" or act == "chat" then
		-- Le panier ou l'arrosoir est par terre
		p.rollL = 4
	end
end

-- Où est cet objet : dans la main, ou posé par terre au bout du banc. ground : hauteur du sol ; outer : le côté du banc où il est
-- assis
local function carry(holds: string, base: CFrame, joints: { [string]: CFrame }, scale: number, act: string, ground: number, outer: number): CFrame
	local hand = joints[if holds == "basket" then "foreL" else "foreR"] * (ModeleFermier.hand * scale)
	if holds == "cane" then
		-- Plantée devant lui : elle penche de ce qu'il faut pour toucher le sol
		local drop = math.clamp((hand.Y - ground) / (Accessoires.CANNE * scale), 0, 1)
		return CF(hand) * base.Rotation * CFrame.Angles(math.acos(drop), 0, 0)
	elseif act == "sit" or act == "chat" then
		local spot = base * V(-outer * 2.3, 0, 0.2)
		return CF(spot.X, ground + 1.34 * scale, spot.Z) * base.Rotation * CFrame.Angles(0, rad(outer * 20), 0)
	end
	return CF(hand) * base.Rotation * CFrame.Angles(if act == "pour" then rad(-38) else 0, 0, 0)
end

local function approach(from: number, to: number, rate: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-rate * dt))
end

local function turn(from: number, to: number, rate: number, dt: number): number
	return from + ((to - from + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-rate * dt))
end

local function show(rig: Rig, folder: Instance, shown: boolean)
	if rig.shown == shown then
		return
	end
	rig.shown = shown
	rig.model.Parent = if shown then folder else nil
	if rig.drops then
		rig.drops.Enabled = false
	end
	if rig.dog then
		rig.dog.model.Parent = if shown then folder else nil
	end
	if not shown and rig.canopy then
		rig.canopy.Parent = nil
		rig.shelter = 0
	end
end

-- Le chien trotte un peu devant elle, à sa gauche ; elle s'arrête, il s'assoit
local function heel(rig: Rig, moving: boolean, seconds: number, ground: number, dt: number, parts: { BasePart }, frames: { CFrame })
	local dog = rig.dog
	if not dog then
		return
	end
	local goal
	if moving then
		local ahead, x, z = Promenade.at(rig.day, seconds + 0.5)
		if ahead and ahead.moving then
			goal = V(x, ground, z) + CFrame.Angles(0, ahead.yaw, 0) * V(-1.7, 0, 0)
		end
	end
	goal = goal or (CF(rig.at) * CFrame.Angles(0, rig.yaw, 0) * CF(2.6, 0, -1.6)).Position
	goal = V(goal.X, ground, goal.Z)
	if (goal - dog.at).Magnitude > SNAP then
		dog.at, dog.yaw = goal, rig.yaw
	end
	local before = dog.at
	dog.at = before:Lerp(goal, 1 - math.exp(-5 * dt))
	local flat = (dog.at - before) * V(1, 0, 1)
	local speed = flat.Magnitude / math.max(dt, 1e-3)
	dog.stride += flat.Magnitude / 2.4
	dog.trot = approach(dog.trot, math.clamp(speed / 3, 0, 1), 8, dt)
	dog.sit = approach(dog.sit, if moving or speed > 0.8 then 0 else 1, 5, dt)
	dog.yaw = turn(dog.yaw, if speed > 0.8 then math.atan2(-flat.X, -flat.Z) else rig.yaw, 7, dt)
	local base = CF(dog.at) * CFrame.Angles(0, dog.yaw, 0)
	Figurine.poser(dog.pieces, Chien.solve(base, dog.stride % 1, dog.trot, dog.sit, rig.clock, math.sin(rig.clock * 0.6) * 26 * (1 - dog.trot)), parts, frames)
end

function Villageois.start(ctx: any)
	local folder = Instance.new("Folder")
	folder.Name = "Villageois"
	folder.Parent = workspace
	local view = if UserInputService.TouchEnabled then SET.view.phone else SET.view.computer
	local cycle = 0
	for _, step in Config.DayNight.steps do
		cycle += step.seconds
	end

	local rigs: { Rig } = {}
	for i, who in SET.people do
		local tenue = Tenues.villageois[who.name]
		local model, pieces = ModeleFermier.build(nil, who.name)
		model.Name = "Villageois"
		local _, prop = Accessoires.build(model, tenue.holds, nil, tenue.size or 1)
		local drops
		if tenue.holds == "can" and prop[1] then
			local spot = Instance.new("Attachment")
			spot.CFrame = prop[1].offset:Inverse() * Accessoires.POMME
			spot.Parent = prop[1].part
			local pour = SET.pour
			drops = Arrosage.gouttes(spot, Enum.NormalId.Front, pour.speed[1], pour.speed[2], pour.flight, pour.size)
			drops.Rate = if UserInputService.TouchEnabled then pour.phone else pour.rate
		end
		local dog
		if who.dog then
			local body, parts = Chien.build(nil)
			local bark = ctx.near("Aboiement", Config.Ambience.bark, parts[1].part, "effects")
			dog = { model = body, pieces = parts, at = V(0, -100, 0), yaw = 0, stride = 0, trot = 0, sit = 0, bark = bark }
		end
		rigs[i] = {
			day = Promenade.new(Config, who, cycle),
			tenue = tenue,
			scale = tenue.size or 1,
			free = FREE[tenue.holds or "none"],
			model = model,
			pieces = pieces,
			prop = prop,
			drops = drops,
			umbrella = {},
			canopy = nil,
			unfurl = nil,
			unfurled = -1,
			notes = {},
			dog = dog,
			rank = i,
			shown = false,
			at = V(0, -100, 0),
			yaw = 0,
			stride = 0,
			clock = i * 3.7,
			late = 0,
			act = "",
			pose = nil,
			from = nil,
			blend = 1,
			look = 0,
			gaze = 0,
			wave = 0,
			until_ = 0,
			again = 0,
			shelter = 0,
		}
	end

	-- Les notes qui s'envolent de la guitare
	local function sing(rig: Rig, near: boolean)
		if near and #rig.notes == 0 then
			for i = 1, NOTES do
				local note = UI.make("BillboardGui", { Name = "Note", Size = UDim2.fromScale(1.3, 1.3), LightInfluence = 0, Brightness = 1.6, Adornee = rig.pieces[1].part, Parent = rig.model })
				UI.emoji(note, "🎵", UDim2.fromScale(0.5, 0.5), 1).Size = UDim2.fromScale(1, 1)
				rig.notes[i] = note
			end
		end
		for i, note in rig.notes do
			note.Enabled = near
			if near then
				local t = (rig.clock * 0.36 + i / NOTES) % 1
				note.StudsOffsetWorldSpace = V(math.sin(t * 5 + i * 2.1) * 0.9 + (i - 2) * 1.3, 3.7 + t * 4.2, 0)
				local size = math.min(1, t * 5, (1 - t) * 4) * 1.3
				note.Size = UDim2.fromScale(size, size)
			end
		end
	end

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local count = 0

	local function step(rig: Rig, seconds: number, eye: Vector3, me: Vector3?, wet: boolean, now: number, elapsed: number)
		local moment, x, z = Promenade.at(rig.day, seconds)
		local far = if moment then (V(x, moment.y, z) - eye).Magnitude else math.huge
		if not moment or far > view then
			show(rig, folder, false)
			return
		end
		rig.late += elapsed
		local rest = if not Regard.voit(rig.at, WIDE) then Regard.REPOS elseif far > SET.calm then 2 else 1
		if rig.shown and (count + rig.rank) % rest ~= 0 then
			return
		end
		local dt = math.min(rig.late, 0.25)
		rig.late = 0
		rig.clock += dt

		-- Sa place, atteinte en douceur : il monte sur le trottoir, recule jusqu'au banc
		local seat = if moment.seat then SET.bench.height - 1.4 * rig.scale else 0
		local goal = V(x, moment.y + seat, z)
		if not rig.shown or (goal - rig.at).Magnitude > SNAP then
			rig.at, rig.yaw = goal, moment.yaw
			rig.pose, rig.act, rig.blend = nil, moment.act, 1
		end
		show(rig, folder, true)
		local before = rig.at
		rig.at = before:Lerp(goal, 1 - math.exp(-(if moment.moving then 14 else 6) * dt))
		rig.yaw = turn(rig.yaw, moment.yaw, 8, dt)
		if moment.moving then
			rig.stride += ((rig.at - before) * V(1, 0, 1)).Magnitude / (STRIDE * rig.scale)
		end
		local base = CF(rig.at) * CFrame.Angles(0, rig.yaw, 0)

		-- Son geste. Sous la pluie, plus besoin d'arroser
		local act = if wet and moment.act == "pour" then "look" else moment.act
		if act ~= rig.act then
			rig.act, rig.from, rig.blend = act, rig.pose, 0
		end
		local phase = rig.stride % 1
		if not moment.moving then
			phase = (rig.clock / (LONG[act] or 1)) % 1
			if act == "post" then
				local since = (seconds - rig.day.start) % rig.day.cycle % rig.day.loop
				phase = math.clamp((since - moment.from) / LONG.post, 0, 1)
			end
		end
		local holds = rig.tenue.holds
		local p = Poses.pose(act, phase, if act == "chat" and moment.side == -1 then rig.clock + math.pi / 0.62 else rig.clock)
		hold(p, holds, act, moment.moving, phase)
		if act == "chat" then
			-- Tourné vers son voisin
			p.headYaw -= (moment.side or 1) * 34
			p.turn -= (moment.side or 1) * 8
		end

		-- Le joueur passe : un regard, puis un salut
		local close = false
		if me then
			local from = base:PointToObjectSpace(me)
			local angle = math.deg(math.atan2(-from.X, -from.Z))
			close = GREETS[act] == true and (from * V(1, 0, 1)).Magnitude < SET.greet.near and math.abs(angle) < 105
			if close then
				rig.gaze = math.clamp(angle, -66, 66)
				if now > rig.again and rig.free and rig.shelter < 0.1 then
					rig.again, rig.until_ = now + SET.greet.again, now + SET.greet.wave
					if rig.dog then
						local bark = rig.dog.bark
						bark:Play()
						task.delay(0.45, bark.Play, bark)
					end
				end
			end
		end
		rig.look = approach(rig.look, if close then 1 else 0, 5, dt)
		p.headYaw += (rig.gaze - p.headYaw) * rig.look
		rig.wave = approach(rig.wave, if now < rig.until_ and close then 1 else 0, 7, dt)
		if rig.free and rig.wave > 0.01 then
			Poses.wave(p, rig.free, rig.clock, rig.wave)
		end

		-- Il pleut : le parapluie s'ouvre dans la main libre. Sur leur banc, celui de mamie abrite aussi papi
		local sheltered = wet and rig.free ~= nil and rig.tenue.umbrella ~= nil and not (act == "chat" and moment.side == -1)
		rig.shelter = approach(rig.shelter, if sheltered then 1 else 0, 5, dt)
		local arm = rig.free
		if arm and rig.shelter > 0.02 then
			p["arm" .. arm] += (42 - p["arm" .. arm]) * rig.shelter
			p["fore" .. arm] += (100 - p["fore" .. arm]) * rig.shelter
			p["roll" .. arm] += (0 - p["roll" .. arm]) * rig.shelter
		end

		-- D'un geste au suivant, sans à-coup
		if rig.blend < 1 and rig.from then
			rig.blend = math.min(1, rig.blend + dt / BLEND)
			for key, value in rig.from do
				p[key] = value + (p[key] - value) * rig.blend
			end
		end
		rig.pose = p

		local joints = Poses.solve(base, p, nil, rig.scale)
		Figurine.poser(rig.pieces, joints, parts, frames)
		if holds and #rig.prop > 0 then
			Figurine.poser(rig.prop, { main = carry(holds, base, joints, rig.scale, act, moment.y, moment.side or 1) }, parts, frames)
		end
		if rig.drops then
			rig.drops.Enabled = act == "pour" and rig.blend > 0.7
		end
		if arm and rig.shelter > 0.02 then
			if not rig.canopy and rig.tenue.umbrella then
				rig.canopy, rig.umbrella = Accessoires.build(nil, "umbrella", rig.tenue.umbrella, rig.scale)
				rig.unfurl = Accessoires.toile(rig.umbrella)
			end
			-- Le bras se lève d'abord, puis la toile se tend
			local spread = math.clamp((rig.shelter - 0.45) / 0.5, 0, 1)
			if rig.unfurl and spread ~= rig.unfurled then
				rig.unfurled = spread
				rig.unfurl(spread)
			end
			local hand = joints["fore" .. arm] * CF(ModeleFermier.hand * rig.scale)
			local lean = if arm == "L" then -1 else 1
			local grip = CF(hand.Position) * base.Rotation * CFrame.Angles(rad(-14), 0, rad(lean * 15))
			if rig.canopy then
				rig.canopy.Parent = folder
			end
			Figurine.poser(rig.umbrella, { main = grip }, parts, frames)
		elseif rig.canopy and rig.canopy.Parent then
			rig.canopy.Parent = nil
		end
		if holds == "guitar" then
			sing(rig, act == "guitar" and far < SET.calm)
		end
		heel(rig, moment.moving, seconds, moment.y, dt, parts, frames)
	end

	RunService.Heartbeat:Connect(function(dt)
		table.clear(parts)
		table.clear(frames)
		count += 1
		local now = workspace:GetServerTimeNow()
		local seconds = now - ((workspace:GetAttribute("Ouverture") :: number?) or 0)
		local eye = Regard.suivre()
		local character = ctx.player.Character
		local root = character and character.PrimaryPart
		local wet = workspace:GetAttribute("Pluie") == true
		for _, rig in rigs do
			step(rig, seconds, eye, if root then root.Position else nil, wet, now, dt)
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Villageois
