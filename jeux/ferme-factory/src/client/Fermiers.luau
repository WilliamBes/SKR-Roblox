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
local Figurine = require(script.Parent.Figurine)
local Flottant = require(script.Parent.Flottant)
local Lumieres = require(script.Parent.Lumieres)
local ModeleFermier = require(script.Parent.ModeleFermier)
local Poses = require(script.Parent.Poses)
local Regard = require(script.Parent.Regard)
local Tenues = require(script.Parent.Tenues)
local Vehicule = require(script.Parent.Vehicule)
local UI = require(script.Parent.Composants)

local Fermiers = {}

local rad = math.rad
local GESTURE = 0.62 -- durée d'un geste à l'écran, en secondes
local BITS = 9 -- ce qui vole pendant un geste : gouttes, graines, brins
local CALM = 90 -- studs : plus loin, un employé ne bouge qu'une image sur deux, sans que cela se voie
local WIDE = 12 -- un employé, ce qu'il porte ou conduit, et son ombre
local SWAP = 12 -- studs : le livreur qui change de véhicule au garage se retrouve aussitôt dans l'autre
local STATUS = { noSeed = "🌱", noWheat = "🌾", noFlour = "🥣", noEgg = "🥚", full = "📦", noWater = "seau", price = "💰" } -- ce qui l'arrête, en bulle
-- La bulle : son côté, sa hauteur au-dessus de l'employé, la distance où elle apparaît et celle où elle commence à rétrécir
local BUBBLE, ABOVE, BUBBLE_REACH, BUBBLE_FULL = 40, 5.6, 150, 45
-- L'outil de chaque geste ; "" : les mains libres. Seul le fermier garde sa houe au repos.
local TOOL_OF = { hoe = "hoe", plant = "seed", water = "can", harvest = "sickle", idle = "hoe", take = "" }
local KEEPER_TOOL_OF = { plant = "seed", water = "can" }
local WATER = Color3.fromRGB(110, 190, 245)
local SEED = Color3.fromRGB(245, 205, 90)
local WHEAT = Color3.fromRGB(240, 200, 80)

type Rig = {
	kind: string,
	model: Model,
	pieces: { Figurine.Piece },
	tools: { [string]: { model: Model, parts: { BasePart }, offsets: { CFrame } } },
	bits: { BasePart }, -- gouttes, graines ou brins qui volent ; créés au premier geste qui en a besoin
	flying: string, -- le geste qui les fait voler ; vide : aucun
	seen: { boolean }, -- ceux qui se voient à cette image
	held: string?, -- l'outil qu'il a en main
	late: number, -- secondes écoulées depuis sa dernière image
	rank: number, -- pair ou impair : l'image où il bouge, de loin
	bubble: Flottant.Label?, -- ce qui l'arrête, tant que cela dure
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

-- La bulle qui dit ce qui l'arrête : le dessin de ce qui manque, et un petit panneau « attention » dans un coin
local function speak(model: Model, icon: string): Flottant.Label
	local label = Flottant.new(model:FindFirstChildWhichIsA("BasePart") :: BasePart, "Bulle", BUBBLE + 4, BUBBLE + 10, ABOVE, BUBBLE_REACH, false, BUBBLE_FULL)
	UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, BUBBLE),
		Size = UDim2.fromOffset(11, 11),
		Rotation = 45,
		BackgroundColor3 = UI.Colors.cream,
		Parent = label.root,
	}, { UI.stroke(UI.Colors.outline, 2.5) })
	local face = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(BUBBLE, BUBBLE),
		BackgroundColor3 = UI.Colors.cream,
		ZIndex = 2,
		Parent = label.root,
	}, { UI.corner(12), UI.stroke(UI.Colors.outline, 2.5) })
	UI.emoji(face, icon, UDim2.fromScale(0.5, 0.5), 28)
	UI.emoji(face, "attention", UDim2.new(1, -2, 0, 1), 19, 5)
	return label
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
	return { kind = kind, model = model, pieces = pieces, tools = tools, bits = {}, flying = "", seen = {}, held = nil, late = 0, rank = 0, bubble = nil, position = Vector3.zero, yaw = 0, clock = 0, stride = 0, status = "", crates = {}, loadKey = "", train = nil, corps = nil, route = nil, routeKey = "", bend = 0 }
end

-- Ce qui vole pendant chaque geste : eau du seau, graines semées, brins coupés. Leur couleur et leur taille.
local FLIES: { [string]: { any } } = {
	water = { WATER, Vector3.new(0.13, 0.26, 0.13) },
	plant = { SEED, Vector3.one * 0.13 },
	harvest = { WHEAT, Vector3.new(0.07, 0.4, 0.07) },
}

