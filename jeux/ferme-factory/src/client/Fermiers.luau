-- Les employés à l'écran (fermier, éleveur, artisan, boulanger, transporteurs, livreur) : chacun suit, à l'heure du
-- serveur, le trajet écrit sur son repère (tag « Fermier », voir shared/Trajets), puis fait le geste en cours, outil en
-- main. Le livreur, lui, roule. Une bulle dit ce qui les arrête.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cagette = require(ReplicatedStorage.Shared.Cagette)
local Conduite = require(ReplicatedStorage.Shared.Conduite)
local Config = require(ReplicatedStorage.Shared.Config)
local Trajets = require(ReplicatedStorage.Shared.Trajets)
local Conducteur = require(script.Parent.Conducteur)
local Lumieres = require(script.Parent.Lumieres)
local ModeleFermier = require(script.Parent.ModeleFermier)
local Vehicule = require(script.Parent.Vehicule)
local UI = require(script.Parent.Composants)

local Fermiers = {}

local rad = math.rad
local GESTURE = 0.62 -- durée d'un geste à l'écran, en secondes
local SWAP = 12 -- studs : le livreur qui change de véhicule au garage se retrouve aussitôt dans l'autre
local STATUS = { noSeed = "🌱", noWheat = "🌾", noFlour = "🥣", noEgg = "🥚", full = "📦", noWater = "seau", price = "💰" } -- ce qui l'arrête, en bulle
-- L'outil de chaque geste ; "" : les mains libres. Seul le fermier garde sa houe au repos.
local TOOL_OF = { hoe = "hoe", plant = "seed", water = "can", harvest = "sickle", idle = "hoe", take = "" }
local KEEPER_TOOL_OF = { plant = "seed", water = "can" }
local WATER = Color3.fromRGB(110, 190, 245)
local SEED = Color3.fromRGB(245, 205, 90)
local WHEAT = Color3.fromRGB(240, 200, 80)

type Piece = { part: BasePart, joint: string, offset: CFrame }
type Rig = {
	kind: string,
	model: Model,
	pieces: { Piece },
	tools: { [string]: { model: Model, parts: { BasePart }, offsets: { CFrame } } },
	bits: { BasePart }, -- gouttes, graines ou brins qui volent
	bubble: BillboardGui,
	bubbleIcon: Frame,
	position: Vector3,
	yaw: number,
	clock: number,
	stride: number,
	status: string,
	cart: Model?, -- la charrette d'un transporteur
	crates: { Model }, -- les caisses qu'il porte
	loadKey: string,
	vehicle: Model?, -- le véhicule du livreur
	vehicleKind: string?, -- sa sorte (Config.VehicleOrder)
	train: any, -- ce qui y bouge : roues, guidon, pédalier, remorque (voir Vehicule.train)
	corps: any, -- ses mesures de conducteur
	route: Trajets.Suivi?, -- le trajet en cours, et le texte d'où il vient
	routeKey: string,
	bend: number, -- virage en cours, en radians par stud (positif vers la gauche)
}

----------------------------------------------------------------------------------------------------
-- Poses : angles en degrés de chaque articulation. Positif vers l'avant pour un bras ou une cuisse,
-- "bend" penche le buste en avant.

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Monte lentement puis retombe vite : 0 (levé) → 1 (frappé)
local function strike(phase: number): number
	if phase < 0.6 then
		return 1 - smooth(phase / 0.6)
	elseif phase < 0.8 then
		return smooth((phase - 0.6) / 0.2)
	end
	return 1
end

