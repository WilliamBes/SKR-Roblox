-- La barre d'inventaire (houe, graines, seau) et les gestes sur le champ : toucher ou cliquer une
-- case, glisser la souris, ou garder le bouton « travailler » appuyé en marchant. Le bon outil vient tout seul en main : celui
-- que demande la case touchée ou, bouton appuyé, celui qui sert encore autour du joueur (voir Travail.bestTool).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Champ = require(ReplicatedStorage.Shared.Champ)
local Config = require(ReplicatedStorage.Shared.Config)
local Semences = require(ReplicatedStorage.Shared.Semences)
local Travail = require(ReplicatedStorage.Shared.Travail)
local Tutoriel = require(ReplicatedStorage.Shared.Tutoriel)
local Cases = require(script.Parent.Cases)
local UI = require(script.Parent.Composants)

local Inventaire = {}

local SLOT = 84 -- côté d'une case de la barre
local GAP = 12
-- Compteur de chaque rareté : largeur, hauteur, puis hauteur de la zone à toucher. Plus grand au doigt
local PILL, TALL, REACH = 54, 27, 40
if UserInputService.TouchEnabled then
	PILL, TALL, REACH = 66, 32, 60
end
local ICONS = { hoe = "houe", seed = "🌱", can = "seau" }
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three }
local WORK_KEY = Enum.KeyCode.F
local RESEND = 0.6 -- secondes avant de redemander le même geste, le temps que le serveur réponde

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
	local pills: { { pill: UI.Pill, stroke: UIStroke } } = {}
	local plot = 1 -- la parcelle où il travaille : les compteurs montrent les graines de sa culture

	local function highlight()
		for tool, button in slots do
			UI.recolor(button, if tool == selected then "sel" else "card")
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
		local button, _, label = UI.tile({
			Name = tool,
			Position = UDim2.fromOffset((i - 1) * (SLOT + GAP), 0),
			Size = UDim2.fromOffset(SLOT, SLOT),
			Parent = bar,
		}, ICONS[tool], ctx.tr("tool_" .. tool), "card", function()
			choose(tool)
		end)
		slots[tool] = button
		details[tool] = label
	end
	highlight()

	-- Au-dessus des graines, un compteur par rareté : le toucher choisit la graine à planter
	local seedSlot = table.find(Travail.TOOLS, "seed") :: number
	local middle = (seedSlot - 1) * (SLOT + GAP) + SLOT / 2
	for rarity, info in Config.Rarities do
		local x = middle + (rarity - (#Config.Rarities + 1) / 2) * (PILL + 5)
		-- La zone touchable dépasse l'étiquette, pour le doigt
		local touch = UI.make("TextButton", {
			Name = "Rarete" .. rarity,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(x, -4),
			Size = UDim2.fromOffset(PILL + 5, REACH),
			BackgroundTransparency = 1,
			Text = "",
			Parent = bar,
		})
		local pill = UI.pill({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.fromOffset(PILL, TALL), Parent = touch }, "0", info.tone)
		pills[rarity] = { pill = pill, stroke = pill.frame:FindFirstChildOfClass("UIStroke") :: UIStroke }
		touch.Activated:Connect(function()
			choose("seed")
			if ctx.state then
				ctx.send("seed", rarity, Semences.crop(Config, ctx.state, plot))
			end
		end)
	end

	-- Encore au-dessus, dès qu'il a le choix : ce qu'on plante sur cette parcelle. Le toucher passe à la culture suivante
	local cropButton, cropFace = UI.bubbleButton({
		Name = "Culture",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(middle, -REACH - 10),
		Size = UDim2.fromOffset(188, 52),
		Visible = false,
		Parent = bar,
	}, "card", 16, function()
		if ctx.state then
			ctx.send("crop", plot, Semences.after(Config, ctx.state, plot))
		end
	end)
	local cropIcon = UI.emoji(cropFace, Config.Items[Semences.FIRST].icon, UDim2.new(0, 30, 0.5, 0), 38)
	UI.note({ Position = UDim2.fromOffset(54, 5), Size = UDim2.new(1, -84, 0, 16), Max = 14, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("crop_plant"), Parent = cropFace })
	local cropName = UI.text({ Position = UDim2.fromOffset(54, 22), Size = UDim2.new(1, -84, 0, 22), Max = 20, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.ink, Text = "", Parent = cropFace })
	UI.glyph(cropFace, "right", UDim2.new(1, -18, 0.5, 0), 20, UI.Tones.orange[2])

	local function count(state: any)
		local crop = Semences.crop(Config, state, plot)
		local seeds = Semences.stock(state, crop)
		details.seed.Text = tostring(Travail.seedCount(state, crop))
		UI.setEmoji(cropIcon, Config.Items[crop].icon)
		cropName.Text = ctx.tr("item_" .. crop)
		details.can.Text = math.floor(state.can) .. " / " .. Travail.tools(Config, state).can
		local planted = Travail.seedRarity(state, crop)
		for rarity, entry in pills do
			entry.pill.set(tostring(seeds[rarity]))
			entry.stroke.Color = if rarity == planted then Color3.new(1, 1, 1) else UI.Tones[Config.Rarities[rarity].tone][3]
			entry.stroke.Thickness = if rarity == planted then 3.5 else 2
		end
	end
	ctx.onState(count)

	----------------------------------------------------------------------------------------------------
	-- Gestes sur les cases

	local sent: { [Instance]: { at: number, action: string } } = {}

	local function mine(tile: Instance): boolean
		local parcel = tile.Parent
		local folder = parcel and parcel.Parent
		local farm = folder and folder.Parent
		return farm ~= nil and farm:GetAttribute("Owner") == player.UserId
	end

	-- Le geste que cet outil (celui en main, sans précision) ferait sur cette case
	local function actionOn(tile: Instance, tool: string?): string?
		local cell = { s = tile:GetAttribute("S"), t = tile:GetAttribute("T"), w = tile:GetAttribute("W") }
		local action = Champ.action(cell, tool or selected, workspace:GetServerTimeNow())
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
		if not tile or send(tile) then
			return
		end
		for _, tool in Travail.TOOLS do
			if actionOn(tile, tool) then
				choose(tool)
				send(tile)
				return
			end
		end
	end

	-- La case à travailler la plus proche, à portée de bras ; ou n'importe laquelle des siennes
	local function nearest(position: Vector3, radius: number, workable: boolean): BasePart?
		local best, bestDistance = nil, radius
		for tile, place in Cases.miennes() do
			local distance = Vector2.new(place.X - position.X, place.Z - position.Z).Magnitude
			if distance <= bestDistance and (not workable or actionOn(tile)) then
				best, bestDistance = tile, distance
			end
		end
		return best
	end

	-- Prend l'outil qui sert à cet endroit du champ, si celui en main n'y a plus rien à faire. Pendant le tutoriel, celui de
	-- l'objectif passe avant celui en main
	local function adapt(position: Vector3)
		local work: { [string]: number } = {}
		for tile, place in Cases.miennes() do
			if Vector2.new(place.X - position.X, place.Z - position.Z).Magnitude <= Config.Field.workRadius then
				for _, tool in Travail.TOOLS do
					if actionOn(tile, tool) then
						work[tool] = (work[tool] or 0) + 1
					end
				end
			end
		end
		local state = ctx.state
		if not state then
			return
		end
		local ready = { hoe = true, seed = Travail.seedCount(state, Semences.crop(Config, state, plot)) > 0, can = state.can >= 1 }
		local goal = if state.guide then Tutoriel.TOOL[state.guide.goal] else nil
		local first = if goal and ready[goal] and (work[goal] or 0) > 0 then goal else selected
		local tool = Travail.bestTool(first, work, ready)
		if tool then
			choose(tool)
		end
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
	}, "go", 54)
	UI.emoji(workFace, "✋", UDim2.fromScale(0.5, 0.4), 54)
	local workLabel = UI.text({ Position = UDim2.new(0, 14, 1, -35), Size = UDim2.new(1, -28, 0, 20), Max = 16, Text = "", Tone = "go", Parent = workFace })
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

	-- Un appui bref compte aussi, même s'il commence et finit entre deux gestes
	local pressed = false
	hold.Pressed:Connect(function()
		pressed = not ctx.fenetres.any()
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
			elseif (holding or pressed) and root and root:IsA("BasePart") then
				adapt(root.Position)
				tile = nearest(root.Position, Config.Field.workRadius, true)
			end
			pressed = false
			if tile then
				send(tile)
			end
		end
		if sinceButton >= 0.3 then
			sinceButton = 0
			local tile = if root and root:IsA("BasePart") then nearest(root.Position, Config.Field.buttonRadius, false) else nil
			local here = if tile then tile:GetAttribute("Parcel") else nil
			local state = ctx.state
			if here and here ~= plot then
				plot = here
				if state then
					count(state)
				end
			end
			local free = tile ~= nil and not ctx.fenetres.any()
			workButton.Visible = holding or free
			cropButton.Visible = free and state ~= nil and #Semences.list(Config, state) > 1
		end
	end)
end

return Inventaire
