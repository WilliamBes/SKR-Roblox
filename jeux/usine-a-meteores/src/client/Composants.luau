-- Briques de l'interface, dans le style « bonbon vinyle » : surfaces bombées avec épaisseur et reflet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Composants = {}

local DARK = Color3.fromRGB(45, 25, 60)
local WHITE = Color3.new(1, 1, 1)
local LIP = 6 -- épaisseur visible sous un bouton, en pixels

Composants.Colors = {
	dark = DARK,
	panel = Color3.fromRGB(95, 68, 161),
	green = Color3.fromRGB(70, 210, 115),
	gold = Color3.fromRGB(255, 190, 40),
	blue = Color3.fromRGB(60, 160, 250),
	orange = Color3.fromRGB(255, 135, 45),
	purple = Color3.fromRGB(160, 90, 245),
	cash = Color3.fromRGB(255, 225, 90),
	chip = Color3.fromRGB(30, 20, 55),
	card = Color3.fromRGB(115, 92, 178),
	grey = Color3.fromRGB(125, 120, 150),
	greyPurple = Color3.fromRGB(122, 92, 160),
}

-- Image affichée tant que l'icône n'est pas envoyée sur Roblox (id 0 dans Config.Icons)
local EMOJIS = {
	shop = "🛒", pets = "🐾", gifts = "🎁", coin = "💰", gem = "💎", bolt = "⚡", factory = "🏭", magnet = "🧲",
	cashbag = "💰", meteor = "☄️", coins = "✨", clover = "🍀", eggBasic = "🥚", eggCosmic = "🥚", eggGalaxy = "🥚",
	eggNebula = "🥚", eggSolar = "🥚",
	speed = "👟", index = "📖", settings = "⚙️", home = "🏠",
}

-- Émoji de remplacement d’une icône (pour les petits boutons de texte)
function Composants.emoji(name: string): string
	return (EMOJIS :: { [string]: string })[name] or ""
end

function Composants.make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(instance :: any)[k] = v
		end
	end
	for _, child in (children or {}) :: { Instance } do
		child.Parent = instance
	end
	instance.Parent = props.Parent
	return instance
end
local make = Composants.make

function Composants.corner(radius: number?)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function Composants.stroke(color: Color3?, thickness: number?)
	return make("UIStroke", {
		Color = color or Color3.new(0, 0, 0),
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- Texte blanc à contour foncé
function Composants.text(props): TextLabel
	props.BackgroundTransparency = 1
	props.Font = Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	props.ZIndex = props.ZIndex or 3
	return make("TextLabel", props, { make("UIStroke", { Color = DARK, Thickness = 2.5 }) })
end

-- Pose une surface bombée dans holder et renvoie sa face, où placer le contenu
function Composants.surface(holder: GuiObject, color: Color3, radius: number, gloss: number?): Frame
	make("Frame", {
		Name = "Lip",
		Position = UDim2.fromOffset(0, LIP),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color:Lerp(DARK, 0.45),
		Parent = holder,
	}, { Composants.corner(radius), Composants.stroke(DARK, 3) })
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		Parent = holder,
	}, {
		Composants.corner(radius),
		Composants.stroke(DARK, 3),
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(color:Lerp(WHITE, 0.3), color:Lerp(DARK, 0.1)),
		}),
	})
	-- Reflet, créé en premier pour rester sous le contenu
	make("Frame", {
		Position = UDim2.fromOffset(8, 5),
		Size = UDim2.new(1, -16, 0.28, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = gloss or 0.7,
		Parent = face,
	}, { Composants.corner(math.max(4, radius - 6)) })
	return face
end

-- Change la couleur d'une surface posée dans holder
function Composants.recolor(holder: GuiObject, color: Color3)
	local lip = holder:FindFirstChild("Lip") :: Frame
	lip.BackgroundColor3 = color:Lerp(DARK, 0.45)
	local gradient = (holder:FindFirstChild("Face") :: Frame):FindFirstChildOfClass("UIGradient") :: UIGradient
	gradient.Color = ColorSequence.new(color:Lerp(WHITE, 0.3), color:Lerp(DARK, 0.1))
end

-- Bouton bombé qui s'enfonce quand on appuie. Renvoie le bouton et sa face.
function Composants.bubbleButton(props, color: Color3, radius: number, onClick: (() -> ())?): (TextButton, Frame)
	props.BackgroundTransparency = 1
	props.Text = ""
	local b = make("TextButton", props)
	local face = Composants.surface(b, color, radius)
	local function press(down: boolean)
		face.Position = UDim2.fromOffset(0, if down then LIP - 1 else 0)
	end
	b.MouseButton1Down:Connect(function()
		press(true)
	end)
	b.MouseButton1Up:Connect(function()
		press(false)
	end)
	b.MouseLeave:Connect(function()
		press(false)
	end)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b, face
end

-- Curseur horizontal de 0 à 1 (souris et doigt). onChange pendant le glissement, onCommit une fois relâché.
-- La zone touchable est plus haute que la barre, pour le doigt.
function Composants.slider(parent: GuiObject, position: UDim2, size: UDim2, value: number, color: Color3, onChange: (number) -> (), onCommit: (number) -> ())
	local UserInputService = game:GetService("UserInputService")
	local hit = make("TextButton", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
		Parent = parent,
	})
	local track = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = DARK,
		Parent = hit,
	}, { Composants.corner(9), Composants.stroke(DARK, 2) })
	local fill = make("Frame", {
		Size = UDim2.fromScale(value, 1),
		BackgroundColor3 = color,
		Parent = track,
	}, { Composants.corner(9) })
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(value, 0.5),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = WHITE,
		ZIndex = 4,
		Parent = track,
	}, { Composants.corner(15), Composants.stroke(DARK, 3) })

	local current = value
	local function set(newValue: number)
		current = math.clamp(newValue, 0, 1)
		fill.Size = UDim2.fromScale(current, 1)
		knob.Position = UDim2.fromScale(current, 0.5)
	end
	local function fromInput(input: InputObject): number
		return math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
	end

	local dragging = false
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			set(fromInput(input))
			onChange(current)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			set(fromInput(input))
			onChange(current)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			onCommit(current)
		end
	end)

	return {
		frame = hit,
		-- Valeur venue du serveur : ignorée pendant un glissement
		set = function(newValue: number)
			if not dragging then
				set(newValue)
			end
		end,
	}
end

-- Icône du jeu (Config.Icons), centrée sur position
function Composants.icon(parent: GuiObject, name: string, position: UDim2, size: number): GuiObject
	local props: { [string]: any } = {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = parent,
	}
	local id = (Config.Icons :: { [string]: number })[name] or 0
	if id == 0 then
		props.Text = (EMOJIS :: { [string]: string })[name] or ""
		props.TextScaled = true
		return make("TextLabel", props)
	end
	props.Image = "rbxassetid://" .. id
	return make("ImageLabel", props)
end

return Composants