local function scatter(rig: Rig, action: string, phase: number, base: CFrame, spout: CFrame, parts: { BasePart }, frames: { CFrame })
	local look = FLIES[action]
	local flying = if look then action else ""
	if flying ~= rig.flying then
		rig.flying = flying
		for i = #rig.bits + 1, if look then BITS else 0 do
			rig.bits[i] = ModeleFermier.part(rig.model, Vector3.one * 0.16, base, WATER)
		end
		for i, bit in rig.bits do
			if look then
				bit.Color, bit.Size, bit.Transparency = look[1], look[2], 1
				rig.seen[i] = false
			end
			bit.Parent = if look then rig.model else nil
		end
	end
	if not look then
		return
	end
	for i, bit in rig.bits do
		local cf: CFrame? = nil
		local t = (phase * 2 + i / #rig.bits) % 1
		local spread = (i % 3 - 1) * 0.3
		if action == "water" then
			local from = spout.Position
			cf = CFrame.new(from) * base.Rotation * CFrame.new(spread * t, -t * t * math.max(0, from.Y - base.Position.Y), -t * 0.9)
		elseif action == "plant" and phase > 0.3 then
			local s = math.clamp((phase - 0.3) * 1.7 + (i % 3) * 0.08, 0, 1)
			if s < 0.98 then
				cf = base * CFrame.new(0.5 + spread * (1 + s * 3), 2.4 - s * s * 2.3, -1.3 - s * 1.2 - (i % 2) * 0.3)
			end
		elseif action == "harvest" and phase > 0.65 then
			local s = (phase - 0.65) / 0.35
			local angle = i * 2.4
			cf = base * CFrame.new(math.cos(angle) * s * 1.6, 0.8 + math.sin(s * math.pi) * 1.1, -2 + math.sin(angle) * s) * CFrame.Angles(s * 4 + i, i, 0)
		end
		if rig.seen[i] ~= (cf ~= nil) then
			rig.seen[i] = cf ~= nil
			bit.Transparency = if cf then 0 else 1
		end
		if cf then
			table.insert(parts, bit)
			table.insert(frames, cf)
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
	local rigs: { [BasePart]: Rig } = {}
	local hired = 0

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
		hired += 1
		rig.rank = hired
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
	local count = 0 -- images affichées
	RunService.Heartbeat:Connect(function(elapsed)
		table.clear(parts)
		table.clear(frames)
		count += 1
		local eye = Regard.suivre()
		local now = workspace:GetServerTimeNow()
		for anchor, rig in rigs do
			local driving = rig.kind == "courier"
			local far = (rig.position - eye).Magnitude
			rig.late += elapsed
			local rest = if not Regard.voit(rig.position, WIDE) then Regard.REPOS elseif far > CALM and not driving then 2 else 1
			if (count + rig.rank) % rest ~= 0 then
				continue
			end
			local dt = rig.late
			rig.late = 0
			local step, walking, yaw = move(rig, anchor, now, dt)
			if far > (if driving then Config.Workers.courier.drawDistance else Config.Workers.farmer.drawDistance) then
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
			local p = Poses.pose(shown, phase, rig.clock)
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
			local joints = Poses.solve(base, p, seated)
			Figurine.poser(rig.pieces, joints, parts, frames)

			-- L'outil du geste en cours ; le sac de graines se tient à gauche
			local wanted = if rig.kind == "porter" or driving then "" elseif rig.kind ~= "farmer" then KEEPER_TOOL_OF[action] or "" else TOOL_OF[action] or "hoe"
			local hand = joints[if wanted == "seed" then "foreL" else "foreR"] * CFrame.new(ModeleFermier.hand)
			local grip = CFrame.new(hand.Position) * base.Rotation * CFrame.Angles(rad(p.tool), 0, 0)
			if wanted == "seed" then
				grip = CFrame.new(hand.Position) * base.Rotation * CFrame.new(0, 0.75, -0.15)
			elseif wanted == "can" and walking then
				grip *= CFrame.Angles(0, rad(90), 0) -- la poignée d'avant en arrière dans le poing
			end
			if wanted ~= rig.held then
				rig.held = wanted
				for kind, tool in rig.tools do
					tool.model.Parent = if kind == wanted then rig.model else nil
				end
			end
			local tool = rig.tools[wanted]
			if tool then
				for i, part in tool.parts do
					table.insert(parts, part)
					table.insert(frames, grip * tool.offsets[i])
				end
			end
			-- Bord du seau, d'où tombe l'eau
			scatter(rig, shown, phase, base, grip * CFrame.new(0, -0.6, -0.78), parts, frames)

			local status = (anchor:GetAttribute("Status") or "") :: string
			if status ~= rig.status then
				rig.status = status
				if rig.bubble then
					(rig.bubble.root.Parent :: Instance):Destroy()
				end
				rig.bubble = if STATUS[status] then speak(rig.model, STATUS[status]) else nil
			end
			if rig.bubble then
				rig.bubble.lift(ABOVE + math.sin(rig.clock * 3) * 0.12)
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)

	-- L'employé qu'on vient d'engager salue dans un message
	ctx.onEvent("bought", function(key: string)
		if Tenues.employes[key] then
			ctx.message(ctx.tr("msg_" .. key .. "Starts"), "build", "👷")
		end
	end)
end

return Fermiers