local function pose(action: string, phase: number, clock: number): any
	local p: any = { bend = 0, turn = 0, drop = 0, headPitch = 0, headYaw = 0, armL = 4, armR = 4, foreL = 8, foreR = 8, rollL = -4, rollR = 4, thighL = 0, thighR = 0, shinL = 0, shinR = 0, tool = 0 }
	if action == "walk" then
		local swing = math.sin(phase * math.pi * 2)
		p.thighL, p.thighR = swing * 36, -swing * 36
		p.shinL, p.shinR = -math.max(0, -math.cos(phase * math.pi * 2)) * 48, -math.max(0, math.cos(phase * math.pi * 2)) * 48
		p.armL, p.armR = -swing * 30, swing * 14 + 28
		p.foreL, p.foreR = 22, 30
		p.bend = 7
		p.drop = -math.abs(math.cos(phase * math.pi * 2)) * 0.14 + 0.1
		p.tool = 52 -- outil sur l'épaule
	elseif action == "hoe" then
		local t = strike(phase)
		p.armR, p.armL = mix(125, 42, t), mix(118, 36, t)
		p.foreR, p.foreL = mix(28, 8, t), mix(30, 12, t)
		p.rollL, p.rollR = 20, -14
		p.bend = mix(-4, 36, t)
		p.thighL, p.shinL = mix(8, 24, t), mix(-6, -22, t)
		p.thighR, p.shinR = -10, mix(0, -8, t)
		p.drop = -t * 0.2
		p.headPitch = mix(-6, 12, t)
		p.tool = mix(25, -84, t)
	elseif action == "plant" then
		-- La main droite puise dans le sac tenu à gauche, puis sème devant
		local t = 0.5 - 0.5 * math.cos(phase * math.pi * 2)
		p.armL, p.foreL, p.rollL = 34, 58, 6
		p.armR, p.foreR, p.rollR = mix(28, 66, t), mix(70, 6, t), mix(-34, 22, t)
		p.bend = mix(14, 30, t)
		p.thighL, p.shinL, p.drop = 22, -34, -0.24
		p.thighR, p.shinR = -14, -26
		p.headPitch, p.turn = 18, mix(-12, 10, t)
	elseif action == "water" then
		local sway = math.sin(phase * math.pi * 2)
		p.armR, p.foreR, p.rollR = 62 + sway * 5, 22, -12 + sway * 10
		p.armL, p.foreL, p.rollL = 40, 34, 16
		p.bend, p.headPitch, p.turn = 18, 14, sway * 8
		p.thighL, p.shinL, p.thighR = 14, -16, -8
		p.tool = -52 + sway * 8
	elseif action == "take" then
		-- Accroupi, les deux mains en avant : il prend ou ramasse
		local t = 0.5 - 0.5 * math.cos(phase * math.pi * 2)
		p.bend, p.drop = 26 + t * 14, -0.3 - t * 0.2
		p.thighL, p.shinL = 42, -64
		p.thighR, p.shinR = 14, -62
		p.armL, p.armR = mix(46, 66, t), mix(46, 66, t)
		p.foreL, p.foreR = 28, 28
		p.headPitch = 16
	elseif action == "harvest" then
		-- Accroupi : la faucille balaie de droite à gauche, l'autre main tient les tiges
		local t = strike(phase)
		p.bend, p.drop = 40, -0.55
		p.thighL, p.shinL = 52, -72
		p.thighR, p.shinR = 8, -70
		p.armL, p.foreL, p.rollL = 62, 14, 14
		p.armR, p.foreR, p.rollR = 64, mix(46, 22, t), mix(42, -40, t)
		p.turn = mix(26, -26, t)
		p.headPitch = 14
		p.tool = -74
	else
		-- Au repos, appuyé sur sa houe ; de temps en temps il s'essuie le front
		local breathe = math.sin(clock * 2)
		p.bend = 3 + breathe * 1.2
		p.armR, p.foreR, p.rollR = 24, 44, 8
		p.armL, p.foreL = 4 + breathe * 2, 10
		p.headYaw = math.sin(clock * 0.45) * 32
		p.tool = 35
		local wipe = (clock % 7) - 5
		if wipe > 0 then
			local t = smooth(math.clamp(math.min(wipe, 2 - wipe) * 2.5, 0, 1))
			p.armL, p.foreL, p.rollL = mix(p.armL, 92, t), mix(10, 118, t), mix(-4, 26 + math.sin(clock * 9) * 8, t)
			p.headPitch, p.headYaw = -8 * t, p.headYaw * (1 - t)
		end
	end
	return p
end

----------------------------------------------------------------------------------------------------

