-- Briques pour construire les modèles en code : pièces ancrées, aux surfaces lisses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dessins = require(ReplicatedStorage.Shared.Dessins)
local Icone = require(ReplicatedStorage.Shared.Icone)

local Bloc = {}

function Bloc.rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function setup(part: BasePart, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance)
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

function Bloc.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	setup(part, size, cf, color, material, parent)
	return part
end

function Bloc.wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): WedgePart
	local part = Instance.new("WedgePart")
	setup(part, size, cf, color, material, parent)
	return part
end

-- Cylindre debout, cf au centre
function Bloc.cylinder(parent: Instance, height: number, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	setup(part, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, parent)
	return part
end

function Bloc.ball(parent: Instance, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	setup(part, Vector3.new(diameter, diameter, diameter), cf, color, material, parent)
	return part
end

-- Pièce de décor : on la traverse, les clics aussi
function Bloc.ghost<T>(part: T & BasePart): T & BasePart
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

-- Toit à deux pentes, faîtage le long de X, posé sur cf (centre de sa base). Tuiles par défaut.
function Bloc.roof(parent: Instance, width: number, height: number, depth: number, cf: CFrame, color: Color3, material: Enum.Material?)
	local half = Vector3.new(width, height, depth / 2)
	local tiles = material or Enum.Material.ClayRoofTiles
	Bloc.wedge(parent, half, cf * CFrame.new(0, height / 2, -depth / 4), color, tiles)
	Bloc.wedge(parent, half, cf * CFrame.new(0, height / 2, depth / 4) * CFrame.Angles(0, math.pi, 0), color, tiles)
	-- Faîtière et planches de rive
	local trim = color:Lerp(Color3.new(0, 0, 0), 0.35)
	Bloc.ghost(Bloc.part(parent, Vector3.new(width + 0.4, 0.4, 0.7), cf * CFrame.new(0, height, 0), trim, Enum.Material.Wood))
	for _, z in { -depth / 2, depth / 2 } do
		Bloc.part(parent, Vector3.new(width + 0.3, 0.35, 0.45), cf * CFrame.new(0, 0.15, z), trim, Enum.Material.Wood)
	end
end

-- Habillage d'un mur rectangulaire : soubassement en pierre, poteaux d'angle et poutre haute.
-- cf : au sol, au centre du bâtiment.
function Bloc.timber(parent: Instance, width: number, height: number, depth: number, cf: CFrame, wood: Color3)
	Bloc.part(parent, Vector3.new(width + 0.3, 1.2, depth + 0.3), cf * CFrame.new(0, 0.6, 0), Color3.fromRGB(150, 145, 138), Enum.Material.Cobblestone)
	for _, x in { -width / 2, width / 2 } do
		for _, z in { -depth / 2, depth / 2 } do
			Bloc.part(parent, Vector3.new(0.6, height, 0.6), cf * CFrame.new(x, height / 2, z), wood, Enum.Material.Wood)
		end
		Bloc.part(parent, Vector3.new(0.45, 0.45, depth), cf * CFrame.new(x, height - 0.25, 0), wood, Enum.Material.Wood)
	end
	for _, z in { -depth / 2, depth / 2 } do
		Bloc.part(parent, Vector3.new(width, 0.45, 0.45), cf * CFrame.new(0, height - 0.25, z), wood, Enum.Material.Wood)
	end
end

-- Fenêtre avec cadre. cf : centre de la vitre, face avant vers -Z.
-- shutter : ajoute des volets de cette couleur et une jardinière (sur un mur plat seulement).
function Bloc.window(parent: Instance, cf: CFrame, shutter: Color3?)
	local frame = Color3.fromRGB(245, 242, 232)
	Bloc.part(parent, Vector3.new(2, 2, 0.3), cf, Color3.fromRGB(165, 215, 245), Enum.Material.Glass)
	Bloc.ghost(Bloc.part(parent, Vector3.new(2, 0.15, 0.4), cf, frame, Enum.Material.Wood))
	Bloc.ghost(Bloc.part(parent, Vector3.new(0.15, 2, 0.4), cf, frame, Enum.Material.Wood))
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(2.4, 0.2, 0.45), cf * CFrame.new(0, side * 1.1, 0), frame, Enum.Material.Wood))
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.2, 2.4, 0.45), cf * CFrame.new(side * 1.1, 0, 0), frame, Enum.Material.Wood))
	end
	if not shutter then
		return
	end
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.75, 2.3, 0.25), cf * CFrame.new(side * 1.6, 0, -0.05), shutter, Enum.Material.WoodPlanks))
	end
	Bloc.ghost(Bloc.part(parent, Vector3.new(2.6, 0.5, 0.7), cf * CFrame.new(0, -1.45, -0.2), Color3.fromRGB(150, 102, 62), Enum.Material.WoodPlanks))
	for i = -2, 2 do
		local petals = if i % 2 == 0 then Color3.fromRGB(235, 80, 100) else Color3.fromRGB(255, 205, 70)
		Bloc.ghost(Bloc.ball(parent, 0.45, cf * CFrame.new(i * 0.5, -1.05, -0.25), petals))
	end
end

function Bloc.model(parent: Instance?, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

function Bloc.folder(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

-- Largeur et hauteur d'une face, en studs
local function faceSize(size: Vector3, face: Enum.NormalId): (number, number)
	if face == Enum.NormalId.Left or face == Enum.NormalId.Right then
		return size.Z, size.Y
	elseif face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then
		return size.X, size.Z
	end
	return size.X, size.Y
end

-- Texte ou icônes peints sur une face. Un texte fait d'icônes du jeu est dessiné.
function Bloc.paint(part: BasePart, text: string, face: Enum.NormalId, color: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 1
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.Parent = gui
	local keys = Dessins.split(text)
	if keys then
		label.Text = ""
		local width, height = faceSize(part.Size, face)
		local side = math.min(height, width / #keys) * 0.92 * gui.PixelsPerStud
		for i, key in keys do
			Icone.draw(gui, key, { position = UDim2.fromScale((i - 0.5) / #keys, 0.5), size = UDim2.fromOffset(side, side), pixels = side })
		end
	end
	gui.Parent = part
	return label
end

-- Texte flottant traduit par le client : il lit la clé dans les attributs (voir client/Panneaux)
function Bloc.sign(part: BasePart, key: string, height: number, icon: string?)
	part:SetAttribute("SignKey", key)
	part:SetAttribute("SignHeight", height)
	part:SetAttribute("SignIcon", icon or "")
	part:AddTag("Panneau")
end

-- Invite à appuyer, traduite par le client
function Bloc.prompt(part: BasePart, key: string, name: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt:SetAttribute("TextKey", key)
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:AddTag("Invite")
	prompt.Parent = part
	return prompt
end

return Bloc
