-- L'arbre d'améliorations d'un bâtiment : une branche par amélioration, en alvéoles. Il s'ouvre en
-- marchant sur le panneau au sol. Glisser pour se déplacer ; molette, pincement ou + et − pour zoomer.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Arbre = require(ReplicatedStorage.Shared.Arbre)
local Config = require(ReplicatedStorage.Shared.Config)
local Dessins = require(ReplicatedStorage.Shared.Dessins)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Progression = require(ReplicatedStorage.Shared.Progression)
local UI = require(script.Parent.Composants)

local ArbreAmeliorations = {}

local HEIGHT = 92 -- hauteur d'une alvéole
local WIDTH = HEIGHT * math.sqrt(3) / 2
local STEP = 90 -- distance entre deux alvéoles d'une branche
local FIRST = 108 -- distance minimale entre le centre et la première
local LAYOUT = { width = WIDTH + 6, minimum = FIRST, step = STEP, fork = 160, spread = math.rad(34) }
local DRAG = 10 -- pixels à partir desquels un appui devient un glissement
local ZOOM_MIN, ZOOM_MAX, ZOOM_STEP = 0.45, 1.5, 1.2

local WHITE = Color3.new(1, 1, 1)
local GOLD = UI.Colors.gold
local TOO_EXPENSIVE = Color3.fromRGB(255, 92, 80)
local AFFORDABLE = Color3.fromRGB(140, 255, 150)

-- Alvéole pointue en haut, faite de trois rectangles tournés
local function hexagon(parent: GuiObject, height: number, color: Color3, zIndex: number)
	for _, turn in { 0, 60, 120 } do
		UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.ceil(height * math.sqrt(3) / 2), math.ceil(height / 2)),
			Rotation = turn,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = zIndex,
			Parent = parent,
		})
	end
end

local function label(parent: GuiObject, y: number, height: number, text: string, color: Color3?): TextLabel
	return UI.text({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromScale(0.82, height),
		Text = text,
		TextColor3 = color or WHITE,
		ZIndex = 3,
		Parent = parent,
	})
end

-- Dessin d'une branche ou d'un bâtiment, à la même place relative qu'un texte de la case
local function picture(cell: GuiObject, y: number, height: number, key: string)
	UI.emoji(cell, key, UDim2.fromScale(0.5, y + height / 2), math.floor(cell.Size.Y.Offset * height * 1.15), 3)
end

