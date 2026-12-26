-- Briques de l'interface : boutons à dégradé, bord fin de la même couleur, tranche et reflet en diagonale.
-- Une « teinte » (go, info, sel…) donne quatre couleurs : claire, pleine, foncée, très foncée.
-- Titres et boutons en Fredoka One, à contour foncé quand le texte est clair ; explications en Nunito, sans contour.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Dessins = require(ReplicatedStorage.Shared.Dessins)
local Icone = require(ReplicatedStorage.Shared.Icone)

local Composants = {}

local WHITE = Color3.new(1, 1, 1)
local DEPTH = 4 -- tranche visible sous un bouton, en pixels
local OUTLINE = 0.085 -- contour des lettres, en part de leur taille
local SHINE, SHINE_PALE = 0.17, 0.42 -- force du reflet, sur une couleur vive ou pâle
local SHINE_ANGLE, SHINE_EDGE = 25, 0.38 -- inclinaison du reflet et part de la surface qu'il couvre

local TITLE = Font.fromEnum(Enum.Font.FredokaOne)
local NOTE = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)

local hex = Color3.fromHex

export type Tone = { Color3 }

Composants.Tones = {
	go = { hex("79d65a"), hex("35a53a"), hex("22752b"), hex("14501d") },
	info = { hex("66bdf8"), hex("2b86dd"), hex("1b5ba0"), hex("103c6e") },
	purple = { hex("b896ff"), hex("8656e8"), hex("5832a8"), hex("3a1f78") },
	orange = { hex("ffb765"), hex("ee7a1c"), hex("ab4e0c"), hex("743204") },
	mint = { hex("7fe3d2"), hex("1fa994"), hex("127063"), hex("0a4a42") },
	red = { hex("ff8f86"), hex("e04444"), hex("9c2430"), hex("6b1420") },
	pink = { hex("ff9fd0"), hex("e2559a"), hex("9c2d68"), hex("6b1745") },
	sel = { hex("ffe78a"), hex("ffc52b"), hex("c98a08"), hex("6b4500") }, -- choisi, objectif, or
	off = { hex("e3e0e8"), hex("c9c4d1"), hex("938c9f"), hex("57505f") }, -- impossible pour l'instant
	future = { hex("857b91"), hex("6a6177"), hex("50475d"), hex("3b3346") }, -- pas encore découvert
	card = { hex("ffffff"), hex("f4eefb"), hex("cbbfdb"), hex("5b4a70") }, -- neutre
	dark = { hex("6a5376"), hex("4a3658"), hex("2e2038"), hex("2e2038") }, -- un gain
	coin = { hex("ffe57f"), hex("f8b91f"), hex("b9790a"), hex("6b4500") }, -- l'argent que l'on possède : une pièce d'or
} :: { [string]: Tone }
local Tones = Composants.Tones

Composants.Colors = {
	ink = hex("4a3350"), -- texte sur fond clair
	soft = hex("6f5a75"), -- explication sur fond clair
	cream = hex("fffaf1"),
	cash = hex("ffe45e"), -- l'argent, toujours en jaune
	poor = hex("a3172a"), -- pas assez d'argent, plein
	gain = hex("1f6427"), -- ce qu'on gagne
	-- Un prix sur une étiquette foncée : on peut le payer, ou pas
	payable = hex("7df05c"),
	unpayable = hex("ff6f66"),
	outline = hex("3a2236"), -- contour d'un texte clair hors d'un bouton
	line = hex("e6d8ea"), -- bord d'une carte
	track = hex("e4d9ec"), -- fond d'une barre
	trackEdge = hex("c3b3d0"),
	veil = hex("281830"), -- voile derrière une fenêtre
}
local Colors = Composants.Colors

function Composants.rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

function Composants.make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	-- Billboard et Surface sont créés en ordre « Global » : les calques d'une icône passeraient sous le
	-- fond de sa pastille (goutte noire). Même ordre que l'écran : chaque cadre compte parmi ses voisins.
	if className == "BillboardGui" or className == "SurfaceGui" then
		(instance :: any).ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	end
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

----------------------------------------------------------------------------------------------------
-- Textes

local function light(color: Color3): boolean
	return color.R * 0.3 + color.G * 0.59 + color.B * 0.11 > 0.62
end

-- Couleur d'un texte posé sur une teinte
function Composants.onTone(tone: string): Color3
	return if tone == "card" or tone == "off" then Tones[tone][4] else WHITE
