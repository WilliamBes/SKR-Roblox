-- Fabrique les jouets de la collection, en version normale ou crêpe (voir Pate et Dessins).
local Pate = require(script.Parent.Pate)

local ModeleJouet = {}

local DRAW = {
	require(script.Parent.Dessins.Snack),
	require(script.Parent.Dessins.Wild),
	require(script.Parent.Dessins.Gadget),
	require(script.Parent.Dessins.Spooky),
	require(script.Parent.Dessins.Cosmic),
} :: any

ModeleJouet.FLAT = { 1.18, 1.08, 0.14 } -- largeur, hauteur et épaisseur d'une crêpe

-- lite : sans les petits détails, pour les jouets lointains
function ModeleJouet.build(family: number, rarity: number, flat: boolean?, lite: boolean?): any
	local pate = Pate.new("Jouet", lite, flat)
	DRAW[family][rarity](pate)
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
