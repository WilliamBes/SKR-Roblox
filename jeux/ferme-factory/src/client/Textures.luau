-- Textures dessinées sur les faces des pièces, façon dessin animé (voir direction-artistique.md) :
-- larges carreaux, grosses surpiqûres, poches. Aucune image à mettre en ligne : tout est fait de
-- cadres, placés en studs sur la face.
local Textures = {}

local PPU = 60 -- pixels par stud
local FAR = 110 -- au-delà, le motif n'est plus dessiné (téléphones)
local SIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }

local CREAM = Color3.fromRGB(255, 244, 214)
local SHADE = Color3.fromRGB(150, 14, 50)
local GOLD = Color3.fromRGB(255, 208, 50)
local DENIM_DARK = Color3.fromRGB(20, 72, 170)
local DENIM_LIGHT = Color3.fromRGB(130, 196, 255)

-- Toile d'une face, avec sa largeur et sa hauteur en studs
local function canvas(part: BasePart, face: Enum.NormalId): (SurfaceGui, number, number)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Motif" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPU
	gui.LightInfluence = 1
	gui.MaxDistance = FAR
	gui.Parent = part
	local size = part.Size
	if face == Enum.NormalId.Left or face == Enum.NormalId.Right then
		return gui, size.Z, size.Y
	elseif face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then
		return gui, size.X, size.Z
	end
	return gui, size.X, size.Y
end

-- Rectangle en studs depuis le coin haut gauche de la face
local function rect(gui: SurfaceGui, x: number, y: number, width: number, height: number, color: Color3, transparency: number?): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(x * PPU, y * PPU)
	frame.Size = UDim2.fromOffset(math.max(1, width * PPU), math.max(1, height * PPU))
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = transparency or 0
	frame.Parent = gui
	return frame
end

-- Gros points de couture le long d'une ligne droite, horizontale ou verticale
local function stitches(gui: SurfaceGui, x: number, y: number, length: number, vertical: boolean)
	local step = 0.15
	for i = 0, math.floor(length / step) - 1 do
		if vertical then
			rect(gui, x, y + i * step, 0.05, step * 0.6, GOLD)
		else
			rect(gui, x + i * step, y, step * 0.6, 0.05, GOLD)
		end
	end
end

-- Chemise à larges carreaux : bandes sombres croisées et liserés crème
function Textures.plaid(part: BasePart)
	local step = 0.52
	for _, face in SIDES do
		local gui, width, height = canvas(part, face)
		for x = 0.1, width - 0.2, step do
			rect(gui, x, 0, 0.2, height, SHADE, 0.45)
			rect(gui, x + 0.32, 0, 0.05, height, CREAM, 0.15)
		end
		for y = 0.14, height - 0.2, step do
			rect(gui, 0, y, width, 0.2, SHADE, 0.45)
			rect(gui, 0, y + 0.32, width, 0.05, CREAM, 0.15)
		end
	end
end

-- Toile de jean : reflet clair en haut, ombre en bas, grosses surpiqûres sur les côtés
function Textures.denim(part: BasePart, faces: { Enum.NormalId }?)
	local list: { Enum.NormalId } = faces or SIDES
	for _, face in list do
		local gui, width, height = canvas(part, face)
		rect(gui, 0, 0, width, height * 0.22, DENIM_LIGHT, 0.6)
		rect(gui, 0, height * 0.82, width, height * 0.18, DENIM_DARK, 0.55)
		stitches(gui, 0.08, 0.05, height - 0.1, true)
		stitches(gui, width - 0.13, 0.05, height - 0.1, true)
		stitches(gui, 0.1, height - 0.13, width - 0.2, false)
	end
end

-- Plastron : surpiqûre tout autour et grosse poche, avec une carotte brodée
function Textures.bib(part: BasePart, face: Enum.NormalId)
	local gui, width, height = canvas(part, face)
	rect(gui, 0, 0, width, height * 0.16, DENIM_LIGHT, 0.6)
	stitches(gui, 0.08, 0.08, width - 0.16, false)
	stitches(gui, 0.08, 0.1, height - 0.2, true)
	stitches(gui, width - 0.13, 0.1, height - 0.2, true)
	local left, top, w, h = width * 0.2, height * 0.34, width * 0.6, height * 0.54
	local pocket = rect(gui, left, top, w, h, DENIM_DARK, 0.35)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 0.2 * PPU)
	corner.Parent = pocket
	stitches(gui, left + 0.08, top + 0.08, w - 0.16, false)
	-- Carotte et ses fanes
	local x, y = width / 2, top + h * 0.3
	for i = 0, 4 do
		local wide = 0.24 - i * 0.04
		rect(gui, x - wide / 2, y + i * 0.07, wide, 0.075, Color3.fromRGB(255, 138, 30))
	end
	for _, side in { -1, 0, 1 } do
		rect(gui, x + side * 0.08 - 0.03, y - 0.12 + math.abs(side) * 0.03, 0.06, 0.13, Color3.fromRGB(86, 200, 64))
	end
end

-- Pièce rapportée sur un genou, à carreaux, cousue tout autour
function Textures.patch(part: BasePart, face: Enum.NormalId)
	local gui, width, height = canvas(part, face)
	rect(gui, width * 0.4, 0, width * 0.2, height, SHADE, 0.5)
	rect(gui, 0, height * 0.4, width, height * 0.2, SHADE, 0.5)
	stitches(gui, 0.04, 0.03, width - 0.08, false)
	stitches(gui, 0.04, height - 0.08, width - 0.08, false)
	stitches(gui, 0.03, 0.05, height - 0.1, true)
	stitches(gui, width - 0.08, 0.05, height - 0.1, true)
end

return Textures
