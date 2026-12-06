-- Fenêtres du jeu : fond assombri, panneau bombé, titre et croix. Une seule fenêtre ouverte à la fois.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Fenetres = {}

local RED = Color3.fromRGB(230, 60, 75)

export type Window = { frame: Frame, face: Frame }

-- Haut d'une fenêtre « haute » : sous l'argent sur ordinateur, tout en haut sur téléphone
local HIGH_TOP = if UserInputService.TouchEnabled then 44 else 156
-- Croix de fermeture, plus grande au doigt
local CROSS_SIZE = if UserInputService.TouchEnabled then UDim2.fromOffset(72, 70) else UDim2.fromOffset(52, 50)
export type Action = { button: TextButton, set: (string, Color3) -> () }

-- Bouton bombé avec un texte, dont on peut changer le texte et la couleur
function Fenetres.action(parent: GuiObject, position: UDim2, size: UDim2, color: Color3, onClick: () -> ()): Action
	local b, face = UI.bubbleButton({ Position = position, Size = size, ZIndex = 2, Parent = parent }, color, 14, onClick)
	local label = UI.text({ Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12), Text = "", Parent = face })
	return {
		button = b,
		set = function(text: string, newColor: Color3)
			label.Text = text
			UI.recolor(b, newColor)
		end,
	}
end

-- Case posée dans une fenêtre ; renvoie sa face
function Fenetres.card(parent: GuiObject, position: UDim2, size: UDim2): Frame
	local holder = UI.make("Frame", { Position = position, Size = size, BackgroundTransparency = 1, Parent = parent })
	return UI.surface(holder, UI.Colors.card, 16, 1)
end

-- Page d'une fenêtre, sous ses onglets
function Fenetres.page(parent: GuiObject): Frame
	return UI.make("Frame", {
		Position = UDim2.fromOffset(0, 90),
		Size = UDim2.new(1, 0, 1, -90),
		BackgroundTransparency = 1,
		Parent = parent,
	})
end

-- Un onglet par page, le premier affiché. onChange est appelé quand le joueur en touche un.
function Fenetres.tabs(parent: GuiObject, names: { string }, pages: { Frame }, onChange: (() -> ())?)
	local buttons: { Action } = {}
	local function show(number: number)
		for i, page in pages do
			page.Visible = i == number
			buttons[i].set(names[i], if i == number then UI.Colors.orange else UI.Colors.grey)
		end
	end
	for i in pages do
		buttons[i] = Fenetres.action(parent, UDim2.new(0.5, -(#pages * 200 - 10) / 2 + (i - 1) * 200, 0, 40), UDim2.fromOffset(190, 40), UI.Colors.grey, function()
			show(i)
			if onChange then
				onChange()
			end
		end)
		buttons[i].button.Name = "Onglet" .. i
	end
	show(1)
end

-- Zone défilante au doigt, dans une seule direction. L'appelant règle CanvasSize
-- (AutomaticCanvasSize se trompe sous l'UIScale du ScreenGui).
function Fenetres.scroll(parent: GuiObject, position: UDim2, size: UDim2, direction: Enum.ScrollingDirection): ScrollingFrame
	return UI.make("ScrollingFrame", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollingDirection = direction,
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = Color3.new(1, 1, 1),
		Parent = parent,
	})
end

-- Nom affiché d'un familier, doré ou non
function Fenetres.petName(tr: (string, { any }?) -> string, key: string): string
	local info = Config.Pets[key]
	if info.golden then
		return tr("pet_golden", { tr("pet_" .. info.base) })
	end
	return tr("pet_" .. key)
end

-- Bonus de gains écrit en pourcentage
function Fenetres.percent(bonus: number): string
	return "+" .. math.floor(bonus * 100 + 0.5) .. "%"
end

-- Chance de tirer un familier dans un œuf, en pourcentage (nil s'il n'y est pas)
function Fenetres.chance(egg, petKey: string): number?
	local weight = egg.weights[petKey]
	if not weight then
		return nil
	end
	local total = 0
	for _, w in egg.weights do
		total += w
	end
	return math.floor(weight / total * 1000 + 0.5) / 10
end

-- Icône d'un œuf, avec un emoji tant que son image n'est pas envoyée sur Roblox
function Fenetres.eggIcon(parent: GuiObject, key: string, position: UDim2, size: number): GuiObject
	local icon = UI.icon(parent, "egg" .. key, position, size)
	if icon:IsA("TextLabel") and icon.Text == "" then
		icon.Text = "🥚"
	end
	return icon
end

-- Modèle en 3D, tourné vers le joueur. Le serveur dépose les modèles dans ReplicatedStorage.<folderName>.
local function modelView(parent: GuiObject, position: UDim2, size: UDim2, folderName: string, key: string, onLoaded: (() -> ())?): ViewportFrame
	local view = UI.make("ViewportFrame", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 170, 195),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.4, -1, 0.7),
		ZIndex = 2,
		Parent = parent,
	})
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild(folderName, 120)
		local template = folder and folder:WaitForChild(key, 120)
		if not template or not template:IsA("BasePart") then
			return
		end
		-- Une ViewportFrame ne se redessine pas quand un mesh finit d'arriver : on l'attend avant
		pcall(function()
			ContentProvider:PreloadAsync({ template })
		end)
		local part = template:Clone()
		part:PivotTo(CFrame.identity)
		part.Parent = view
		local length = math.max(part.Size.X, part.Size.Y, part.Size.Z)
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		local distance = length * 0.5 / math.tan(math.rad(15)) * 1.25
		camera.CFrame = CFrame.lookAt(Vector3.new(distance * 0.25, distance * 0.15, -distance), Vector3.zero)
		camera.Parent = view
		view.CurrentCamera = camera
		if onLoaded then
			onLoaded()
		end
	end)
	return view
