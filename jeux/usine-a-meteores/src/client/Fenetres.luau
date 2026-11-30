-- Fenêtres du jeu : fond assombri, panneau bombé, titre et croix. Une seule fenêtre ouverte à la fois.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.Composants)

local Fenetres = {}

local RED = Color3.fromRGB(230, 60, 75)

export type Window = { frame: Frame, face: Frame }

-- Haut d'une fenêtre « haute » : sous l'argent sur ordinateur, tout en haut sur téléphone
local HIGH_TOP = if UserInputService.TouchEnabled then 44 else 156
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

-- Familier en 3D, tourné vers le joueur. Le serveur dépose les modèles dans ReplicatedStorage.
function Fenetres.petView(parent: GuiObject, position: UDim2, size: UDim2, key: string): ViewportFrame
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
		local folder = ReplicatedStorage:WaitForChild("ModelesFamiliers")
		local template = folder:WaitForChild(key, 120)
		if not template or not template:IsA("BasePart") then
			return
		end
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
	end)
	return view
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
			Size = UDim2.fromOffset(52, 50),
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
