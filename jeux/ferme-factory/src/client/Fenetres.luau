-- Fenêtres du jeu : bandeau de couleur avec icône, titre et croix, sur un corps crème. Une seule fenêtre
-- ouverte à la fois. Une fenêtre de côté laisse voir le jeu ; les autres le couvrent d'un voile.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Composants)

local Fenetres = {}

local HEADER = 62 -- hauteur du bandeau
local ZOOM_BELOW = 0.8 -- échelle de l'interface sous laquelle une fenêtre s'agrandit (téléphone)
local ZOOM_MAX = 1.5
local MARGIN = 14 -- place gardée autour d'une fenêtre agrandie
local CROSS = 52
local SIDE = 22 -- marge des onglets
local TABS = 66 -- hauteur prise par les onglets, au-dessus des pages
local RADIUS = 24

export type Window = {
	frame: Frame,
	face: Frame, -- où dessiner le contenu
	side: boolean?,
	onClose: (() -> ())?,
	draw: ((Window) -> ((any) -> ())?)?, -- pas encore dessinée (voir lazy)
	update: ((any) -> ())?,
}
export type Action = { button: TextButton, label: TextLabel, set: (string, string, Color3?) -> () }
export type Tab = { key: string, text: string, draw: (Frame) -> (), hidden: boolean? }
export type Tabs = {
	pages: { [string]: Frame }, -- où placer le contenu de chaque onglet
	dots: { [string]: Frame }, -- pastille de rappel de chaque onglet
	show: (string) -> (),
	allow: (string, boolean) -> (), -- cache un onglet qui n'a rien à montrer
}

-- Bouton avec un texte, dont on peut changer le texte et la teinte. max : taille de texte maximale
function Fenetres.action(parent: GuiObject, position: UDim2, size: UDim2, tone: string, onClick: () -> (), max: number?): Action
	local b, face = UI.bubbleButton({ Position = position, Size = size, ZIndex = 3, Parent = parent }, tone, 14, onClick)
	local label = UI.text({ Position = UDim2.new(0, 10, 0.14, 0), Size = UDim2.new(1, -20, 0.72, 0), Max = max or 22, RichText = true, Text = "", Tone = tone, Parent = face })
	return {
		button = b,
		label = label,
		set = function(text: string, newTone: string, textColor: Color3?)
			label.Text = text
			UI.recolor(b, newTone)
			UI.paint(label, textColor or UI.onTone(newTone))
		end,
	}
end

-- Petit bouton qui ne porte qu'un signe (voir Composants.glyph)
function Fenetres.sign(parent: GuiObject, name: string, kind: string, position: UDim2, size: UDim2, onClick: () -> ()): TextButton
	local b, face = UI.bubbleButton({ Name = name, Position = position, Size = size, ZIndex = 3, Parent = parent }, "info", 13, onClick)
	UI.glyph(face, kind, UDim2.fromScale(0.5, 0.5), 24, Color3.new(1, 1, 1))
	return b
end

-- Carte blanche posée dans une fenêtre
function Fenetres.card(parent: GuiObject, position: UDim2, size: UDim2): Frame
	return UI.make("Frame", {
		Position = position,
		Size = size,
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
		Parent = parent,
	}, { UI.corner(18), UI.stroke(UI.Colors.line, 2) })
end

-- Zone défilante au doigt. L'appelant règle CanvasSize
-- (AutomaticCanvasSize se trompe sous l'UIScale du ScreenGui).
function Fenetres.scroll(parent: GuiObject, position: UDim2, size: UDim2): ScrollingFrame
	return UI.make("ScrollingFrame", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = UI.Tones.card[4],
		ZIndex = 2,
		Parent = parent,
	})
end

-- Croix de fermeture. position : son coin en haut à droite
function Fenetres.cross(parent: GuiObject, position: UDim2, onClick: () -> ()): TextButton
	local b, face = UI.bubbleButton({ Name = "Fermer", AnchorPoint = Vector2.new(1, 0), Position = position, Size = UDim2.fromOffset(CROSS, CROSS - 2), ZIndex = 6, Parent = parent }, "red", 13, onClick)
	UI.glyph(face, "cross", UDim2.fromScale(0.5, 0.5), 22, Color3.new(1, 1, 1))
	return b
end

