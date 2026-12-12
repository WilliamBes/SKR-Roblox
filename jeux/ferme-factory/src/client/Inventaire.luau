-- La barre d'inventaire (houe, graines, seau) et les gestes sur le champ : toucher ou cliquer une
-- case, glisser la souris, ou garder le bouton « travailler » appuyé en marchant.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local Travail = require(ReplicatedStorage.Shared.Travail)
local UI = require(script.Parent.Composants)

local Inventaire = {}

local SLOT = 84 -- côté d'une case de la barre
local GAP = 12
local PILL = 34 -- largeur d'un compteur de rareté
local ICONS = { seed = "🌱", can = "💧" } -- Roblox n'affiche pas l'émoji du seau, ni celui de la houe
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
local WORK_KEY = Enum.KeyCode.F
local RESEND = 0.6 -- secondes avant de redemander le même geste, le temps que le serveur réponde

-- Houe dessinée : manche en biais, virole et large lame tournée vers le bas
local function hoeIcon(parent: Instance)
	local box = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromOffset(44, 44),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local function bar(x: number, y: number, width: number, height: number, rotation: number, color: Color3)
		UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(width, height),
			Rotation = rotation,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = box,
		}, { UI.corner(3), UI.stroke(UI.Colors.dark, 2) })
	end
	bar(19, 25, 46, 7, -45, Color3.fromRGB(226, 172, 108))
	bar(33, 11, 10, 10, -45, Color3.fromRGB(110, 118, 134))
	bar(38, 21, 13, 24, -20, Color3.fromRGB(214, 222, 234))
end

