-- L'arbre d'améliorations du personnage ou d'un bâtiment : d'un tronc à gauche, il pousse une rangée d'alvéoles par
-- amélioration, tout ce qui reste à découvrir en gris ; à droite, la fiche de la branche choisie (voir ArbreFiche), qui permet
-- de l'acheter. Toucher une case déjà achetée propose de remettre cette étape en service. Il s'ouvre en marchant sur le
-- panneau au sol, et se rouvre avec l'invite du panneau.
-- Une branche shop (les véhicules) ne s'achète pas ici : une seule case, et une fiche qui montre le chemin du magasin.
-- Glisser pour se déplacer, molette ou pincement pour zoomer.
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Arbre = require(ReplicatedStorage.Shared.Arbre)
local Chapitres = require(ReplicatedStorage.Shared.Chapitres)
local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Alveoles = require(script.Parent.Alveoles)
local ArbreFiche = require(script.Parent.ArbreFiche)
local Hud = require(script.Parent.Hud)
local UI = require(script.Parent.Composants)

local ArbreAmeliorations = {}

local HEIGHT, WIDTH = Alveoles.HEIGHT, Alveoles.WIDTH
local LAYOUT = { step = 92, row = 79 } -- d'une alvéole à la suivante, d'une rangée à la suivante
local CENTER = HEIGHT + 14 -- hauteur de l'alvéole du bâtiment, posée sur le tronc
local TRUNK = -104 -- abscisse du tronc : les rangées commencent vers 0
local LINE = 10 -- épaisseur d'un trait
local PRICE = Vector2.new(70, 28) -- étiquette d'un prix : large, pour se lire sur un petit téléphone
local LABEL = Vector2.new(190, 44) -- nom d'une branche, au bout
local LABEL_GAP = 12
local DRAG = 10 -- pixels à partir desquels un appui devient un glissement
local ZOOM_MIN, ZOOM_MAX, ZOOM_STEP = 0.36, 1.5, 1.2
local FIT_MAX = 1.3 -- à l'ouverture
local READABLE = 0.46 -- à l'ouverture aussi, taille à l'écran sous laquelle un prix ne se lit plus
local MARGIN = 16
local TOP, BOTTOM = 68, 62 -- place du titre en haut, du compteur et de l'argent en bas
local SPILL, FADE = 240, 28 -- voile : débord sous l'encoche et les boutons de Roblox, puis longueur du fondu

local WHITE = Color3.new(1, 1, 1)