end

-- Écran posé sur la face avant d'une pièce du monde, d'où l'on écrit en pixels (pixels : par stud). Renvoie le fond, toujours
-- visible, où poser les lignes, puis ce qui s'écrit dessus, effacé quand un texte de tall pixels devient illisible
function Composants.screen(part: BasePart, name: string, pixels: number, tall: number): (any, any)
	local least = if UserInputService.TouchEnabled then Config.Readable.phone else Config.Readable.computer
	local camera = workspace.CurrentCamera
	local function gui(which: string, layer: number, reach: number)
		return make("SurfaceGui", {
			Name = which,
			Face = Enum.NormalId.Front,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = pixels,
			LightInfluence = 0,
			ZOffset = layer,
			MaxDistance = reach,
			Parent = part,
		})
	end
	local back, front = gui("Fond", 0, 0), gui(name, 1, 30)
	-- À l'arrivée du joueur, l'écran n'a pas toujours sa vraie taille ; sur ordinateur, elle change avec la fenêtre
	local function fit()
		local reach = tall / pixels * camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView / 2)) * least)
		front.MaxDistance = math.max(reach, 30)
	end
	fit()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return back, front
end

-- Change la couleur d'un titre. Clair, il a un contour ; foncé, il n'en a pas.
function Composants.paint(label: TextLabel, color: Color3, outline: Color3?)
	label.TextColor3 = color
	local stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Enabled = light(color)
	if outline then
		stroke.Color = outline
	end
end

local function write(props, font: Font): TextLabel
	local max = props.Max
	props.Max = nil
	props.BackgroundTransparency = 1
	props.FontFace = font
	props.TextScaled = true
	props.ZIndex = props.ZIndex or 3
	props.Text = props.Text or ""
	local label = make("TextLabel", props)
	if max then
		make("UITextSizeConstraint", { MaxTextSize = max, Parent = label })
	end
	return label
end

-- Titre ou texte de bouton. Max : taille de texte maximale ; Outline : couleur du contour ;
-- Tone : le texte suit la teinte de la surface où il est posé, même après recolor.
function Composants.text(props): TextLabel
	local outline, tone, color = props.Outline, props.Tone, props.TextColor3
	props.Outline, props.Tone = nil, nil
	local label = write(props, TITLE)
	make("UIStroke", { Color = outline or Colors.outline, Thickness = OUTLINE, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Parent = label })
	if tone then
		label:SetAttribute("Tone", true)
		Composants.paint(label, color or Composants.onTone(tone), Tones[tone][4])
	else
		Composants.paint(label, color or WHITE)
	end
	return label
end

-- Explication, sans contour. Outline : contour pour un texte posé sur le monde.
function Composants.note(props): TextLabel
	local outline = props.Outline
	props.Outline = nil
	props.TextColor3 = props.TextColor3 or Colors.soft
	-- À taille égale, cette police paraît plus petite que celle des titres
	props.Max = if props.Max then math.floor(props.Max * 1.2 + 0.5) else nil
	local label = write(props, NOTE)
	if outline then
		make("UIStroke", { Color = outline, Thickness = OUTLINE, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Parent = label })
	end
	return label
end

-- Une somme dans un texte enrichi (RichText) : en jaune
function Composants.cash(text: string): string
	return '<font color="#ffe45e">' .. text .. "</font>"
end

----------------------------------------------------------------------------------------------------
-- Icônes

-- Change l'icône d'un cadre posé par Composants.emoji. Les icônes du jeu sont dessinées (voir
-- shared/Dessins) ; les autres restent des émojis écrits. shadow : seulement la silhouette de l'icône, de cette couleur
function Composants.setEmoji(holder: GuiObject, text: string, shadow: Color3?)
	local key = if shadow then text .. shadow:ToHex() else text
	if holder:GetAttribute("Key") == key then
		return
	end
	holder:SetAttribute("Key", key)
	holder:ClearAllChildren()
	if Dessins.icons[text] then
		Icone.fill(holder, text, holder:GetAttribute("Pixels") :: number, shadow)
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