-- Repère de chaque articulation pour une pose, à partir des pieds. seated : ce dont tourne chacune chez qui conduit
local function solve(base: CFrame, p: any, seated: { [string]: CFrame }?): { [string]: CFrame }
	local rotation: { [string]: CFrame } = {
		hips = CFrame.identity,
		torso = CFrame.Angles(0, rad(p.turn), 0) * CFrame.Angles(rad(-p.bend), 0, 0),
		head = CFrame.Angles(0, rad(p.headYaw), 0) * CFrame.Angles(rad(-p.headPitch), 0, 0),
		thighL = CFrame.Angles(rad(p.thighL), 0, 0),
		thighR = CFrame.Angles(rad(p.thighR), 0, 0),
		shinL = CFrame.Angles(rad(p.shinL), 0, 0),
		shinR = CFrame.Angles(rad(p.shinR), 0, 0),
		armL = CFrame.Angles(rad(p.armL), 0, rad(p.rollL)),
		armR = CFrame.Angles(rad(p.armR), 0, rad(p.rollR)),
		foreL = CFrame.Angles(rad(p.foreL), 0, 0),
		foreR = CFrame.Angles(rad(p.foreR), 0, 0),
	}
	local joints: { [string]: CFrame } = {}
	local bind: { [string]: Vector3 } = {}
	for _, joint in ModeleFermier.joints do
		bind[joint.name] = joint.at
		local from
		if joint.parent then
			from = joints[joint.parent] * CFrame.new(joint.at - bind[joint.parent])
		else
			from = base * CFrame.new(joint.at + Vector3.new(0, if seated then 0 else p.drop, 0))
		end
		local turned = if seated then seated[ModeleFermier.R15[joint.name]] else rotation[joint.name]
		joints[joint.name] = if turned then from * turned else from
	end
	return joints
end

local function makeRig(parent: Instance, kind: string): Rig
	local model, pieces = ModeleFermier.build(parent, kind)
	local tools = {}
	local templates = ReplicatedStorage:WaitForChild("OutilsFermier")
	for _, template in templates:GetChildren() do
		local copy = template:Clone()
		local parts, offsets = {}, {}
		for _, part in copy:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(parts, part)
				table.insert(offsets, part.CFrame)
			end
		end
		tools[template.Name] = { model = copy, parts = parts, offsets = offsets }
	end
	local bits = {}
	for i = 1, 9 do
		local bit = ModeleFermier.part(model, Vector3.one * 0.16, CFrame.identity, WATER)
		bit.Name = "Eclat" .. i
		bit.Transparency = 1
		bits[i] = bit
	end
	local top = model:FindFirstChildWhichIsA("BasePart") :: BasePart
	local bubble = UI.make("BillboardGui", {
		Name = "Bulle",
		Size = UDim2.fromOffset(78, 88),
		StudsOffsetWorldSpace = Vector3.new(0, 7.2, 0),
		MaxDistance = 200,
		AlwaysOnTop = true,
		Enabled = false,
		Parent = model,
	})
	UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(39, 70),
		Size = UDim2.fromOffset(18, 18),
		Rotation = 45,
		BackgroundColor3 = UI.Colors.cream,
		Parent = bubble,
	}, { UI.stroke(UI.Colors.red, 4) })
	local face = UI.make("Frame", {
		Size = UDim2.fromOffset(70, 68),
		Position = UDim2.fromOffset(4, 4),
		BackgroundColor3 = UI.Colors.cream,
		ZIndex = 2,
		Parent = bubble,
	}, { UI.corner(20), UI.stroke(UI.Colors.red, 4) })
	local bubbleIcon = UI.emoji(face, "🌱", UDim2.fromScale(0.5, 0.5), 50)
	bubble.Adornee = top
	return { kind = kind, model = model, pieces = pieces, tools = tools, bits = bits, bubble = bubble, bubbleIcon = bubbleIcon, position = Vector3.zero, yaw = 0, clock = 0, stride = 0, status = "", crates = {}, loadKey = "", train = nil, corps = nil, route = nil, routeKey = "", bend = 0 }
end

