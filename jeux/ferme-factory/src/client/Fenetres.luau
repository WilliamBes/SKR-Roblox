-- Fenêtres du jeu : fond assombri, panneau, titre et croix. Une seule fenêtre ouverte à la fois.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.Composants)

local Fenetres = {}

local TOUCH = UserInputService.PreferredInput == Enum.PreferredInput.Touch
-- Croix de fermeture, plus grande au doigt
local CROSS_SIZE = if TOUCH then UDim2.fromOffset(70, 68) else UDim2.fromOffset(50, 48)

export type Window = { frame: Frame, face: Frame, onClose: (() -> ())? }
export type Action = { button: TextButton, set: (string, Color3, Color3?) -> () }

-- Bouton bombé avec un texte, dont on peut changer le texte et la couleur
function Fenetres.action(parent: GuiObject, position: UDim2, size: UDim2, color: Color3, onClick: () -> ()): Action
	local b, face = UI.bubbleButton({ Position = position, Size = size, ZIndex = parent.ZIndex + 1, Parent = parent }, color, 14, onClick)
	local label = UI.text({ Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 1, -10), Text = "", ZIndex = b.ZIndex + 1, Parent = face })
	return {
		button = b,
		set = function(text: string, newColor: Color3, textColor: Color3?)
			label.Text = text
			label.TextColor3 = textColor or Color3.new(1, 1, 1)
			UI.recolor(b, newColor)
		end,
	}
end

-- Case posée dans une fenêtre ; renvoie sa face
function Fenetres.card(parent: GuiObject, position: UDim2, size: UDim2): Frame
	local holder = UI.make("Frame", { Position = position, Size = size, BackgroundTransparency = 1, ZIndex = parent.ZIndex, Parent = parent })
	return UI.surface(holder, UI.Colors.card, 14, 1)
end

-- Page d'une fenêtre, sous ses onglets
function Fenetres.page(parent: GuiObject): Frame
	return UI.make("Frame", {
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.new(1, 0, 1, -90),
		BackgroundTransparency = 1,
		ZIndex = parent.ZIndex,
		Parent = parent,
	})
end

-- Un onglet par page, le premier affiché
function Fenetres.tabs(parent: GuiObject, names: { string }, pages: { Frame })
	local buttons: { Action } = {}
	local function show(number: number)
		for i, page in pages do
			page.Visible = i == number
			buttons[i].set(names[i], if i == number then UI.Colors.orange else UI.Colors.grey)
		end
	end
	for i in pages do
		buttons[i] = Fenetres.action(parent, UDim2.new(0.5, -(#pages * 190 - 10) / 2 + (i - 1) * 190, 0, 38), UDim2.fromOffset(180, 40), UI.Colors.grey, function()
			show(i)
		end)
		buttons[i].button.Name = "Onglet" .. i
	end
	show(1)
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
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = Color3.new(1, 1, 1),
		ZIndex = parent.ZIndex,
		Parent = parent,
	})
end

function Fenetres.new(gui: ScreenGui)
	-- Fond assombri, plus grand que l'écran car l'UIScale du ScreenGui le réduit aussi
	local shade = UI.make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	})

	local current: Window? = nil

	local function close()
		local window = current
		current = nil
		shade.Visible = false
		if window then
			window.frame.Visible = false
			if window.onClose then
				window.onClose()
			end
		end
	end
	shade.Activated:Connect(close)

	local function create(name: string, title: string, width: number, height: number, color: Color3): Window
		local frame = UI.make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.54),
			Size = UDim2.fromOffset(width, height),
			BackgroundTransparency = 1,
			Active = true, -- un clic sur la fenêtre ne ferme pas par le fond
			Visible = false,
			ZIndex = 21,
			Parent = gui,
		})
		local scale = UI.make("UIScale", { Parent = frame })
		local face = UI.surface(frame, UI.Colors.panel, 24, 1)

		local banner = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -26),
			Size = UDim2.fromOffset(math.min(340, width - 150), 52),
			BackgroundTransparency = 1,
			ZIndex = 23,
			Parent = face,
		})
		local bannerFace = UI.surface(banner, color, 20)
		UI.text({ Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -24, 1, -14), Text = title, ZIndex = 24, Parent = bannerFace })

		local _, crossFace = UI.bubbleButton({
			Name = "Fermer",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 14, 0, -18),
			Size = CROSS_SIZE,
			ZIndex = 25,
			Parent = face,
		}, UI.Colors.red, 16, close)
		UI.text({ Position = UDim2.fromOffset(10, 7), Size = UDim2.new(1, -20, 1, -14), Text = "X", ZIndex = 26, Parent = crossFace })

		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if frame.Visible then
				scale.Scale = 0.8
				TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end)
		return { frame = frame, face = face }
	end

	local function open(window: Window)
		if current == window then
			return
		end
		close()
		current = window
		shade.Visible = true
		window.frame.Visible = true
	end

	-- Fenêtre dont l'appelant dessine tout le contenu (l'arbre d'améliorations, en plein écran)
	local function adopt(frame: Frame): Window
		frame.Visible = false
		frame.ZIndex = 21
		frame.Parent = gui
		return { frame = frame, face = frame }
	end

	-- Ouvre la fenêtre, ou la referme si elle était déjà ouverte
	local function toggle(window: Window)
		if current == window then
			close()
		else
			open(window)
		end
	end

	return {
		create = create,
		adopt = adopt,
		open = open,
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