-- Signes simples, en traits : points { x1, y1, x2, y2, … } sur une grille de 24
local GLYPHS: { [string]: { { number } } } = {
	plus = { { 4, 12, 20, 12 }, { 12, 4, 12, 20 } },
	minus = { { 4, 12, 20, 12 } },
	cross = { { 5, 5, 19, 19 }, { 19, 5, 5, 19 } },
	left = { { 15, 5, 8, 12, 15, 19 } },
	right = { { 9, 5, 16, 12, 9, 19 } },
	skip = { { 5, 5, 12, 12, 5, 19 }, { 13, 5, 20, 12, 13, 19 } },
	check = { { 4, 13, 9.5, 18.5, 20, 6.5 } },
	arrow = { { 3, 12, 20, 12 }, { 13, 5, 20, 12, 13, 19 } },
}

-- Signe centré sur position : plus, minus, cross, left, right, skip, check, arrow ou lock
function Composants.glyph(parent: GuiObject, kind: string, position: UDim2, size: number, color: Color3, zIndex: number?): Frame
	local holder = make("Frame", {
		Name = "Signe",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		ZIndex = zIndex or 4,
		Parent = parent,
	})
	if kind == "lock" then
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.12),
			Size = UDim2.fromScale(0.42, 0.6),
			BackgroundTransparency = 1,
			Parent = holder,
		}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Composants.stroke(color, size * 0.12) })
		make("Frame", { Position = UDim2.fromScale(0.14, 0.44), Size = UDim2.fromScale(0.72, 0.48), BackgroundColor3 = color, Parent = holder }, { Composants.corner(size * 0.12) })
		return holder
	end
	local width = math.max(3.5, size * 0.19)
	for _, points in GLYPHS[kind] do
		for i = 1, #points - 3, 2 do
			local from, to = Vector2.new(points[i], points[i + 1]) * size / 24, Vector2.new(points[i + 2], points[i + 3]) * size / 24
			local line = to - from
			make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2),
				Size = UDim2.fromOffset(line.Magnitude + width, width),
				Rotation = math.deg(math.atan2(line.Y, line.X)),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Parent = holder,
			}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		end
	end
	return holder
end

----------------------------------------------------------------------------------------------------
-- Surfaces et boutons

local function gradient(tone: string): ColorSequence
	return ColorSequence.new(Tones[tone][1], Tones[tone][2])
end

local function shine(tone: string): NumberSequence
	local clear = 1 - (if tone == "card" or tone == "off" or tone == "sel" then SHINE_PALE else SHINE)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, clear),
		NumberSequenceKeypoint.new(SHINE_EDGE, clear),
		NumberSequenceKeypoint.new(SHINE_EDGE + 0.005, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- Reflet en diagonale d'une surface arrondie
function Composants.reflect(face: GuiObject, tone: string, radius: number)
	make("Frame", { Name = "Reflet", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 1, Parent = face }, {
		Composants.corner(radius),
		make("UIGradient", { Rotation = SHINE_ANGLE, Transparency = shine(tone) }),
	})
end

-- Pose une surface colorée dans holder et renvoie sa face, où placer le contenu. depth : épaisseur de la tranche
function Composants.surface(holder: GuiObject, tone: string, radius: number, depth: number?): Frame
	local dark = Tones[tone][3]
	local thickness = depth or DEPTH
	if thickness > 0 then
		make("Frame", {
			Name = "Lip",
			Position = UDim2.fromOffset(0, thickness),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = dark,
			ZIndex = 1,
			Parent = holder,
		}, { Composants.corner(radius), Composants.stroke(dark, 2) })
	end
	local face = make("Frame", {
		Name = "Face",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		ZIndex = 2,
		Parent = holder,
	}, {
		Composants.corner(radius),
		Composants.stroke(dark, 2),
		make("UIGradient", { Rotation = 90, Color = gradient(tone) }),
	})
	Composants.reflect(face, tone, radius)
	-- Filet clair en haut
	make("Frame", {
		Name = "Filet",
		Position = UDim2.fromOffset(radius * 0.7, 1),
		Size = UDim2.new(1, -radius * 1.4, 0, 2),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Parent = face,
	})
	return face
end

-- Change la teinte d'une surface posée dans holder, et des textes qui la suivent
function Composants.recolor(holder: GuiObject, tone: string)
	if holder:GetAttribute("Shown") == tone then
		return
	end
	holder:SetAttribute("Shown", tone)
	local dark = Tones[tone][3]
	local lip = holder:FindFirstChild("Lip") :: Frame?
	if lip then
		lip.BackgroundColor3 = dark;
		(lip:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = dark
	end
	local face = holder:FindFirstChild("Face") :: any
	face:FindFirstChildOfClass("UIGradient").Color = gradient(tone)
	face:FindFirstChildOfClass("UIStroke").Color = dark
	face.Reflet.UIGradient.Transparency = shine(tone)
	for _, label in face:GetDescendants() do
		if label:IsA("TextLabel") and label:GetAttribute("Tone") then
			Composants.paint(label, Composants.onTone(tone), Tones[tone][4])
		end
	end
end

-- Fond clair, ciel en haut et sol en bas, où poser le dessin d'un véhicule
function Composants.backdrop(parent: GuiObject, position: UDim2, size: UDim2, radius: number): Frame
	return make("Frame", { Name = "Vitrine", Position = position, Size = size, BackgroundColor3 = WHITE, ZIndex = 2, Parent = parent }, {
		Composants.corner(radius),
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("d8ecfd"), hex("fff6df")) }),
	})