-- Ce que donne un rang : un texte, ou les icônes de ce qu'il concerne
local function gain(cell: GuiObject, y: number, height: number, text: string)
	local keys = Dessins.split(text)
	if not keys then
		label(cell, y, height, text)
		return
	end
	local side = math.floor(cell.Size.Y.Offset * height)
	for i, key in keys do
		UI.emoji(cell, key, UDim2.new(0.5, (i - (#keys + 1) / 2) * side, y + height / 2, 0), side, 3)
	end
end

-- Le nom d'une branche dit ce qu'elle améliore : l'employé, quand c'est lui
local function branchName(ctx: any, building: string, key: string): string
	local branch = Progression.branch(Config, building, key)
	return ctx.tr("branch_" .. (branch.name or branch.key), if branch.employee then { ctx.tr("name_" .. branch.employee) } else nil)
end

-- Effet d'un rang. Les réserves se comptent en caisses.
local function effect(ctx: any, building: string, key: string, value: number): string
	local text = Arbre.effect(Config, key, value)
	return if Arbre.inCrates(building, key) then ctx.tr("tree_crates", { text }) else text
end

-- Branches que l'arbre montre pour l'instant
local function shownBranches(state: any, building: string): { any }
	local list = {}
	for _, branch in Config.Trees[building] do
		if Progression.shown(state, building, branch) then
			table.insert(list, branch)
		end
	end
	return list
end

function ArbreAmeliorations.start(ctx: any)
	local player = ctx.player
	local fenetres = ctx.fenetres

	-- Les tailles relatives suivent déjà l'écran : l'UIScale du ScreenGui ne réduit que les pixels
	local screen = UI.make("Frame", { Name = "Arbre", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local window = fenetres.adopt(screen)
	-- Fond : un bouton, pour que le doigt qui glisse ne fasse pas tourner la caméra
	UI.make("TextButton", {
		Name = "Fond",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Color3.fromRGB(40, 28, 20),
		BackgroundTransparency = 0.15,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 1,
		Parent = screen,
	})
	-- Ce qui se déplace et grossit
	local content = UI.make("Frame", { Name = "Contenu", Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2, Parent = screen })
	local zoom = UI.make("UIScale", { Parent = content })
	local tree = UI.make("Frame", { Name = "Cases", BackgroundTransparency = 1, Parent = content })

	local building = ""
	local drawn = "" -- résumé de ce qui est dessiné, pour ne redessiner que si ça change
	local pan = Vector2.zero
	local dragged = false

	----------------------------------------------------------------------------------------------------
	-- Habillage fixe, dans les coins pour laisser toute la hauteur à l'arbre sur téléphone :
	-- titre et argent, compteur, croix et zoom

	local function corner(bottom: boolean, y: number, width: number, height: number): TextLabel
		return UI.text({
			AnchorPoint = Vector2.new(0, if bottom then 1 else 0),
			Position = UDim2.new(0, 16, if bottom then 1 else 0, y),
			Size = UDim2.fromOffset(width, height),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
			Parent = screen,
		})
	end
	local title = corner(false, 8, 330, 36)
	local bar = UI.make("Frame", {
		Position = UDim2.fromOffset(16, 48),
		Size = UDim2.fromOffset(220, 12),
		BackgroundColor3 = UI.Colors.chip,
		ZIndex = 5,
		Parent = screen,
	}, { UI.corner(6), UI.stroke(UI.Colors.dark, 2) })
	local xp = UI.make("Frame", { BackgroundColor3 = UI.Colors.green, ZIndex = 6, Parent = bar }, { UI.corner(6) })
	local money = corner(false, 68, 200, 32)
	money.Name = "Argent"
	money.TextColor3 = UI.Colors.cash
	local counter = corner(true, -34, 300, 30)
	corner(true, -10, 320, 20).Text = ctx.tr("tree_drag")

	local function chrome(name: string, text: string, position: UDim2, color: Color3, onClick: () -> ())
		local _, face = UI.bubbleButton({ Name = name, AnchorPoint = Vector2.new(1, 0), Position = position, Size = UDim2.fromOffset(68, 66), ZIndex = 6, Parent = screen }, color, 18, onClick)
		UI.text({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -20), Text = text, ZIndex = 7, Parent = face })
	end

	local function place()
		content.Position = UDim2.new(0.5, pan.X, 0.5, pan.Y)
	end
	local function setZoom(value: number)
		local wanted = math.clamp(value, ZOOM_MIN, ZOOM_MAX)
		pan *= wanted / zoom.Scale
		zoom.Scale = wanted
		place()
	end

	chrome("Fermer", "X", UDim2.new(1, -Config.TreeCloseMargin, 0, 10), UI.Colors.red, fenetres.close)
	chrome("Plus", "+", UDim2.new(1, -12, 1, -160), UI.Colors.card, function()
		setZoom(zoom.Scale * ZOOM_STEP)
	end)
	chrome("Moins", "−", UDim2.new(1, -12, 1, -82), UI.Colors.card, function()
		setZoom(zoom.Scale / ZOOM_STEP)
	end)

	----------------------------------------------------------------------------------------------------
	-- Les cases

	local function hex(name: string, x: number, y: number, height: number, border: Color3, fill: Color3, clickable: boolean): GuiObject
		local holder = UI.make(if clickable then "TextButton" else "Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(height * math.sqrt(3) / 2, height),
			BackgroundTransparency = 1,
			ZIndex = if clickable then 4 else 3,
			Parent = tree,
		})
		if holder:IsA("TextButton") then
			holder.Text = ""
		end
		hexagon(holder, height, border, 1)
		hexagon(holder, height - 10, fill, 2)
		return holder
	end

	-- La case qu'on peut acheter ensuite : ce qu'elle donne, son prix ou ce qui manque
	local function nextCell(state: any, branch: any, x: number, y: number)
		local rank = Progression.rank(state, building, branch.key)
		local block, detail = Progression.upgradeBlock(Config, state, building, branch.key)
		local soon = Progression.rankSoon(Config, building, branch.key, rank + 1)
		local color = UI.rgb(branch.color)
		local ready = not block and not soon
		local cell = hex(branch.key, x, y, HEIGHT, if ready then WHITE else color, color:Lerp(UI.Colors.dark, 0.2), true) :: TextButton
		picture(cell, 0.09, 0.26, branch.icon)
		gain(cell, 0.39, 0.25, effect(ctx, building, branch.key, branch.values[rank + 2]))
		local text, tint = Marche.money(branch.costs[rank + 1]), AFFORDABLE
		if soon then
			text, tint = "🔨", GOLD
		elseif block == "level" then
			text, tint = "🔒 " .. ctx.tr("ui_level", { detail }), WHITE
		elseif block == "employee" or block == "needs" then
			text, tint = "🔒", WHITE
		elseif block == "money" then
			tint = TOO_EXPENSIVE
		end
		label(cell, 0.65, 0.22, text, tint)

		cell.Activated:Connect(function()
			if dragged then
				return
			end
			if soon then
				ctx.message(ctx.tr("hint_soon"))
			elseif block == "level" then
				ctx.message(ctx.tr("hint_needLevel", { detail }), "bad")
			elseif block == "employee" then
				ctx.message(ctx.tr("hint_needHire", { ctx.tr("name_" .. detail) }), "bad")
			elseif block == "needs" then
				ctx.message(ctx.tr("hint_needFirst", { branchName(ctx, building, detail) }), "bad")
			elseif block == "money" then
				ctx.message(ctx.tr("hint_noMoney"), "bad")
			elseif not block then
				ctx.send("upgrade", building, branch.key)
			end
		end)
	end

	local function render(state: any)
		tree:ClearAllChildren()
		local places = Arbre.layout(Config.Trees[building], LAYOUT)
		for _, branch in shownBranches(state, building) do
			local at = places[branch.key]
			local first = at.start
			local dx, dy = math.cos(at.angle), math.sin(at.angle)
			local color = UI.rgb(branch.color)
			local rank = Progression.rank(state, building, branch.key)
			local cells = Arbre.cells(rank, #branch.costs)
			local last = first + (#cells - 1) * STEP
			UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(at.x + dx * last / 2, at.y + dy * last / 2),
				Size = UDim2.fromOffset(last, 10),
				Rotation = math.deg(math.atan2(dy, dx)),
				BackgroundColor3 = color:Lerp(UI.Colors.dark, 0.25),
				BorderSizePixel = 0,
				ZIndex = 1,
				Parent = tree,
			})
			for n, kind in cells do
				local radius = first + (n - 1) * STEP
				local x, y = at.x + dx * radius, at.y + dy * radius
				if kind == "next" then
					nextCell(state, branch, x, y)
				elseif kind == "bought" then
					local cell = hex(branch.key .. n, x, y, HEIGHT, color:Lerp(UI.Colors.dark, 0.35), color, false)
					picture(cell, 0.17, 0.4, branch.icon)
					label(cell, 0.6, 0.26, tostring(n))
				else
					local cell = hex(branch.key .. n, x, y, HEIGHT, color:Lerp(UI.Colors.dark, 0.35), color:Lerp(UI.Colors.dark, 0.7), false)
					label(cell, 0.28, 0.44, "?", color:Lerp(WHITE, 0.4))
				end
			end
			-- Nom de la branche et effet actuel, au bout, écrits vers l'extérieur
			local beyond = last + HEIGHT / 2 + 6
			local caption = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5 - dx * 0.5, 0.5 - dy * 0.5),
				Position = UDim2.fromOffset(at.x + dx * beyond, at.y + dy * beyond),
				Size = UDim2.fromOffset(170, 46),
				BackgroundTransparency = 1,
				ZIndex = 5,
				Parent = tree,
			})
			UI.text({ Size = UDim2.new(1, 0, 0, 27), Text = branchName(ctx, building, branch.key), TextColor3 = color:Lerp(WHITE, 0.55), Parent = caption })
			UI.text({ Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, 0, 0, 19), Text = ctx.tr("tree_now", { effect(ctx, building, branch.key, branch.values[rank + 1]) }), Parent = caption })
		end
		local center = hex("Centre", 0, 0, HEIGHT + 14, GOLD, UI.Colors.panel, false)
		picture(center, 0.22, 0.56, Config.BuildingIcons[building])
	end

	local function refresh(state: any)
		local level, gained, needed = Progression.level(state.xp[building] or 0, Config.Levels[building])
		title.Text = ctx.tr("name_" .. building) .. " · " .. ctx.tr("ui_level", { level })
		xp.Size = UDim2.fromScale(gained / needed, 1)
		money.Text = "💰 " .. Marche.money(state.money)
		local bought, total = Progression.count(Config, state, building)
		counter.Text = ctx.tr("tree_count", { bought, total })

		local summary = { building }
		for _, branch in shownBranches(state, building) do
			local block = Progression.upgradeBlock(Config, state, building, branch.key)
			table.insert(summary, Progression.rank(state, building, branch.key) .. (block or ""))
		end
		local wanted = table.concat(summary, ".")
		if wanted ~= drawn then
			drawn = wanted
			render(state)
		end
	end

	ctx.onState(function(state)
		if fenetres.isOpen(window) then
			refresh(state)
		end
	end)

	ctx.onEvent("upgraded", function(key: string, branch: string)
		ctx.message(ctx.tr("msg_upgraded", { branchName(ctx, key, branch) }), "good")
	end)

	local function open(key: string)
		if not ctx.state then
			return
		end
		building = key
		drawn = ""
		pan = Vector2.zero
		fenetres.open(window)
		refresh(ctx.state)
		-- Le début de l'arbre visible à l'ouverture, sans devenir illisible
		local reach = Arbre.layout(Config.Trees[building], LAYOUT)[Config.Trees[building][1].key].start + STEP + HEIGHT / 2 + 40
		zoom.Scale = 1
		setZoom(math.clamp(screen.AbsoluteSize.Y / ctx.scale.Scale / 2 / reach, 0.85, 1.15))
	end

	----------------------------------------------------------------------------------------------------
	-- Glisser, molette et pincement

	local press: InputObject? = nil
	local start, last = Vector2.zero, Vector2.zero
	local pinching = false
	local pinchFrom = 1

	local function point(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end

	UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if not fenetres.isOpen(window) or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) then
			return
		end
		if not press then
			press = input
			start, last = point(input), point(input)
			dragged = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not fenetres.isOpen(window) then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			setZoom(zoom.Scale * (if input.Position.Z > 0 then ZOOM_STEP else 1 / ZOOM_STEP))
			return
		end
		if not press or pinching then
			return
		end
		local mouse = press.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
		if not mouse and input ~= press then
			return
		end
		local here = point(input)
		if (here - start).Magnitude > DRAG then
			dragged = true
		end
		if dragged then
			pan += (here - last) / ctx.scale.Scale
			place()
		end
		last = here
	end)
	UserInputService.InputEnded:Connect(function(input)
		if press and (input == press or input.UserInputType == Enum.UserInputType.MouseButton1) then
			press = nil
		end
	end)
	UserInputService.TouchPinch:Connect(function(_, scale: number, _, phase: Enum.UserInputState)
		if not fenetres.isOpen(window) then
			return
		end
		if phase == Enum.UserInputState.Begin then
			pinching = true
			dragged = true
			pinchFrom = zoom.Scale
		elseif phase == Enum.UserInputState.Change then
			setZoom(pinchFrom * scale)
		else
			pinching = false
			press = nil
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- Marcher sur un panneau de sa ferme ouvre l'arbre ; s'en éloigner le ferme

	local standing: Instance? = nil
	local openedOn: BasePart? = nil
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < 0.15 then
			return
		end
		since = 0
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local found: BasePart? = nil
		for _, pad in CollectionService:GetTagged("PanneauArbre") do
			if pad:IsA("BasePart") and pad:GetAttribute("Owner") == player.UserId then
				local offset = root.Position - pad.Position
				if Vector2.new(offset.X, offset.Z).Magnitude <= Config.Pads.radius and math.abs(offset.Y) <= Config.Pads.height then
					found = pad
				end
			end
		end
		-- Fermer d'abord : on peut passer d'un panneau à l'autre d'un seul coup
		if openedOn and fenetres.isOpen(window) and (root.Position - openedOn.Position).Magnitude > Config.Pads.leave then
			fenetres.close()
		end
		if found and found ~= standing and not fenetres.any() then
			openedOn = found
			open(found:GetAttribute("Building") :: any)
		end
		standing = found
	end)
end

return ArbreAmeliorations