-- Ce qui vole pendant le geste : eau du seau, graines semées, brins coupés
local function scatter(rig: Rig, action: string, phase: number, base: CFrame, spout: CFrame)
	for i, bit in rig.bits do
		local show, cf, color, size = false, base, WATER, Vector3.one * 0.16
		local t = (phase * 2 + i / #rig.bits) % 1
		local spread = (i % 3 - 1) * 0.3
		if action == "water" then
			show, color, size = true, WATER, Vector3.new(0.13, 0.26, 0.13)
			local from = spout.Position
			cf = CFrame.new(from) * base.Rotation * CFrame.new(spread * t, -t * t * math.max(0, from.Y - base.Position.Y), -t * 0.9)
		elseif action == "plant" and phase > 0.3 then
			local s = math.clamp((phase - 0.3) * 1.7 + (i % 3) * 0.08, 0, 1)
			show, color, size = s < 0.98, SEED, Vector3.one * 0.13
			cf = base * CFrame.new(0.5 + spread * (1 + s * 3), 2.4 - s * s * 2.3, -1.3 - s * 1.2 - (i % 2) * 0.3)
		elseif action == "harvest" and phase > 0.65 then
			local s = (phase - 0.65) / 0.35
			show, color, size = true, WHEAT, Vector3.new(0.07, 0.4, 0.07)
			local angle = i * 2.4
			cf = base * CFrame.new(math.cos(angle) * s * 1.6, 0.8 + math.sin(s * math.pi) * 1.1, -2 + math.sin(angle) * s) * CFrame.Angles(s * 4 + i, i, 0)
		end
		bit.Transparency = if show then 0 else 1
		if show then
			bit.Color = color
			bit.Size = size
			bit.CFrame = cf
		end
	end
end

----------------------------------------------------------------------------------------------------
-- Ce qu'emporte un transporteur : des caisses dans les bras, ou sur sa charrette

-- Bras en avant, sur les brancards de la charrette ou autour d'une caisse
local function carry(p: any, cart: boolean)
	if cart then
		p.armL, p.armR, p.foreL, p.foreR = 30, 30, 10, 10
	else
		p.armL, p.armR, p.foreL, p.foreR = 52, 52, 36, 36
		p.rollL, p.rollR = 4, -4
	end
end

local function copy(name: string, parent: Instance): Model?
	-- Le serveur les fabrique avant l'arrivée des joueurs ; pas d'attente, on est dans la boucle d'affichage
	local folder = ReplicatedStorage:FindFirstChild("ObjetsPorteurs")
	local template = folder and folder:FindFirstChild(name)
	if not template then
		return nil
	end
	local model = template:Clone()
	model.Parent = parent
	return model
end

-- Tient à jour la charrette et les caisses d'après le repère (Cart : caisses par voyage ;
-- Load : « article.rareté.nombre.contenance » séparés par des virgules)
local function equip(rig: any, anchor: BasePart)
	local wanted = ((anchor:GetAttribute("Cart") :: number?) or 1) > 1
	if wanted and not rig.cart then
		rig.cart = copy("Charrette", rig.model)
	elseif not wanted and rig.cart then
		rig.cart:Destroy()
		rig.cart = nil
	end
	local load = (anchor:GetAttribute("Load") or "") :: string
	if load == rig.loadKey then
		return
	end
	rig.loadKey = load
	for _, crate in rig.crates do
		crate:Destroy()
	end
	table.clear(rig.crates)
	for _, entry in string.split(load, ",") do
		local item, rarity, n, cap = table.unpack(string.split(entry, "."))
		local crate = item ~= "" and copy(item .. "." .. rarity, rig.model)
		if crate then
			Cagette.fill(crate, tonumber(n) or 0, tonumber(cap) or Config.CrateSize)
			table.insert(rig.crates, crate)
		end
	end
end

-- Place la charrette devant lui et les caisses dessus, sinon la caisse contre lui
local function haul(rig: any, base: CFrame, parts: { BasePart }, frames: { CFrame })
	local function place(model: Model, cf: CFrame)
		local root = model.PrimaryPart :: BasePart
		table.insert(parts, root)
		table.insert(frames, cf * root.PivotOffset:Inverse())
	end
	if rig.cart then
		local ground = base * CFrame.new(0, 0, -4.4)
		-- La pièce principale de la charrette est son plateau
		place(rig.cart, ground * CFrame.new(0, 1.3, 0))
		for i, crate in rig.crates do
			local layer, row = (i - 1) // 2, (i - 1) % 2
			place(crate, ground * CFrame.new(0, 2.35 + layer * 1.75, (row - 0.5) * 2))
		end
	else
		for i, crate in rig.crates do
			place(crate, base * CFrame.new(0, 2.5 + (i - 1) * 1.75, -1.6))
		end
	end
end