end

-- Vitesse d'un véhicule et nombre de caisses, côte à côte ; x, y : le milieu du premier signe. Renvoie de quoi les écrire.
function Composants.vehicleStats(parent: GuiObject, x: number, y: number): (any) -> ()
	local labels = {}
	for i, icon in { "⚡", "📦" } do
		local left = x + (i - 1) * 54
		Composants.emoji(parent, icon, UDim2.fromOffset(left, y), 18)
		labels[i] = Composants.text({ Position = UDim2.fromOffset(left + 11, y - 10), Size = UDim2.fromOffset(28, 19), Max = 15, Text = "", TextColor3 = Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = parent })
	end
	return function(vehicle: any)
		labels[1].Text, labels[2].Text = tostring(vehicle.speed), tostring(vehicle.slots)
	end
end

local pressListeners: { () -> () } = {}

-- fn() chaque fois qu'un bouton est activé
function Composants.onPress(fn: () -> ())
	table.insert(pressListeners, fn)
end

-- Bouton qui s'enfonce quand on appuie. Renvoie le bouton et sa face.
function Composants.bubbleButton(props, tone: string, radius: number, onClick: (() -> ())?): (TextButton, Frame)
	props.BackgroundTransparency = 1
	props.Text = ""
	local b = make("TextButton", props)
	local face = Composants.surface(b, tone, radius)
	local function press(down: boolean)
		face.Position = UDim2.fromOffset(0, if down then DEPTH - 1 else 0)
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

-- Bouton carré : une icône et son nom dessous. Renvoie le bouton, sa face et son texte.
function Composants.tile(props, icon: string, text: string, tone: string, onClick: (() -> ())?): (TextButton, Frame, TextLabel)
	local side = props.Size.Y.Offset
	local b, face = Composants.bubbleButton(props, tone, 18, onClick)
	Composants.emoji(face, icon, UDim2.fromScale(0.5, 0.4), math.floor(side * 0.55))
	local label = Composants.text({ Position = UDim2.new(0, 4, 1, -25), Size = UDim2.new(1, -8, 0, 19), Max = 16, Text = text, Tone = tone, Parent = face })
	return b, face, label
end

-- Pastille de rappel dans le coin d'un bouton
function Composants.dot(button: GuiObject): Frame
	return make("Frame", {
		Name = "Rappel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -3, 0, 3),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = Tones.red[2],
		Visible = false,
		ZIndex = 5,
		Parent = button,
	}, { Composants.corner(9), Composants.stroke(WHITE, 2.5) })
end

-- Une petite lueur en croix, qui naît et s'éteint sans fin. Renvoie de quoi l'animer
local function glint(button: GuiObject, position: UDim2, size: number, every: number): (Frame, Tween)
	local star = make("Frame", { Name = "Lueur", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Rotation = 12, Visible = false, ZIndex = 4, Parent = button })
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	for i = 0, 1 do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = if i == 0 then UDim2.new(1, 0, 0, size * 0.17) else UDim2.new(0, size * 0.17, 1, 0),
			BackgroundColor3 = WHITE,
			Parent = star,
		}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), make("UIGradient", { Rotation = i * 90, Transparency = fade }) })
	end
	local scale = make("UIScale", { Scale = 0, Parent = star })
	return star, TweenService:Create(scale, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, every), { Scale = 1 })
end

