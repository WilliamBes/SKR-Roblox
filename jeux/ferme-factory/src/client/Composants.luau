-- Briques de l'interface : surfaces bombées avec épaisseur et reflet, dans des tons de ferme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Dessins = require(ReplicatedStorage.Shared.Dessins)
local Icone = require(ReplicatedStorage.Shared.Icone)

local Composants = {}

local DARK = Color3.fromRGB(62, 40, 24)
local WHITE = Color3.new(1, 1, 1)
local LIP = 5 -- épaisseur visible sous un bouton, en pixels

Composants.Colors = {
	dark = DARK,
	panel = Color3.fromRGB(150, 104, 66),
	card = Color3.fromRGB(184, 138, 94),
	green = Color3.fromRGB(96, 190, 78),
	gold = Color3.fromRGB(255, 190, 40),
	blue = Color3.fromRGB(68, 156, 235),
	orange = Color3.fromRGB(245, 135, 45),
	red = Color3.fromRGB(222, 75, 65),
	purple = Color3.fromRGB(160, 100, 220),
	cash = Color3.fromRGB(255, 230, 105),
	chip = Color3.fromRGB(48, 32, 20),
	grey = Color3.fromRGB(135, 125, 115),
	cream = Color3.fromRGB(250, 236, 205),
}

function Composants.rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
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
	return make("TextLabel", props, { make("UIStroke", { Color = DARK, Thickness = 2 }) })
end

-- Change l'icône d'un cadre posé par Composants.emoji. Les icônes du jeu sont dessinées (voir
-- shared/Dessins) ; les autres restent des émojis écrits.
function Composants.setEmoji(holder: GuiObject, text: string)
	holder:ClearAllChildren()
	if Dessins.icons[text] then
		Icone.fill(holder, text, holder:GetAttribute("Pixels") :: number)
		return
	end
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextScaled = true,
		ZIndex = holder.ZIndex,
		Parent = holder,
	})
end

-- Icône du jeu, centrée sur position
function Composants.emoji(parent: GuiObject, text: string, position: UDim2, size: number, zIndex: number?): Frame
	local holder = make("Frame", {
		Name = "Icone",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		ZIndex = zIndex or 3,
		Parent = parent,
	})
	holder:SetAttribute("Pixels", size)
	Composants.setEmoji(holder, text)
	return holder
end

-- Pose une surface bombée dans holder et renvoie sa face, où placer le contenu
function Composants.surface(holder: GuiObject, color: Color3, radius: number, gloss: number?): Frame
	make("Frame", {
		Name = "Lip",
		Position = UDim2.fromOffset(0, LIP),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color:Lerp(DARK, 0.45),
		ZIndex = holder.ZIndex,
		Parent = holder,
	}, { Composants.corner(radius), Composants.stroke(DARK, 2.5) })
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		ZIndex = holder.ZIndex,
		Parent = holder,
	}, {
		Composants.corner(radius),
		Composants.stroke(DARK, 2.5),
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(color:Lerp(WHITE, 0.22), color:Lerp(DARK, 0.08)),
		}),
	})
	-- Reflet, créé en premier pour rester sous le contenu
	make("Frame", {
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.new(1, -16, 0.26, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = gloss or 0.75,
		Parent = face,
	}, { Composants.corner(math.max(4, radius - 6)) })
	return face
end

-- Change la couleur d'une surface posée dans holder
function Composants.recolor(holder: GuiObject, color: Color3)
	local lip = holder:FindFirstChild("Lip") :: Frame
	lip.BackgroundColor3 = color:Lerp(DARK, 0.45)
	local gradient = (holder:FindFirstChild("Face") :: Frame):FindFirstChildOfClass("UIGradient") :: UIGradient
	gradient.Color = ColorSequence.new(color:Lerp(WHITE, 0.22), color:Lerp(DARK, 0.08))
end

local pressListeners: { () -> () } = {}

-- fn() chaque fois qu'un bouton bombé est activé
function Composants.onPress(fn: () -> ())
	table.insert(pressListeners, fn)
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
	b.Activated:Connect(function()
		for _, fn in pressListeners do
			fn()
		end
	end)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b, face
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Curseur horizontal de 0 à 1 (souris et doigt). onChange pendant le glissement, onCommit une fois relâché.
-- La zone touchable est plus haute que la barre, pour le doigt.
function Composants.slider(parent: GuiObject, position: UDim2, size: UDim2, value: number, color: Color3, onChange: (number) -> (), onCommit: (number) -> ())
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
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = DARK,
		ZIndex = 3,
		Parent = hit,
	}, { Composants.corner(8) })
	local fill = make("Frame", {
		Size = UDim2.fromScale(value, 1),
		BackgroundColor3 = color,
		ZIndex = 3,
		Parent = track,
	}, { Composants.corner(8) })
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(value, 0.5),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = WHITE,
		ZIndex = 4,
		Parent = track,
	}, { Composants.corner(14), Composants.stroke(DARK, 3) })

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
		if isPress(input) then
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
		if dragging and isPress(input) then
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

return Composants