-- Le livreur sur son véhicule (attribut Vehicle du repère) : le véhicule, ses roues, ses caisses et sa position de conduite,
-- les mêmes que pour un joueur. step : distance faite, négative en marche arrière ; turned : radians tournés, positif à
-- gauche. Renvoie ce dont tourne chaque articulation, et le repère de ses pieds.
local function drive(rig: any, anchor: BasePart, base: CFrame, step: number, turned: number, dt: number, parts: { BasePart }, frames: { CFrame }): ({ [string]: CFrame }?, CFrame)
	local kind = (anchor:GetAttribute("Vehicle") :: string?) or "trike"
	if rig.vehicle and rig.vehicleKind ~= kind then
		rig.vehicle:Destroy()
		rig.vehicle = nil
	end
	if not rig.vehicle then
		rig.vehicle = copy("Livraison." .. kind, rig.model)
		if not rig.vehicle then
			return nil, base
		end
		rig.vehicleKind = kind
		rig.train = Vehicule.train(rig.vehicle)
		Lumieres.phare(rig.vehicle.PrimaryPart, kind)
		rig.corps = rig.corps or ModeleFermier.corps()
	end
	local car, train = Config.Vehicles[kind], rig.train
	Vehicule.roll(train, step, turned, Conduite.guess(car, if step < 0 then -rig.bend else rig.bend), dt)
	local seat = rig.vehicle.PrimaryPart.PivotOffset:Inverse()
	table.insert(parts, rig.vehicle.PrimaryPart)
	table.insert(frames, base * seat)
	-- Les caisses suivent la remorque, s'il y en a une
	local trailer = train.trailer
	local bed = if trailer then base * seat * trailer.weld.C0 * trailer.rest:Inverse() * seat:Inverse() else base
	for i, crate in rig.crates do
		local place = rig.vehicle:GetAttribute("Place" .. i)
		if place then
			local root = crate.PrimaryPart :: BasePart
			table.insert(parts, root)
			table.insert(frames, bed * place * root.PivotOffset:Inverse())
		end
	end
	local lift = CFrame.new(0, if car.rider.seat then 0 else car.lift or 0, 0)
	return Conducteur.pose(rig.corps, kind, lift:Inverse(), train.steer, if train.pedals then train.pedals.angle else 0, true), base * lift
end

-- Avance un employé d'une image : sur son trajet tant qu'il dure, puis jusqu'à son but. Renvoie la distance faite (négative
-- en marche arrière), vrai s'il est en chemin, et le cap voulu.
local function move(rig: Rig, anchor: BasePart, now: number, dt: number): (number, boolean, number)
	local text = (anchor:GetAttribute("Trajet") or "") :: string
	if text ~= rig.routeKey then
		rig.routeKey = text
		rig.route = if text == "" then nil else Trajets.lire(text, Config.Paths.reverse)
	end
	if rig.route then
		local x, y, z, yaw, bend, back, moving = Trajets.place(rig.route, now, Config.Paths.reverse)
		if moving then
			local position = Vector3.new(x, y, z)
			local step = (position - rig.position).Magnitude
			rig.position, rig.bend = position, bend
			return if back then -step else step, true, yaw
		end
	end
	rig.bend = 0
	local goal = anchor:GetAttribute("Goal") :: CFrame
	local offset = goal.Position - rig.position
	local distance = offset.Magnitude
	if rig.kind == "courier" and distance < SWAP then
		-- À sa place au garage : chaque véhicule a la sienne
		rig.position = goal.Position
		distance = 0
	end
	-- D'une case à sa voisine, il glisse sans interrompre son geste, et se hâte quand on le devance
	local step = math.min(distance, math.max(Config.Workers.farmer.walkSpeed, distance / 0.15) * dt)
	local walking = distance > Config.Farm.tile * 1.3
	local look = if walking then offset else goal.LookVector
	if distance > 0.02 then
		rig.position += offset.Unit * step
	end
	return step, walking, math.atan2(-look.X, -look.Z)
end