end

-- Familier en 3D (versions dorées comprises)
function Fenetres.petView(parent: GuiObject, position: UDim2, size: UDim2, key: string): ViewportFrame
	return modelView(parent, position, size, "ModelesFamiliers", key)
end

-- Météore d'une rareté : un rond de sa couleur tient la place tant que le modèle n'est pas arrivé.
-- Renvoie la fonction qui l'affiche en couleurs (trouvé) ou en silhouette noire.
-- Un météore spécial s'affiche pareil : rarity porte alors sa clé et sa couleur, et folderName vaut « ModelesSpeciaux ».
function Fenetres.meteorView(parent: GuiObject, position: UDim2, size: UDim2, rarity, folderName: string?): (boolean) -> ()
	local ball = UI.make("Frame", {
		Position = position,
		Size = size,
		BackgroundColor3 = rarity.color,
		ZIndex = 2,
		Parent = parent,
	}, { UI.corner(1000) })
	local view = modelView(parent, position, size, folderName or "ModelesMeteores", rarity.key, function()
		ball.Visible = false
	end)
	return function(found: boolean)
		ball.BackgroundColor3 = if found then rarity.color else Color3.new(0, 0, 0)
		view.ImageColor3 = if found then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
	end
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
		ZIndex = 5,
		Parent = gui,
	})

	local current: Window? = nil

	local function close()
		if current then
			current.frame.Visible = false
			current = nil
		end
		shade.Visible = false
	end
	shade.Activated:Connect(close)

	local function create(title: string, width: number, height: number, color: Color3, high: boolean?): Window
		local frame = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, if high then 0 else 0.5),
			Position = if high then UDim2.new(0.5, 0, 0, HIGH_TOP) else UDim2.fromScale(0.5, 0.58),
			Size = UDim2.fromOffset(width, height),
			BackgroundTransparency = 1,
			Active = true, -- un clic sur la fenêtre ne ferme pas par le fond
			Visible = false,
			ZIndex = 6,
			Parent = gui,
		})
		local scale = UI.make("UIScale", { Name = "Echelle", Parent = frame })
		local face = UI.surface(frame, UI.Colors.panel, 28, 1)

		local banner = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -26),
			Size = UDim2.fromOffset(math.min(300, width - 160), 54),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = face,
		})
		local bannerFace = UI.surface(banner, color, 22)
		UI.text({ Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 1, -16), Text = title, Parent = bannerFace })

		local _, crossFace = UI.bubbleButton({
			Name = "Fermer",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 14, 0, -18),
			Size = CROSS_SIZE,
			ZIndex = 4,
			Parent = face,
		}, RED, 18, close)
		UI.text({ Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -16), Text = "X", Parent = crossFace })

		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if frame.Visible then
				scale.Scale = 0.8
				TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end)
		return { frame = frame, face = face }
	end

	-- Ouvre la fenêtre à la place de l'autre ; la referme si elle était déjà ouverte
	local function toggle(window: Window)
		local same = current == window
		close()
		if not same then
			current = window
			shade.Visible = true
			window.frame.Visible = true
		end
	end

	return { create = create, toggle = toggle, close = close }
end

return Fenetres
