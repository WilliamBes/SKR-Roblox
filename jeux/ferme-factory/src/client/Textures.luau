-- Textures des vêtements, façon dessin animé (voir direction-artistique.md) : carreaux, surpiqûres.
-- Aucune image à mettre en ligne : tout est fait de cadres, placés en studs sur la face. Les motifs ne
-- tiennent pas sur un MeshPart : ils sont dessinés sur un calque invisible posé sur ses faces plates,
-- rentré de la largeur de l'arête. Chaque fonction renvoie les calques qu'elle a créés.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)

local Textures = {}

local C = Palette.couleurs
local PPU = 60 -- pixels par stud
local FAR = 110 -- au-delà, le motif n'est plus dessiné (téléphones)
local LIFT = 0.012 -- le calque dépasse à peine de la face
local SIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }

type Draw = (gui: SurfaceGui, width: number, height: number) -> ()

-- Toile d'une face
local function canvas(part: BasePart, face: Enum.NormalId): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Motif" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPU
	gui.LightInfluence = 1
	gui.MaxDistance = FAR
	gui.Parent = part
	return gui
end

-- Un calque pour l'avant et l'arrière, un pour les flancs ; edge : largeur de l'arête de la pièce
local function layers(part: BasePart, edge: number, faces: { Enum.NormalId }, draw: Draw): { BasePart }
	local size = part.Size
	local result: { BasePart } = {}
	for _, flank in { false, true } do
		local layer: Part? = nil
		for _, face in faces do
			if (face == Enum.NormalId.Left or face == Enum.NormalId.Right) ~= flank then
				continue
			end
			if not layer then
				local new = Instance.new("Part")
				new.Anchored = true
				new.CanCollide = false
				new.CanQuery = false
				new.CanTouch = false
				new.CastShadow = false
				new.Transparency = 1
				new.Size = if flank then Vector3.new(size.X + LIFT, size.Y - edge * 2, size.Z - edge * 2) else Vector3.new(size.X - edge * 2, size.Y - edge * 2, size.Z + LIFT)
				new.CFrame = part.CFrame
				new.Parent = part.Parent
				table.insert(result, new)
				layer = new
			end
			local calque = layer :: Part
			draw(canvas(calque, face), if flank then calque.Size.Z else calque.Size.X, calque.Size.Y)
		end
	end
	return result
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
	local step = 0.16
	for i = 0, math.floor(length / step) - 1 do
		if vertical then
			rect(gui, x, y + i * step, 0.045, step * 0.6, C.paille)
		else
			rect(gui, x + i * step, y, step * 0.6, 0.045, C.paille)
		end
	end
end

-- Larges carreaux : bandes sombres croisées et liserés jaunes
local function squares(gui: SurfaceGui, width: number, height: number)
	local dark = Palette.sombre(C.rouge, 0.55)
	for x = 0.06, width, 0.42 do
		rect(gui, x, 0, math.min(0.18, width - x), height, dark, 0.5)
		if x + 0.31 < width then
			rect(gui, x + 0.27, 0, 0.04, height, C.jaune, 0.25)
		end
	end
	for y = 0.06, height, 0.42 do
		rect(gui, 0, y, width, math.min(0.18, height - y), dark, 0.5)
		if y + 0.31 < height then
			rect(gui, 0, y + 0.27, width, 0.04, C.jaune, 0.25)
		end
	end
end

-- Chemise à larges carreaux
function Textures.plaid(part: BasePart, edge: number, faces: { Enum.NormalId }?): { BasePart }
	return layers(part, edge, faces or SIDES, squares)
end

-- Toile de jean : grosses surpiqûres sur les côtés
function Textures.denim(part: BasePart, edge: number, faces: { Enum.NormalId }?): { BasePart }
	return layers(part, edge, faces or SIDES, function(gui, width, height)
		stitches(gui, 0.04, 0.05, height - 0.05, true)
		stitches(gui, width - 0.085, 0.05, height - 0.05, true)
	end)
end

-- Plastron : surpiqûre tout autour
function Textures.bib(part: BasePart, edge: number): { BasePart }
	return layers(part, edge, { Enum.NormalId.Front }, function(gui, width, height)
		stitches(gui, 0.06, 0.05, width - 0.1, false)
		stitches(gui, 0.06, height - 0.09, width - 0.1, false)
		stitches(gui, 0.04, 0.1, height - 0.16, true)
		stitches(gui, width - 0.085, 0.1, height - 0.16, true)
	end)
end

-- Pièce rapportée sur un genou, à carreaux, cousue tout autour
function Textures.patch(part: BasePart, edge: number): { BasePart }
	return layers(part, edge, { Enum.NormalId.Front }, function(gui, width, height)
		squares(gui, width, height)
		stitches(gui, 0.03, 0.02, width - 0.04, false)
		stitches(gui, 0.03, height - 0.06, width - 0.04, false)
		stitches(gui, 0.02, 0.05, height - 0.06, true)
		stitches(gui, width - 0.06, 0.05, height - 0.06, true)
	end)
end

return Textures