function Fermiers.start(ctx: any)
	local folder = Instance.new("Folder")
	folder.Name = "Employes"
	folder.Parent = workspace
	local camera = workspace.CurrentCamera
	local rigs: { [BasePart]: Rig } = {}

	local function track(anchor: Instance)
		if not anchor:IsA("BasePart") or rigs[anchor] then
			return
		end
		local rig = makeRig(folder, (anchor:GetAttribute("Kind") :: string?) or "farmer")
		if not anchor:IsDescendantOf(workspace) then
			rig.model:Destroy()
			return
		end
		local goal = anchor:GetAttribute("Goal") :: CFrame
		rig.position = goal.Position
		local look = goal.LookVector
		rig.yaw = math.atan2(-look.X, -look.Z)
		rigs[anchor] = rig
	end
	local function forget(anchor: Instance)
		local rig = rigs[anchor :: BasePart]
		if rig then
			rig.model:Destroy()
			for _, tool in rig.tools do
				tool.model:Destroy()
			end
			rigs[anchor :: BasePart] = nil
		end
	end
	CollectionService:GetInstanceAddedSignal("Fermier"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Fermier"):Connect(forget)
	for _, anchor in CollectionService:GetTagged("Fermier") do
		task.spawn(track, anchor)
	end

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	RunService.Heartbeat:Connect(function(dt)
		table.clear(parts)
		table.clear(frames)
		local eye = camera.CFrame.Position
		local now = workspace:GetServerTimeNow()
		for anchor, rig in rigs do
			local driving = rig.kind == "courier"
			local step, walking, yaw = move(rig, anchor, now, dt)
			if (rig.position - eye).Magnitude > (if driving then Config.Workers.courier.drawDistance else Config.Workers.farmer.drawDistance) then
				continue
			end
			rig.clock += dt
			local action = (anchor:GetAttribute("Action") or "idle") :: string
			if walking then
				rig.stride += if driving then step else step / 5.5
			end
			local turn = (yaw - rig.yaw + math.pi) % (2 * math.pi) - math.pi
			local turned = turn * math.min(1, dt * 14)
			rig.yaw += turned

			local shown = if driving then "idle" elseif walking then "walk" else action
			local phase = if walking then rig.stride % 1 else (rig.clock / GESTURE) % 1
			local base = CFrame.new(rig.position) * CFrame.Angles(0, rig.yaw, 0)
			local p = pose(shown, phase, rig.clock)
			local seated: { [string]: CFrame }?
			if walking and action == "water" then
				-- Seau porté comme par le joueur : par la poignée, bras le long du corps. Le coude plie
				-- un peu : plus petit que le joueur, le fermier ferait traîner le seau par terre
				p.armR, p.foreR, p.rollR = 22, 34, 16
				p.bend, p.tool = 3, 0
			end
			if rig.kind == "porter" then
				equip(rig, anchor)
				if rig.cart or #rig.crates > 0 then
					carry(p, rig.cart ~= nil)
				end
				haul(rig, base, parts, frames)
			elseif driving then
				equip(rig, anchor)
				seated, base = drive(rig, anchor, base, step, turned, dt, parts, frames)
			end
			local joints = solve(base, p, seated)
			for _, piece in rig.pieces do
				table.insert(parts, piece.part)
				table.insert(frames, joints[piece.joint] * piece.offset)
			end

			-- L'outil du geste en cours ; le sac de graines se tient à gauche
			local wanted = if rig.kind == "porter" or driving then "" elseif rig.kind ~= "farmer" then KEEPER_TOOL_OF[action] or "" else TOOL_OF[action] or "hoe"
			local hand = joints[if wanted == "seed" then "foreL" else "foreR"] * CFrame.new(ModeleFermier.hand)
			local grip = CFrame.new(hand.Position) * base.Rotation * CFrame.Angles(rad(p.tool), 0, 0)
			if wanted == "seed" then
				grip = CFrame.new(hand.Position) * base.Rotation * CFrame.new(0, 0.75, -0.15)
			elseif wanted == "can" and walking then
				grip *= CFrame.Angles(0, rad(90), 0) -- la poignée d'avant en arrière dans le poing
			end
			for kind, tool in rig.tools do
				tool.model.Parent = if kind == wanted then rig.model else nil
				if kind == wanted then
					for i, part in tool.parts do
						table.insert(parts, part)
						table.insert(frames, grip * tool.offsets[i])
					end
				end
			end
			-- Bord du seau, d'où tombe l'eau
			scatter(rig, shown, phase, base, grip * CFrame.new(0, -0.6, -0.78))

			local status = (anchor:GetAttribute("Status") or "") :: string
			if status ~= rig.status then
				rig.status = status
				rig.bubble.Enabled = STATUS[status] ~= nil
				if STATUS[status] then
					UI.setEmoji(rig.bubbleIcon, STATUS[status])
				end
			end
			rig.bubble.StudsOffsetWorldSpace = Vector3.new(0, 7.2 + math.sin(rig.clock * 3) * 0.15, 0)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)

	-- L'employé qu'on vient d'engager salue dans un message
	ctx.onEvent("bought", function(key: string)
		if ModeleFermier.styles[key] then
			ctx.message(ctx.tr("msg_" .. key .. "Starts"), "build", "👷")
		end
	end)
end

return Fermiers
