-- La place : bloc géant à casser ensemble, presse à joueurs et personnages aplatis.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Format = require(ReplicatedStorage.Commun.Format)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Effets = require(script.Parent.Effets)
local Fenetres = require(script.Parent.Fenetres)
local Hud = require(script.Parent.Hud)
local ModeleBloc = require(script.Parent.ModeleBloc)
local Pate = require(script.Parent.Pate)

local Geant = {}

local SCALE = 4.2
local PLATE_UP, PLATE_DOWN = 20, 0.6

----------------------------------------------------------------------------------------------------
-- Personnages aplatis : chaque écran cache le vrai personnage et montre une copie écrasée qui le suit

local flats: { [Model]: any } = {}

local function unflatten(character: Model)
	local flat = flats[character]
	if flat then
		flats[character] = nil
		flat.model:Destroy()
		for _, item in flat.items do
			if item.source.Parent then
				item.source.LocalTransparencyModifier = 0
			end
		end
		if character.PrimaryPart then
			Effets.confetti(character.PrimaryPart.Position, 0.5)
		end
	end
end

local function flatten(character: Model)
	if flats[character] then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Crepe"
	local items = {}
	for _, source in character:GetDescendants() do
		if source:IsA("BasePart") and source.Transparency < 1 and source.Name ~= "HumanoidRootPart" then
			local copy = source:Clone()
			for _, child in copy:GetDescendants() do
				if not child:IsA("SurfaceAppearance") and not child:IsA("DataModelMesh") and not child:IsA("Decal") then
					child:Destroy()
				end
			end
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanTouch = false
			copy.CanQuery = false
			copy.LocalTransparencyModifier = 0
			copy.Parent = model
			local mesh = copy:FindFirstChildOfClass("SpecialMesh")
			table.insert(items, { source = source, copy = copy, size = source.Size, mesh = mesh, meshScale = mesh and mesh.Scale })
		end
	end
	model.Parent = workspace
	flats[character] = { model = model, items = items, start = os.clock() }
	if character.PrimaryPart then
		Effets.splash(character.PrimaryPart.Position, Color3.fromHex("ff5fb0"), 16)
	end
end

local function updateFlats()
	for character, flat in flats do
		local root = character.PrimaryPart
		if not character.Parent or not root then
			unflatten(character)
			continue
		end
		local grow = math.min(1, (os.clock() - flat.start) / 0.12)
		local wobble = math.sin(os.clock() * 12) * 0.05
		local sx, sy = 1 + 0.75 * grow + wobble, 1 - 0.9 * grow
		-- Le sol sous le personnage
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local floor = root.CFrame * CFrame.new(0, -(root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)), 0)
		for _, item in flat.items do
			if item.source.Parent then
				item.source.LocalTransparencyModifier = 1
				local cf, size = Pate.squash({ part = item.copy, cframe = floor:ToObjectSpace(item.source.CFrame), size = item.size }, sx, sy, sx)
				item.copy.CFrame = floor * cf
				if item.mesh then
					item.mesh.Scale = item.meshScale * (size / item.size)
				else
					item.copy.Size = size
				end
			end
		end
	end
end

local function watch(player: Player)
	local function added(character: Model)
		character:GetAttributeChangedSignal("Flat"):Connect(function()
			if character:GetAttribute("Flat") then
				flatten(character)
			else
				unflatten(character)
			end
		end)
	end
	player.CharacterAdded:Connect(added)
	player.CharacterRemoving:Connect(unflatten)
	if player.Character then
		added(player.Character)
	end
end

----------------------------------------------------------------------------------------------------