-- Onglets en haut d'une fenêtre, avec une page sous chacun. list : leur clé, la clé de leur texte, ce qui dessine leur page
-- quand on l'ouvre la première fois, et s'ils sont cachés au départ. tone : teinte de celui qui est ouvert. first : celui
-- qu'on ouvre ; sans lui, le premier de la liste.
function Fenetres.tabs(ctx: any, window: Window, tone: string, list: { Tab }, first: string?): Tabs
	local pages: { [string]: Frame }, dots: { [string]: Frame } = {}, {}
	local actions: { [string]: Action } = {}
	local hidden: { [string]: boolean } = {}
	local drawn: { [string]: boolean } = {}
	local shown, chosen = first or "", first ~= nil -- chosen : le joueur, ou un bouton, a demandé cet onglet
	local function show(key: string)
		shown = key
		for _, tab in list do
			if tab.key == key and not drawn[key] then
				drawn[key] = true
				tab.draw(pages[key])
			end
			pages[tab.key].Visible = tab.key == key
			actions[tab.key].set(ctx.tr(tab.text), if tab.key == key then tone else "card")
		end
	end
	-- Les onglets montrés se partagent la largeur
	local function arrange()
		local count, before = 0, nil
		for _, tab in list do
			if not hidden[tab.key] then
				count += 1
				before = before or tab.key
			end
		end
		local each = (window.frame.Size.X.Offset - 2 * SIDE + 10) / math.max(1, count)
		local i = 0
		for _, tab in list do
			local button = actions[tab.key].button
			button.Visible = not hidden[tab.key]
			if button.Visible then
				button.Position, button.Size = UDim2.fromOffset(SIDE + i * each, 12), UDim2.fromOffset(each - 10, 44)
				i += 1
			end
		end
		-- Tant que personne n'a choisi, c'est le premier de la liste, même s'il arrive après les autres
		if before and (not chosen or hidden[shown]) then
			show(before)
		end
	end
	for _, tab in list do
		local action = Fenetres.action(window.face, UDim2.new(), UDim2.new(), "card", function()
			chosen = true
			show(tab.key)
		end, 18)
		action.button.Name = "Onglet_" .. tab.key
		actions[tab.key] = action
		dots[tab.key] = UI.dot(action.button)
		pages[tab.key] = UI.make("Frame", { Name = "Page_" .. tab.key, Position = UDim2.fromOffset(0, TABS), Size = UDim2.new(1, 0, 1, -TABS), BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = window.face })
		hidden[tab.key] = tab.hidden == true
	end
	arrange()
	if chosen and not hidden[shown] then
		show(shown)
	end
	return {
		pages = pages,
		dots = dots,
		show = function(key: string)
			chosen = true
			show(key)
		end,
		allow = function(key: string, allowed: boolean)
			hidden[key] = not allowed
			arrange()
		end,
	}
end

-- Agrandissement d'une fenêtre centrée sur un petit écran : elle occupe la place libre, pour que ses boutons restent
-- faciles à toucher sur téléphone. 1 sur un grand écran.
local function fit(gui: ScreenGui, width: number, height: number): number
	local base = gui:FindFirstChildOfClass("UIScale")
	local scale = if base then base.Scale else 1
	if scale >= ZOOM_BELOW then
		return 1
	end
	local screen = gui.AbsoluteSize / scale
	return math.clamp(math.min((screen.X - MARGIN) / width, (screen.Y - MARGIN) / height), 1, ZOOM_MAX)
end

-- Réduction d'une fenêtre collée au côté, si elle dépasse la hauteur de l'écran (téléphone couché). Jamais agrandie : elle
-- laisse voir le jeu.
local function shrink(gui: ScreenGui, height: number): number
	local base = gui:FindFirstChildOfClass("UIScale")
	local scale = if base then base.Scale else 1
	return math.min(1, (gui.AbsoluteSize.Y / scale - MARGIN) / height)
end