-- Fait scintiller un peu un bouton tant que quelque chose y attend le joueur : un reflet le traverse de temps en temps, et deux
-- lueurs naissent à ses coins. radius : celui de ses angles. Renvoie de quoi l'allumer et l'éteindre
function Composants.twinkle(button: GuiObject, radius: number): (boolean) -> ()
	local face = button:FindFirstChild("Face") :: Frame
	local band = make("UIGradient", {
		Rotation = SHINE_ANGLE,
		Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.36, 1),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(0.64, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	local sheen = make("Frame", { Name = "Eclat", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Visible = false, ZIndex = 4, Parent = face }, { Composants.corner(radius), band })
	local tweens = { TweenService:Create(band, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 2), { Offset = Vector2.new(1, 0) }) }
	local shown: { Frame } = { sheen }
	for i, corner in { UDim2.fromOffset(9, 12), UDim2.new(1, -11, 0.62, 0) } do
		local star, tween = glint(button, corner, 26 - i * 4, 1 + i * 0.7)
		table.insert(shown, star)
		table.insert(tweens, tween)
	end
	local lit = false
	return function(on: boolean)
		-- Qui préfère moins d'animations garde seulement la pastille
		on = on and not GuiService.ReducedMotionEnabled
		if on == lit then
			return
		end
		lit = on
		for _, part in shown do
			part.Visible = on
		end
		for _, tween in tweens do
			if on then
				tween:Play()
			else
				tween:Cancel()
			end
		end
	end
end

export type Pill = { frame: Frame, label: TextLabel, set: (string, string?, Color3?) -> () }

-- Étiquette arrondie : rareté, niveau, prix. set(texte, teinte, couleur du texte)
function Composants.pill(props, text: string, tone: string, color: Color3?): Pill
	local max = props.Max
	props.Max = nil
	props.BackgroundColor3 = Tones[tone][2]
	local frame = make("Frame", props, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local stroke = Composants.stroke(Tones[tone][3], 2)
	stroke.Parent = frame
	local label = Composants.text({ Position = UDim2.new(0, 7, 0.12, 0), Size = UDim2.new(1, -14, 0.76, 0), Max = max, Text = text, Tone = tone, TextColor3 = color, Parent = frame })
	return {
		frame = frame,
		label = label,
		set = function(newText: string, newTone: string?, newColor: Color3?)
			label.Text = newText
			if newTone then
				frame.BackgroundColor3 = Tones[newTone][2]
				stroke.Color = Tones[newTone][3]
				Composants.paint(label, newColor or Composants.onTone(newTone), Tones[newTone][4])
			end
		end,
	}
end

-- Barre de progression. set(part de 0 à 1, teinte)
function Composants.bar(parent: GuiObject, position: UDim2, size: UDim2, tone: string, onDark: boolean?): { frame: Frame, set: (number, string?) -> () }
	local round = UDim.new(0.5, 0)
	local frame = make("Frame", {
		Position = position,
		Size = size,
		BackgroundColor3 = if onDark then Colors.veil else Colors.track,
		BackgroundTransparency = if onDark then 0.4 else 0,
		ZIndex = 3,
		Parent = parent,
	}, { make("UICorner", { CornerRadius = round }), Composants.stroke(if onDark then Colors.veil else Colors.trackEdge, 2) })
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, Parent = frame }, { make("UICorner", { CornerRadius = round }) })
	local paint = make("UIGradient", { Rotation = 90, Color = gradient(tone), Parent = fill })
	return {
		frame = frame,
		set = function(ratio: number, newTone: string?)
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
			fill.Visible = ratio > 0
			if newTone then
				paint.Color = gradient(newTone)
			end
		end,
	}
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Curseur horizontal de 0 à 1 (souris et doigt). onChange pendant le glissement, onCommit une fois relâché.
-- La zone touchable est plus haute que la barre, pour le doigt.
function Composants.slider(parent: GuiObject, position: UDim2, size: UDim2, value: number, tone: string, onChange: (number) -> (), onCommit: (number) -> ())
	local hit = make("TextButton", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
		Parent = parent,
	})
	local bar = Composants.bar(hit, UDim2.new(0, 0, 0.5, -8), UDim2.new(1, 0, 0, 16), tone)
	local track = bar.frame
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(value, 0.5),
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1,
		ZIndex = 4,
		Parent = track,
	})
	local knobFace = Composants.surface(knob, "card", 16, 3);
	(knobFace:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Tones[tone][3];
	(knob:FindFirstChild("Lip") :: Frame).BackgroundColor3 = Tones[tone][3]

	local current = value
	local function set(newValue: number)
		current = math.clamp(newValue, 0, 1)
		bar.set(current)
		knob.Position = UDim2.fromScale(current, 0.5)
	end
	set(value)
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
