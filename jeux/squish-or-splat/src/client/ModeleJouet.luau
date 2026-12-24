-- Fabrique les jouets de la collection, en version normale ou crêpe (voir Pate et Dessins).
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Pate = require(script.Parent.Pate)

local ModeleJouet = {}

local DRAW = {
	require(script.Parent.Dessins.Snack),
	require(script.Parent.Dessins.Wild),
	require(script.Parent.Dessins.Gadget),
	require(script.Parent.Dessins.Spooky),
	require(script.Parent.Dessins.Cosmic),
} :: any
local WEEKLY = require(script.Parent.Dessins.Semaine) :: any

ModeleJouet.FLAT = { 1.18, 1.08, 0.14 } -- largeur, hauteur et épaisseur d'une crêpe

-- Repeint un jouet en or ou en arc-en-ciel, sans toucher au noir et au blanc du visage
local function paint(pate: any, variant: string)
	for _, piece in pate.pieces do
		local hue, saturation, value = piece.part.Color:ToHSV()
		if value < 0.32 or (saturation < 0.06 and value > 0.94) then
			continue
		end
		if variant == "gold" then
			piece.part.Color = Color3.fromHSV(0.118 + hue * 0.02, 0.6 + saturation * 0.3, 0.84 + value * 0.16)
			piece.part.Reflectance = 0.04
		else
			hue = (piece.cframe.Y / 4.6 + piece.cframe.X * 0.06) % 1
			piece.part.Color = Color3.fromHSV(hue, 0.55 + saturation * 0.2, 0.75 + value * 0.25)
			piece.part.Reflectance = 0.05
		end
	end
end

-- family : numéro du jouet pour un jouet de la semaine. lite : sans les petits détails, pour les jouets lointains. variant : version rare (Config.Variants)
function ModeleJouet.build(family: number, rarity: number, flat: boolean?, lite: boolean?, variant: string?): any
	local pate = Pate.new("Jouet", lite, flat)
	local draw = if rarity == Config.Weekly.rarity then WEEKLY[family] else DRAW[family][rarity]
	draw(pate)
	if variant == "big" then
		pate.size = Config.Variants.big.size
	elseif variant then
		paint(pate, variant)
	end
	return pate
end

-- Pose un jouet debout à cframe. Une crêpe est écrasée de face, comme un autocollant ; lying : couchée, visage vers le ciel.
function ModeleJouet.pose(pate: any, cframe: CFrame, scale: number, lying: boolean?)
	if pate.flat then
		local flat = ModeleJouet.FLAT
		if lying then
			cframe = cframe * CFrame.new(0, 0.35 * scale, -2.2 * scale) * CFrame.Angles(math.pi / 2, 0, 0)
		end
		pate:pose(cframe, scale, flat[1], flat[2], flat[3])
	else
		pate:pose(cframe, scale, 1, 1, 1)
	end
end

return ModeleJouet
