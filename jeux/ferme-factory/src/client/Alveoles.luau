-- Les alvéoles de l'arbre d'améliorations : leur forme, leur fond selon ce qu'on a acheté, et ce qui s'écrit dedans.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dessins = require(ReplicatedStorage.Shared.Dessins)
local UI = require(script.Parent.Composants)

local Alveoles = {}

local RATIO = math.sqrt(3) / 2 -- largeur d'une alvéole, pour une hauteur de 1
Alveoles.HEIGHT = 88
Alveoles.WIDTH = Alveoles.HEIGHT * RATIO
-- Hauteur d'une case : celle à acheter ensuite, la plus grande et cerclée de blanc ; celles d'après, plus petites
Alveoles.GOAL, Alveoles.AFTER = 91, 76
Alveoles.RING = 5 -- largeur de l'anneau d'une case à acheter ensuite, et de celle que montre la fiche

local WHITE = Color3.new(1, 1, 1)

-- Alvéole pointue en haut, faite de trois rectangles tournés, en dégradé du haut vers le bas
function Alveoles.shape(parent: GuiObject, height: number, top: Color3, bottom: Color3, zIndex: number, drop: number?)
	for _, turn in { 0, 60, 120 } do
		local face = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, drop or 0),
			Size = UDim2.fromOffset(height * RATIO, height / 2),
			Rotation = turn,
			BackgroundColor3 = if top == bottom then top else WHITE,
			BorderSizePixel = 0,
			ZIndex = zIndex,
			Parent = parent,
		}, { UI.corner(height * 0.05) })
		if top ~= bottom then
			-- Le rectangle droit ne couvre que la moitié du milieu : il prend le milieu du dégradé
			local from, to = if turn == 0 then 0.25 else 0, if turn == 0 then 0.75 else 1
			UI.make("UIGradient", { Rotation = 90 - turn, Color = ColorSequence.new(top:Lerp(bottom, from), top:Lerp(bottom, to)), Parent = face })
		end
	end
end

-- Hauteur d'une case de l'arbre selon son look (voir case)
function Alveoles.height(look: string): number
	return if look == "next" or look == "locked"
		then Alveoles.GOAL
		elseif look == "later" or look == "future" then Alveoles.AFTER
		else Alveoles.HEIGHT
end

-- Une case de l'arbre, centrée en x, y. look : "bought", "asleep" (achetée, mais une étape plus basse est en service), "next",
-- "locked" (la suivante, pas encore permise), "later" ou "future". selected : cerclée d'or, la fiche en parle
function Alveoles.case(parent: GuiObject, name: string, x: number, y: number, height: number, tone: string, look: string, selected: boolean): TextButton
	local colors = UI.Tones[tone]
	local goal = look == "next" or look == "locked"
	local holder = UI.make("TextButton", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(height * RATIO, height),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = if selected then 5 elseif goal then 4 else 3,
		Parent = parent,
	})
	-- Une case à venir n'a ni tranche ni reflet : il y en a des dizaines
	if look == "future" then
		Alveoles.shape(holder, height, colors[3], colors[3], 2)
		Alveoles.shape(holder, height - 9, colors[1], colors[2], 3)
		return holder
	end
	if goal or selected then
		local color = if selected then UI.Colors.cash else WHITE
		Alveoles.shape(holder, height + Alveoles.RING * 2, color, color, 1)
	end
	local dim = look == "locked" or look == "later"
	local edge = if dim then colors[4] else colors[3]
	if not goal then
		Alveoles.shape(holder, height, colors[4], colors[4], 2, 3)
	end
	Alveoles.shape(holder, height, edge, edge, 2)
	local top, bottom = colors[1], colors[2]
	if look == "later" then
		top, bottom = colors[3]:Lerp(colors[4], 0.4), colors[4]
	elseif look == "locked" then
		top, bottom = colors[3], colors[3]
	elseif look == "asleep" then
		top, bottom = colors[2], colors[3]
	end
	Alveoles.shape(holder, height - 9, top, bottom, 3)
	-- Reflet en diagonale
	UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.33, 0.45),
		Size = UDim2.fromScale(0.26, 0.6),
		Rotation = 22,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = if dim or look == "asleep" then 0.94 else 0.84,
		ZIndex = 3,
		Parent = holder,
	}, { UI.corner(6) })
	return holder
end

-- Ce que donne un rang : un texte, ou les icônes de ce qu'il concerne
function Alveoles.gain(parent: GuiObject, position: UDim2, width: number, height: number, text: string, props: any)
	local keys = Dessins.split(text)
	if keys then
		for i, key in keys do
			UI.emoji(parent, key, position + UDim2.fromOffset((i - (#keys + 1) / 2) * height, height / 2), height, 4)
		end
		return
	end
	props.AnchorPoint = Vector2.new(0.5, 0)
	props.Position = position
	props.Size = UDim2.fromOffset(width, height)
	props.Text = text
	props.ZIndex = 4
	props.Parent = parent
	UI.text(props)
end

return Alveoles