function Geant.start(ctx: any)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	-- Plaque de la presse à joueurs
	local crushAt = Carte.crush()
	local plate = Instance.new("Model")
	plate.Name = "PlaqueJoueurs"
	local pieces = {}
	local function piece(height: number, diameter: number, y: number, color: string, neon: boolean?)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(height, diameter, diameter)
		p.Color = Color3.fromHex(color)
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.Parent = plate
		table.insert(pieces, { part = p, offset = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2) })
	end
	piece(0.5, 17, 0.25, "3a2a5c")
	piece(2, 18, 1.4, "3aa8ff")
	piece(0.6, 18.6, 1.1, "ffffff")
	piece(1.4, 9, 3, "ffd43b")
	piece(24, 4, 15, "d6dcee")
	local function setPlate(y: number)
		for _, p in pieces do
			p.part.CFrame = crushAt * CFrame.new(0, y, 0) * p.offset
		end
	end
	setPlate(PLATE_UP)
	plate.Parent = workspace
	local value = Instance.new("NumberValue")
	value.Value = PLATE_UP
	value.Changed:Connect(setPlate)

	ctx.onEvent("crush", function()
		-- La plaque frémit, tombe d'un coup, puis remonte
		local started = os.clock()
		while os.clock() - started < Config.Crush.windup do
			setPlate(PLATE_UP + math.sin(os.clock() * 45) * 0.3)
			RunService.RenderStepped:Wait()
		end
		value.Value = PLATE_UP + 0.01
		local fall = TweenService:Create(value, TweenInfo.new(Config.Crush.fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = PLATE_DOWN })
		fall:Play()
		fall.Completed:Wait()
		local position = ctx.player.Character and ctx.player.Character.PrimaryPart and ctx.player.Character.PrimaryPart.Position
		if position and (position - crushAt.Position).Magnitude < 60 then
			Effets.shake(1.6)
			ctx.sound("slam", 0.8)
			ctx.sound("splat")
		end
		Effets.wave(crushAt.Position + Vector3.new(0, 0.4, 0), Color3.fromHex("ff5fb0"), 46)
		task.wait(0.35)
		TweenService:Create(value, TweenInfo.new(1.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = PLATE_UP }):Play()
	end)

	-- Panneaux de la place : traduits ici
	local function sign(position: Vector3, width: number, key: string, color: string)
		local host = Instance.new("Part")
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.Transparency = 1
		host.Size = Vector3.one
		host.Position = position
		host.Parent = plate
		local gui = UI.make("BillboardGui", { Size = UDim2.fromScale(width, width * 0.2), LightInfluence = 0, MaxDistance = 170, Parent = host })
		local label = UI.text({ Size = UDim2.fromScale(1, 1), Text = ctx.tr(key), TextColor3 = Color3.fromHex(color), Parent = gui });
		(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = true
		ctx.onLanguage(function()
			label.Text = ctx.tr(key)
		end)
		return label
	end
	sign(crushAt.Position + Vector3.new(0, 41, 0), 30, "sign_crush", "ffe14a")

	-- Bloc géant
	local giantAt = Carte.giant()
	local pate: any = nil
	local bounce = 0
	local function clear()
		if pate then
			pate:destroy()
			pate = nil
		end
	end
	local function show()
		clear()
		pate = ModeleBloc.build("party", 1)
		pate.model.Parent = workspace
	end
	ctx.onEvent("giantDrop", function(from: string?)
		show()
		local started = os.clock()
		local mine = pate
		while pate == mine and os.clock() - started < 0.9 do
			local t = (os.clock() - started) / 0.9
			mine:pose(giantAt * CFrame.new(0, 120 * (1 - t * t), 0) * CFrame.Angles(0, t * 5, 0), SCALE, 0.9, 1.15, 0.9)
			RunService.RenderStepped:Wait()
		end
		bounce = 1.4
		Effets.wave(giantAt.Position + Vector3.new(0, 0.5, 0), Color3.fromHex("38d8ff"), 70)
		Effets.shake(1)
		ctx.sound("slam", 0.7)
		ctx.message(if from then ctx.tr("giant_from", { from }) else ctx.tr("giant_here"), "sel")
	end)
	ctx.onEvent("giantHit", function(userId: number)
		bounce = math.min(1.2, bounce + 0.35)
		if userId == ctx.player.UserId then
			ctx.sound("hit", 0.8 + math.random() * 0.5)
			Effets.sparkle(giantAt.Position + Vector3.new(math.random(-6, 6), math.random(5, 14), math.random(-6, 6)), Color3.fromHex("ffe14a"), 0.4)
		end
	end)
	ctx.onEvent("giantPop", function()
		clear()
		local center = giantAt.Position + Vector3.new(0, 9, 0)
		for i = 0, 2 do
			Effets.confetti(center + Vector3.new(0, i * 4, 0), 3)
		end
		Effets.splash(center, Color3.fromHex("a04bff"), 34)
		Effets.wave(giantAt.Position + Vector3.new(0, 0.5, 0), Color3.fromHex("ff5fb0"), 90)
		Effets.shake(1.4)
		ctx.sound("slam", 0.6)
		ctx.sound("level")
	end)
	ctx.onEvent("giantGift", function(name: string)
		ctx.message(ctx.tr("giant_gift", { name }), "pink")
	end)

	-- Boutons d'action sur la place, et compte à rebours
	local smash = Fenetres.action(ctx.gui, UDim2.new(0.5, -150, 1, -238), UDim2.fromOffset(300, 92), "pink", function()
		ctx.send("hitGiant")
	end, 46)
	smash.button.Name = "Frapper"
	smash.button.Visible = false
	local flat = Fenetres.action(ctx.gui, UDim2.new(0.5, -130, 1, -214), UDim2.fromOffset(260, 70), "red", function()
		ctx.send("crush")
	end, 34)
	flat.button.Name = "Aplatir"
	flat.button.Visible = false
	local board = Instance.new("Part")
	board.Anchored = true
	board.CanCollide = false
	board.CanQuery = false
	board.Transparency = 1
	board.Size = Vector3.one
	board.Position = giantAt.Position + Vector3.new(0, 7, 0)
	board.Parent = plate
	local boardGui = UI.make("BillboardGui", { Size = UDim2.fromScale(24, 7), LightInfluence = 0, MaxDistance = 170, Parent = board })
	local title = UI.text({ Size = UDim2.fromScale(1, 0.5), Parent = boardGui })
	local timer = UI.text({ Position = UDim2.fromScale(0, 0.52), Size = UDim2.fromScale(1, 0.42), TextColor3 = Color3.fromHex("ffe14a"), Parent = boardGui })
	local life = UI.bar(boardGui, UDim2.fromScale(0.1, 0.6), UDim2.fromScale(0.8, 0.28), "pink", true)
	-- Offrir un bloc géant : tout près de l'endroit où il tombe
	local gift = Hud.offer(ctx, ctx.gui, "giant", UDim2.new(0.5, -110, 1, -220), UDim2.fromOffset(220, 60), ctx.tr("giant_offer"), nil, "gift")
	local giftWanted = false
	ctx.onState(function()
		gift.Visible = giftWanted and ctx.canBuy("giant")
	end)

	task.spawn(function()
		while true do
			task.wait(0.15)
			local hp, max = workspace:GetAttribute("GiantHp") or 0, workspace:GetAttribute("GiantMax") or 0
			local alive = hp > 0
			local position = ctx.player.Character and ctx.player.Character.PrimaryPart and ctx.player.Character.PrimaryPart.Position
			local toGiant = if position then (position - giantAt.Position).Magnitude else math.huge
			local toCrush = if position then (position - crushAt.Position).Magnitude else math.huge
			local here = toGiant < Config.Giant.reach - 3
			-- Arrivé sur le serveur pendant qu'un bloc est déjà là
			if alive and not pate then
				show()
			end
			smash.set(ctx.tr("ui_smash"), "pink")
			smash.button.Visible = alive and here
			flat.set(ctx.tr("ui_crush"), "red")
			flat.button.Visible = not smash.button.Visible and toCrush < 22
			giftWanted = not alive and toGiant < 17 and not flat.button.Visible
			gift.Visible = giftWanted and ctx.canBuy("giant")
			title.Text = ctx.tr("sign_giant")
			board.Position = giantAt.Position + Vector3.new(0, if alive then 33 else 7, 0)
			life.frame.Visible = alive
			timer.Visible = not alive
			if alive then
				life.set(hp / max)
			else
				local left = (workspace:GetAttribute("GiantAt") or 0) - workspace:GetServerTimeNow()
				timer.Text = Format.time(left)
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		updateFlats()
		if pate and bounce >= 0 and (workspace:GetAttribute("GiantHp") or 0) > 0 then
			bounce *= math.exp(-5 * dt)
			local wave = math.sin(os.clock() * 16) * bounce * 0.12 + math.sin(os.clock() * 2.5) * 0.02
			if pate.model:GetAttribute("Landed") or bounce < 1 then
				pate.model:SetAttribute("Landed", true)
				pate:pose(giantAt, SCALE, 1 - wave * 0.6, 1 + wave, 1 - wave * 0.6)
			end
		end
	end)
end

return Geant