-- Trait droit et arrondi d'un point à un autre, sur la même rangée ou l'un sous l'autre
local function line(parent: GuiObject, x1: number, y1: number, x2: number, y2: number, color: Color3)
	UI.make("Frame", {
		Position = UDim2.fromOffset(math.min(x1, x2) - LINE / 2, math.min(y1, y2) - LINE / 2),
		Size = UDim2.fromOffset(math.abs(x2 - x1) + LINE, math.abs(y2 - y1) + LINE),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = parent,
	}, { UI.corner(LINE / 2) })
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
		BackgroundColor3 = UI.Tones.dark[3],
		BackgroundTransparency = 0.08,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 1,
		Parent = screen,
	})
	-- Ce qui se déplace et grossit
	local content = UI.make("Frame", { Name = "Contenu", BackgroundTransparency = 1, ZIndex = 2, Parent = screen })
	local zoom = UI.make("UIScale", { Parent = content })
	local tree = UI.make("Frame", { Name = "Cases", BackgroundTransparency = 1, Parent = content })

	local building = ""
	local chosen = "" -- branche montrée par la fiche
	local wanted: number? = nil -- étape déjà achetée que le joueur a touchée ; sans elle, la fiche parle de la prochaine à acheter
	local pan = Vector2.zero
	local dragged = false
	local moved = false -- le joueur a déplacé ou zoomé l'arbre : il ne se recentre plus seul

	----------------------------------------------------------------------------------------------------
	-- Habillage fixe : titre, niveau et compteur à gauche, argent, fiche à droite

	-- L'arbre qu'on glisse s'efface en haut et en bas : sinon ses cases passeraient sous les textes
	local function veil(edge: number, height: number)
		local solid = 1 - FADE / (height + SPILL)
		UI.make("Frame", {
			Name = "Voile",
			AnchorPoint = Vector2.new(0.5, edge),
			Position = UDim2.new(0.5, 0, edge, (edge * 2 - 1) * SPILL),
			Size = UDim2.new(3, 0, 0, height + SPILL),
			BackgroundColor3 = UI.Tones.dark[3],
			ZIndex = 4,
			Parent = screen,
		}, {
			UI.make("UIGradient", { Rotation = 90 - edge * 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(solid, 0), NumberSequenceKeypoint.new(1, 1) }) }),
		})
	end
	veil(0, TOP)
	veil(1, BOTTOM - 14)
	local title = UI.text({ Position = UDim2.fromOffset(MARGIN + 2, 8), Size = UDim2.fromOffset(450, 30), Max = 25, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = screen })
	local bar = UI.bar(screen, UDim2.fromOffset(MARGIN + 2, 45), UDim2.fromOffset(220, 14), "go", true)
	bar.frame.ZIndex = 5
	local function caption(position: UDim2, anchor: Vector2): TextLabel
		return UI.note({ AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(300, 24), Max = 17, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = screen })
	end
	local nextLevel = caption(UDim2.fromOffset(MARGIN + 232, 40), Vector2.zero)
	local counter = caption(UDim2.new(0, MARGIN + 2, 1, -10), Vector2.new(0, 1))
	-- En bas, à côté du bouton d'achat : en haut, les messages passeraient dessus
	Hud.money(ctx, UDim2.new(1, -ArbreFiche.WIDTH - MARGIN * 2 - 4, 1, -MARGIN), Vector2.new(1, 1), screen)
	local fiche = ArbreFiche.new(ctx, screen, MARGIN)

	-- Les invites du monde se dessinent devant l'écran : cachées tant que l'arbre est ouvert
	function window.onClose()
		ProximityPromptService.Enabled = true
		fiche.leave()
	end

	local function place()
		content.Position = UDim2.new(0.5, pan.X - (ArbreFiche.WIDTH + MARGIN) / 2, 0.5, pan.Y + (TOP - BOTTOM) / 2)
	end
	local function setZoom(value: number)
		local scale = math.clamp(value, ZOOM_MIN, ZOOM_MAX)
		pan *= scale / zoom.Scale
		zoom.Scale = scale
		place()
	end

	----------------------------------------------------------------------------------------------------
	-- Les rangées

	local rows: { [string]: { frame: Frame, place: any, drawn: string } } = {} -- drawn : résumé de ce qui y est dessiné
	local bounds = Rect.new(0, 0, 0, 0) -- de tout l'arbre, noms compris

	-- Plante l'arbre d'un bâtiment : son logo à gauche, à mi-hauteur de toutes les rangées, le tronc qui y mène, et une rangée
	-- encore vide par branche
	local function plant(key: string)
		building = key
		rows = {}
		tree:ClearAllChildren()
		local branches = Config.Trees[key]
		local places, count = Arbre.layout(branches, LAYOUT)
		local right, head, foot = 0, math.huge, 0 -- dernière case, puis la plus haute et la plus basse des branches qui partent du tronc
		for _, branch in branches do
			local at = places[branch.key]
			right = math.max(right, (Arbre.spot(at, LAYOUT.step, math.max(1, #branch.costs))))
			if not at.from then
				head, foot = math.min(head, at.y), math.max(foot, at.y)
			end
			-- Une rangée passe devant celles qu'elle débloque : leurs traits partent de derrière ses cases
			local frame = UI.make("Frame", { Name = branch.key, BackgroundTransparency = 1, ZIndex = 2 + count - at.depth, Parent = tree })
			rows[branch.key] = { frame = frame, place = at, drawn = "" }
		end
		bounds = Rect.new(TRUNK - CENTER / 2, -CENTER / 2, right + WIDTH / 2 + LABEL_GAP + LABEL.X, (count - 1) * LAYOUT.row + CENTER / 2)
		local middle = (count - 1) * LAYOUT.row / 2
		line(tree, TRUNK, math.min(head, middle), TRUNK, math.max(foot, middle), UI.Tones.card[3])
		local center = Alveoles.case(tree, "Centre", TRUNK, middle, CENTER, "card", "bought", false)
		center.ZIndex = 3 + count
		UI.emoji(center, Config.BuildingIcons[key], UDim2.fromScale(0.5, 0.5), 56, 4)
	end

	-- Tout l'arbre visible, entre le titre et l'argent, à gauche de la fiche. Sur un petit téléphone, un arbre de dix rangées
	-- serait illisible : il garde toute sa largeur, s'ouvre sur la branche choisie, et se glisse pour voir les autres
	local function fit()
		local size = screen.AbsoluteSize / ctx.scale.Scale
		local width, height = size.X - ArbreFiche.WIDTH - MARGIN * 3, size.Y - TOP - BOTTOM
		local wide = width / bounds.Width
		zoom.Scale = math.clamp(math.max(math.min(wide, height / bounds.Height), math.min(wide, READABLE / ctx.scale.Scale)), ZOOM_MIN, FIT_MAX)
		local middle = (bounds.Min + bounds.Max) / 2
		local hidden = math.max(0, bounds.Height - height / zoom.Scale) / 2 -- ce qui dépasse, en haut comme en bas
		local row = rows[chosen]
		local y = if row then math.clamp(row.place.y, middle.Y - hidden, middle.Y + hidden) else middle.Y
		pan = -Vector2.new(middle.X, y) * zoom.Scale
		place()
	end

	local refresh: (any) -> ()

	-- Une case à acheter ou achetée : son dessin, ce qu'elle donne, et son prix ou le niveau demandé. Celle des véhicules
	-- n'a que son dessin. active : l'étape en service
	local function cell(state: any, branch: any, x: number, y: number, n: number, kind: string, active: number, selected: boolean)
		local look, foot = kind, ""
		local price = false -- le texte du bas est un prix
		if kind ~= "bought" then
			local block = if kind == "next" then Progression.upgradeBlock(Config, state, building, branch.key) else nil
			local level = branch.levels[n]
			if not Progression.hasLevel(Config, state, building, level) then
				foot = ctx.tr("ui_level", { level })
				look = if kind == "next" then "locked" else "later"
			else
				foot, price = Marche.money(branch.costs[n]), true
				if block == "employee" or block == "needs" then
					look = "locked"
				end
			end
		elseif n > active and not branch.shop then
			look = "asleep"
		end
		local outline = UI.Tones[branch.tone][4]
		local height = Alveoles.height(look)
		local size = height / HEIGHT
		local holder = Alveoles.case(rows[branch.key].frame, branch.key .. n, x, y, height, branch.tone, look, selected)
		local plain = foot == ""
		if branch.shop then
			UI.emoji(holder, branch.icon, UDim2.fromScale(0.5, 0.5), 46, 4)
		else
			UI.emoji(holder, branch.icon, UDim2.fromScale(0.5, if plain then 0.36 else 0.21), (if plain then 36 else 27) * size, 4)
			Alveoles.gain(holder, UDim2.fromScale(0.5, if plain then 0.6 else 0.35), (WIDTH - 12) * size, 21 * size, Arbre.effect(Config, building, branch, branch.values[n + 1]), { Max = math.floor(18 * size), Outline = outline })
		end
		if price then
			-- Sur une étiquette foncée, le vert et le rouge se lisent quelle que soit la couleur de la branche
			local tag = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.75), Size = UDim2.fromOffset(PRICE.X * size, PRICE.Y * size), BackgroundColor3 = UI.Tones.dark[3], ZIndex = 4, Parent = holder }, { UI.corner(PRICE.Y / 2 * size) })
			UI.text({ Position = UDim2.fromOffset(4, 1), Size = UDim2.new(1, -8, 1, -2), Max = 25, Text = foot, TextColor3 = ArbreFiche.priceColor(state, branch.costs[n], look == "next"), Outline = UI.Tones.dark[3], Parent = tag })
		elseif not plain then
			Alveoles.gain(holder, UDim2.fromScale(0.5, 0.67), (WIDTH - 16) * size, 21 * size, foot, { Max = 19, Outline = outline })
		end
		-- L'étape en service, si le joueur n'a pas gardé la plus haute
		if n == active and active < Progression.rank(state, building, branch.key) then
			local badge = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.84, 0.28), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = UI.Tones.go[2], ZIndex = 5, Parent = holder }, {
				UI.corner(12),
				UI.stroke(WHITE, 2),
			})
			UI.glyph(badge, "check", UDim2.fromScale(0.5, 0.5), 15, WHITE)
		end
		holder.Activated:Connect(function()
			if not dragged then
				chosen = branch.key
				-- Celle qui est en service, comme celle à acheter, montre la suite
				wanted = if kind == "bought" and n ~= active and not branch.shop then n else nil
				refresh(ctx.state)
			end
		end)
	end

	-- La case que montre la fiche : celle qu'on a touchée, sinon la prochaine à acheter, sinon celle en service
	local function shownCell(state: any, branch: any): number
		if branch.key ~= chosen then
			return 0
		end
		local bought = Progression.rank(state, building, branch.key)
		return wanted or if bought < #branch.costs then bought + 1 else math.max(1, Progression.active(state, building, branch.key))
	end

	-- Une branche : son trait, ses cases, puis son nom et son effet actuel au bout
	local function drawRow(state: any, branch: any)
		local row = rows[branch.key]
		local frame, at = row.frame, row.place
		frame:ClearAllChildren()
		local shown = Progression.shown(state, building, branch)
		local active = Progression.active(state, building, branch.key)
		local cells = if branch.shop then { "bought" } else Arbre.cells(Progression.rank(state, building, branch.key), #branch.costs, shown)
		local x, y = {}, at.y
		local known = 0
		for n, kind in cells do
			x[n] = Arbre.spot(at, LAYOUT.step, n)
			known = if kind == "future" then known else n
		end

		-- Le trait : depuis le tronc ou la case qui la débloque, en couleur jusqu'à la dernière case découverte, gris ensuite
		local from = at.from or TRUNK
		local grey = UI.Tones.future[3]
		if at.from then
			local parent = Progression.branch(Config, building, branch.needs)
			line(frame, from, rows[branch.needs].place.y, from, y, if shown then UI.Tones[parent.tone][3] else grey)
		end
		line(frame, from, y, x[#cells], y, grey)
		if known > 0 then
			line(frame, from, y, x[known], y, UI.Tones[branch.tone][3])
		end

		local selected = shownCell(state, branch)
		for n, kind in cells do
			if kind == "future" then
				Alveoles.case(frame, branch.key .. n, x[n], y, Alveoles.height("future"), "future", "future", false).Interactable = false
			else
				cell(state, branch, x[n], y, n, kind, active, n == selected)
			end
		end
		if shown then
			local start = x[#cells] + WIDTH / 2 + LABEL_GAP
			local words = UI.make("Frame", { Position = UDim2.fromOffset(start, y - LABEL.Y / 2), Size = UDim2.fromOffset(bounds.Max.X - start, LABEL.Y), BackgroundTransparency = 1, ZIndex = 5, Parent = frame })
			UI.text({ Size = UDim2.new(1, 0, 0, 24), Max = 18, Text = fiche.title(branch), TextColor3 = UI.Tones[branch.tone][1]:Lerp(WHITE, 0.4), TextXAlignment = Enum.TextXAlignment.Left, Parent = words })
			UI.note({
				Position = UDim2.fromOffset(0, 23),
				Size = UDim2.new(1, 0, 0, 20),
				Max = 15,
				Text = ctx.tr("tree_now", { fiche.effect(state, building, branch, active) }),
				TextColor3 = WHITE,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = words,
			})
		end
	end

	-- Redessine les rangées qui ont changé : celle de la fiche tout de suite, puis une par image, pour ne rien figer
	local pass = 0
	local function render(state: any, level: number)
		-- Peut-on payer cette étape ?
		local function payable(branch: any, n: number): number
			return if (branch.costs[n] or 0) <= state.money + 1e-9 then 1 else 0
		end
		pass += 1
		local turn = pass
		local function draw(branch: any): boolean
			local rank = Progression.rank(state, building, branch.key)
			local parts: { any } = {
				rank,
				payable(branch, rank + 1),
				payable(branch, rank + 2),
				Progression.active(state, building, branch.key),
				(Progression.upgradeBlock(Config, state, building, branch.key)) or "",
				shownCell(state, branch),
				if Progression.shown(state, building, branch) then 1 else 0,
				if branch.shop then Garage.driven(Config, state, "player") else "",
				level,
				ctx.locale(),
			}
			local row, summary = rows[branch.key], table.concat(parts, ".")
			if row.drawn == summary then
				return false
			end
			row.drawn = summary
			drawRow(state, branch)
			return true
		end
		draw(Progression.branch(Config, building, chosen))
		task.spawn(function()
			for _, branch in Config.Trees[building] do
				if draw(branch) then
					task.wait()
					-- Une passe plus récente a pris la suite
					if turn ~= pass then
						return
					end
				end
			end
		end)
	end

	function refresh(state: any)
		local level, gained, needed = Progression.level(state.xp[building] or 0, Config.Levels[building])
		title.Text = ctx.tr("name_" .. building) .. " · " .. ctx.tr("ui_level", { level })
		bar.set(gained / needed)
		nextLevel.Text = ctx.tr("level_next", { level + 1, math.ceil(needed - gained) })
		counter.Text = ctx.tr("tree_count", { Progression.count(Config, state, building) })
		-- L'étape demandée est en service : la fiche reprend sur la prochaine à acheter
		if wanted == Progression.active(state, building, chosen) then
			wanted = nil
		end
		render(state, level)
		fiche.show(state, building, chosen, wanted)
	end

	ctx.onState(function(state)
		if fenetres.isOpen(window) then
			refresh(state)
		end
	end)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if fenetres.isOpen(window) and not moved then
			fit()
		end
	end)

	ctx.onEvent("upgraded", function(key: string, branch: string)
		ctx.message(ctx.tr("msg_upgraded", { fiche.branchName(key, branch) }), "upgrade", Progression.branch(Config, key, branch).icon)
	end)

	-- La branche montrée à l'ouverture : la première qu'on peut acheter, sinon la première qui s'achète ici
	local function suggest(state: any): string
		-- L'amélioration de la mission suivie d'abord : c'est elle que le joueur vient chercher
		local goal = Chapitres.followed(Config, state)
		if goal and goal.branch and goal.building == building and Progression.shown(state, building, Progression.branch(Config, building, goal.branch)) then
			return goal.branch
		end
		local first = ""
		for _, branch in Config.Trees[building] do
			if Progression.shown(state, building, branch) then
				if not Progression.upgradeBlock(Config, state, building, branch.key) then
					return branch.key
				elseif first == "" and not branch.shop then
					first = branch.key
				end
			end
		end
		return first
	end

	local function open(key: string)
		if not ctx.state then
			return
		end
		if key ~= building then
			plant(key)
		end
		chosen, wanted = suggest(ctx.state), nil
		moved = false
		fenetres.open(window)
		ProximityPromptService.Enabled = false
		fit()
		refresh(ctx.state)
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
	-- Sur la fiche, ou sur la question qu'elle pose
	local function onSheet(input: InputObject): boolean
		return input.Position.X >= fiche.frame.AbsolutePosition.X or fiche.asking()
	end

	UserInputService.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if not fenetres.isOpen(window) or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) or onSheet(input) then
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
			moved = true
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
			moved = true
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
			moved = true
			pinchFrom = zoom.Scale
		elseif phase == Enum.UserInputState.Change then
			setZoom(pinchFrom * scale)
		else
			pinching = false
			press = nil
		end
	end)

	----------------------------------------------------------------------------------------------------
	-- Marcher sur un panneau de sa ferme ouvre l'arbre ; s'en éloigner le ferme. Une fois fermé, l'invite du
	-- panneau le rouvre sans bouger

	local standing: Instance? = nil
	local openedOn: BasePart? = nil
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local pad = prompt.Parent
		if pad and pad:IsA("BasePart") and pad:HasTag("PanneauArbre") and not fenetres.any() then
			openedOn = pad
			open(pad:GetAttribute("Building") :: any)
		end
	end)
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