function Inventaire.start(ctx: any)
	local player = ctx.player
	local camera = workspace.CurrentCamera
	local selected = Travail.TOOLS[1]
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

	local bar = UI.make("Frame", {
		Name = "Inventaire",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(#Travail.TOOLS * (SLOT + GAP) - GAP, SLOT),
		BackgroundTransparency = 1,
		Parent = ctx.gui,
	})

	local slots: { [string]: TextButton } = {}
	local details: { [string]: TextLabel } = {}
	local pills: { { label: TextLabel, stroke: UIStroke } } = {}

	local function highlight()
		for tool, button in slots do
			UI.recolor(button, if tool == selected then UI.Colors.orange else UI.Colors.card)
		end
	end

	local function choose(tool: string)
		if tool ~= selected then
			selected = tool
			highlight()
			ctx.send("hold", tool) -- le personnage le prend en main
		end
	end

	for i, tool in Travail.TOOLS do
		local button, face = UI.bubbleButton({
			Name = tool,
			Position = UDim2.fromOffset((i - 1) * (SLOT + GAP), 0),
			Size = UDim2.fromOffset(SLOT, SLOT),
			Parent = bar,
		}, UI.Colors.card, 18, function()
			choose(tool)
		end)
		slots[tool] = button
		if ICONS[tool] then
			UI.emoji(face, ICONS[tool], UDim2.fromScale(0.5, 0.4), 42)
		else
			hoeIcon(face)
		end
		details[tool] = UI.text({ Position = UDim2.new(0, 4, 1, -27), Size = UDim2.new(1, -8, 0, 23), Text = ctx.tr("tool_" .. tool), Parent = face })
	end
	highlight()

	-- Au-dessus des graines, un compteur par rareté : le toucher choisit la graine à planter
	local seedSlot = table.find(Travail.TOOLS, "seed") :: number
	local middle = (seedSlot - 1) * (SLOT + GAP) + SLOT / 2
	for rarity, info in Config.Rarities do
		local x = middle + (rarity - (#Config.Rarities + 1) / 2) * (PILL + 5)
		local pill = UI.make("TextButton", {
			Name = "Rarete" .. rarity,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(x, -8),
			Size = UDim2.fromOffset(PILL, 30),
			BackgroundColor3 = UI.rgb(info.color),
			Text = "",
			Parent = bar,
		}, { UI.corner(10) })
		local stroke = UI.stroke(UI.Colors.dark, 2)
		stroke.Parent = pill
		local label = UI.text({ Position = UDim2.fromOffset(2, 4), Size = UDim2.new(1, -4, 1, -8), Text = "0", Parent = pill })
		pills[rarity] = { label = label, stroke = stroke }
		pill.Activated:Connect(function()
			choose("seed")
			ctx.send("seed", rarity)
		end)
	end

	ctx.onState(function(state)
		details.seed.Text = tostring(Travail.seedCount(state))
		details.can.Text = math.floor(state.can) .. " / " .. Travail.tools(Config, state).can
		local planted = Travail.seedRarity(state)
		for rarity, pill in pills do
			pill.label.Text = tostring(state.seeds[rarity])
			pill.stroke.Color = if rarity == planted then Color3.new(1, 1, 1) else UI.Colors.dark
			pill.stroke.Thickness = if rarity == planted then 4 else 2
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- Gestes sur les cases

	local sent: { [Instance]: { at: number, action: string } } = {}

	local function mine(tile: Instance): boolean
		local parcel = tile.Parent
		local folder = parcel and parcel.Parent
		local farm = folder and folder.Parent
		return farm ~= nil and farm:GetAttribute("Owner") == player.UserId
	end

	local function actionOn(tile: Instance): string?
		local cell = { s = tile:GetAttribute("S"), t = tile:GetAttribute("T"), w = tile:GetAttribute("W") }
		local action = Champ.action(cell, selected, workspace:GetServerTimeNow())
		local last = sent[tile]
		if last and last.action == action and os.clock() - last.at < RESEND then
			return nil
		end
		return action
	end

	local function send(tile: Instance): boolean
		local action = actionOn(tile)
		if not action then
			return false
		end
		sent[tile] = { at = os.clock(), action = action }
		ctx.send("work", selected, tile:GetAttribute("Parcel"), tile:GetAttribute("Index"))
		return true
	end

	-- Case du joueur sous un point de l'écran
	local function tileAt(x: number, y: number): BasePart?
		local ray = camera:ScreenPointToRay(x, y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local character = player.Character
		if character then
			params.FilterDescendantsInstances = { character }
		end
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
		local part = hit and hit.Instance
		if part and part:IsA("BasePart") and part:HasTag("Case") and mine(part) then
			return part
		end
		return nil
	end

	local function tap(x: number, y: number)
		local tile = tileAt(x, y)
		if tile and not send(tile) then
			local state = tile:GetAttribute("S")
			if selected == "seed" and state == Champ.DIRT then
				ctx.message(ctx.tr("hint_hoeFirst"))
			elseif selected ~= "seed" and state == Champ.TILLED then
				ctx.message(ctx.tr("hint_plantFirst"))
			end
		end
	end

	-- La case à travailler la plus proche, à portée de bras ; ou n'importe laquelle des siennes
	local function nearest(position: Vector3, radius: number, workable: boolean): BasePart?
		local best, bestDistance = nil, radius
		for _, tile in CollectionService:GetTagged("Case") do
			if tile:IsA("BasePart") then
				local offset = tile.Position - position
				local distance = Vector2.new(offset.X, offset.Z).Magnitude
				if distance <= bestDistance and mine(tile) and (not workable or actionOn(tile)) then
					best, bestDistance = tile, distance
				end
			end
		end
		return best
	end

	----------------------------------------------------------------------------------------------------
	-- Bouton « travailler », clavier et manette

	local context = Instance.new("InputContext")
	context.Name = "Champ"
	local function inputAction(name: string, keys: { Enum.KeyCode }): InputAction
		local action = Instance.new("InputAction")
		action.Name = name
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = action
		end
		action.Parent = context
		return action
	end
	for i, tool in Travail.TOOLS do
		inputAction(tool, { KEYS[i] }).Pressed:Connect(function()
			choose(tool)
		end)
	end
	inputAction("suivant", { Enum.KeyCode.ButtonR1 }).Pressed:Connect(function()
		choose(Travail.TOOLS[table.find(Travail.TOOLS, selected) :: number % #Travail.TOOLS + 1])
	end)
	local hold = inputAction("travailler", { WORK_KEY, Enum.KeyCode.ButtonR2 })
	context.Parent = ReplicatedStorage

	local workButton, workFace = UI.bubbleButton({
		Name = "Travailler",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -190),
		Size = UDim2.fromOffset(108, 108),
		Visible = false,
		Parent = ctx.gui,
	}, UI.Colors.green, 54)
	UI.emoji(workFace, "✋", UDim2.fromScale(0.5, 0.4), 54)
	local workLabel = UI.text({ Position = UDim2.new(0, 8, 1, -34), Size = UDim2.new(1, -16, 0, 24), Text = "", Parent = workFace })
	local touch = Instance.new("InputBinding")
	touch.UIButton = workButton
	touch.Parent = hold

	local function label()
		local text = ctx.tr("ui_work")
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			text ..= " [" .. UserInputService:GetStringForKeyCode(WORK_KEY) .. "]"
		end
		workLabel.Text = text
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(label)
	label()

	-- Souris : un clic travaille la case visée, et glisser en travaille d'autres
	local painting = false
	local mouse = Vector3.zero
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 and not ctx.fenetres.any() then
			painting = true
			mouse = input.Position
			tap(mouse.X, mouse.Y)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			mouse = input.Position
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			painting = false
		end
	end)
	-- Doigt : un toucher bref (glisser sert à tourner la caméra)
	UserInputService.TouchTapInWorld:Connect(function(position, processed)
		if not processed and not ctx.fenetres.any() then
			tap(position.X, position.Y)
		end
	end)

	local sinceWork, sinceButton = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		sinceWork += dt
		sinceButton += dt
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local holding = hold:GetState() == true
		if sinceWork >= Config.Field.workInterval and not ctx.fenetres.any() then
			sinceWork = 0
			local tile = nil
			if painting then
				tile = tileAt(mouse.X, mouse.Y)
			elseif holding and root and root:IsA("BasePart") then
				tile = nearest(root.Position, Config.Field.workRadius, true)
			end
			if tile then
				send(tile)
			end
		end
		if sinceButton >= 0.3 then
			sinceButton = 0
			local close = root ~= nil and root:IsA("BasePart") and nearest(root.Position, Config.Field.buttonRadius, false) ~= nil
			workButton.Visible = holding or (close and not ctx.fenetres.any())
		end
	end)
end

return Inventaire
