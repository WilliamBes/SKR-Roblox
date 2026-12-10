-- Briques pour construire les modèles en code : pièces ancrées, aux surfaces lisses.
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

-- Toit à deux pentes, faîtage le long de X, posé sur cf (centre de sa base)
function Bloc.roof(parent: Instance, width: number, height: number, depth: number, cf: CFrame, color: Color3, material: Enum.Material?)
	local half = Vector3.new(width, height, depth / 2)
	Bloc.wedge(parent, half, cf * CFrame.new(0, height / 2, -depth / 4), color, material)
	Bloc.wedge(parent, half, cf * CFrame.new(0, height / 2, depth / 4) * CFrame.Angles(0, math.pi, 0), color, material)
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

-- Texte ou emoji peint sur une face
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