function Fenetres.new(ctx: any)
	local gui: ScreenGui = ctx.gui
	-- Voile, plus grand que l'écran car l'UIScale du ScreenGui le réduit aussi
	local shade = UI.make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = UI.Colors.veil,
		BackgroundTransparency = 0.55,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	})

	local current: Window? = nil
	local start: Vector3? = nil -- où était le joueur quand il l'a ouverte devant un objet (voir openHere)

	-- La liste des joueurs de Roblox passe devant tout : cachée tant qu'une fenêtre est ouverte
	local function showPlayers(visible: boolean)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, visible)
	end

	local function close()
		local window = current
		current, start = nil, nil
		shade.Visible = false
		if window then
			showPlayers(true)
			window.frame.Visible = false
			if window.onClose then
				window.onClose()
			end
		end
	end
	shade.Activated:Connect(close)

	-- Le cadre vide d'une fenêtre. side : collée à droite, sans voile
	local function shell(name: string, width: number, height: number, side: boolean?): Frame
		return UI.make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(if side then 1 else 0.5, 0.5),
			Position = if side then UDim2.new(1, -18, 0.5, 0) else UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(width, height),
			BackgroundTransparency = 1,
			Active = true, -- un clic sur la fenêtre ne ferme pas par le voile
			Visible = false,
			ZIndex = 21,
			Parent = gui,
		})
	end
	-- Habille le cadre : fond, bandeau, titre et croix. Renvoie où dessiner le contenu
	local function dress(frame: Frame, title: string, icon: string, tone: string, side: boolean?): Frame
		local dark = UI.Tones[tone][3]
		local scale = UI.make("UIScale", { Parent = frame })
		UI.make("Frame", { Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = dark, Parent = frame }, { UI.corner(RADIUS), UI.stroke(dark, 2) })
		local body = UI.make("Frame", { Name = "Corps", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.cream, ZIndex = 2, Parent = frame }, { UI.corner(RADIUS), UI.stroke(dark, 2) })

		-- Le bandeau dépasse sous le contenu crème, qui cache ses coins du bas
		local banner = UI.make("Frame", { Name = "Bandeau", Size = UDim2.new(1, 0, 0, HEADER + RADIUS), BackgroundColor3 = Color3.new(1, 1, 1), Parent = body }, {
			UI.corner(RADIUS),
			UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(UI.Tones[tone][1], UI.Tones[tone][2]) }),
		})
		UI.reflect(banner, tone, RADIUS)
		UI.make("Frame", { Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 0, RADIUS + 1), BackgroundColor3 = UI.Colors.cream, BorderSizePixel = 0, ZIndex = 2, Parent = body })
		UI.make("Frame", { Position = UDim2.fromOffset(0, HEADER - 2), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = dark, BorderSizePixel = 0, ZIndex = 2, Parent = body })
		UI.emoji(body, icon, UDim2.fromOffset(38, HEADER / 2 - 1), 42)
		UI.text({ Position = UDim2.fromOffset(68, 13), Size = UDim2.new(1, -136, 0, 35), Max = 28, Text = title, TextXAlignment = Enum.TextXAlignment.Left, Tone = tone, Parent = body })
		Fenetres.cross(body, UDim2.new(1, -8, 0, 5), close)

		local face = UI.make("Frame", { Name = "Contenu", Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 1, -HEADER), BackgroundTransparency = 1, ZIndex = 3, Parent = body })
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if frame.Visible then
				local zoom = if side then shrink(gui, frame.Size.Y.Offset) else fit(gui, frame.Size.X.Offset, frame.Size.Y.Offset)
				scale.Scale = 0.85 * zoom
				TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = zoom }):Play()
			end
		end)
		return face
	end

	-- title : déjà traduit ; icon : dessin du bandeau
	local function create(name: string, title: string, icon: string, width: number, height: number, tone: string, side: boolean?): Window
		local frame = shell(name, width, height, side)
		return { frame = frame, face = dress(frame, title, icon, tone, side), side = side }
	end

	-- Comme create, mais rien ne se construit avant la première ouverture : un menu jamais ouvert ne coûte rien, et le joueur
	-- entre plus vite. key : clé du titre. draw(window, ctx) dessine le contenu et renvoie, s'il en dépend, de quoi l'accorder
	-- à l'état du joueur : appelé à chaque ouverture, puis à chaque nouvel état tant que la fenêtre reste ouverte.
	local function lazy(name: string, key: string, icon: string, width: number, height: number, tone: string, draw: (Window, any) -> ((any) -> ())?, side: boolean?): Window
		local frame = shell(name, width, height, side)
		local function build(window: Window): ((any) -> ())?
			window.face = dress(frame, ctx.tr(key), icon, tone, side)
			return draw(window, ctx)
		end
		return { frame = frame, face = frame, side = side, draw = build }
	end

	local function open(window: Window)
		if current == window then
			return
		end
		close()
		ctx.foldMenu() -- le menu déplié resterait devant ou derrière la fenêtre
		local draw = window.draw
		if draw then
			window.draw = nil
			window.update = draw(window)
		end
		current = window
		if window.update and ctx.state then
			window.update(ctx.state)
		end
		shade.Visible = not window.side
		showPlayers(false)
		window.frame.Visible = true
	end

	-- Fenêtre dont l'appelant dessine tout le contenu (l'arbre d'améliorations, en plein écran)
	local function adopt(frame: Frame): Window
		frame.Visible = false
		frame.ZIndex = 21
		frame.Parent = gui
		return { frame = frame, face = frame }
	end

	-- Ouvre une fenêtre devant un objet du jeu : elle se ferme quand le joueur s'en éloigne de plus de reach studs. Ouverte
	-- depuis une autre, elle garde son point de départ.
	local function openHere(window: Window, reach: number)
		local function here(): Vector3?
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			return if root and root:IsA("BasePart") then root.Position else nil
		end
		local from = start or here()
		open(window)
		start = from
		task.spawn(function()
			while current == window and start == from do
				local now = here()
				if from and now and (now - from).Magnitude > reach then
					close()
				end
				task.wait(0.2)
			end
		end)
	end

	-- Ouvre la fenêtre, ou la referme si elle était déjà ouverte
	local function toggle(window: Window)
		if current == window then
			close()
		else
			open(window)
		end
	end

	ctx.onState(function(state)
		if current and current.update then
			current.update(state)
		end
	end)

	return {
		create = create,
		lazy = lazy,
		adopt = adopt,
		open = open,
		openHere = openHere,
		toggle = toggle,
		close = close,
		isOpen = function(window: Window): boolean
			return current == window
		end,
		any = function(): boolean
			return current ~= nil
		end,
	}
end

return Fenetres
