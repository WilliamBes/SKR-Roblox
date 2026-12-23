-- Une icône de l'interface : une case de la planche dessinée par outils/icones.js, ou un vrai jouet dans une petite vitrine.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local ModeleJouet = require(script.Parent.ModeleJouet)
local Familiers = require(script.Parent.Dessins.Familiers)
local Pate = require(script.Parent.Pate)
local Planche = require(script.Parent.Dessins.Planche)

local Icone = {}

local FOV = 24
local ANGLE = Vector3.new(0.3, 0.2, -1).Unit -- vue de trois quarts, un peu d'en haut
local MARGIN = 1.16 -- la case garde un peu d'air autour du dessin

local places: { [string]: number } = {}
for i, name in Planche.names do
	places[name] = i - 1
end

local function drawing(holder: GuiObject, name: string)
	local index = places[name] or error("icône inconnue : " .. name)
	local image = Instance.new("ImageLabel")
	image.Name = "Dessin"
	image.Size = UDim2.fromScale(MARGIN, MARGIN)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.BackgroundTransparency = 1
	image.Image = Config.IconSheet
	image.ImageRectSize = Vector2.new(Planche.cell, Planche.cell)
	image.ImageRectOffset = Vector2.new(index % Planche.side, index // Planche.side) * Planche.cell
	image.ZIndex = holder.ZIndex
	image.Parent = holder
end

-- Montre un modèle posé à l'origine et tourné vers -Z
local function show(holder: GuiObject, model: Model): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "Dessin"
	view.Size = UDim2.fromScale(MARGIN, MARGIN)
	view.Position = UDim2.fromScale(0.5, 0.5)
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(178, 170, 196)
	view.LightColor = Color3.fromRGB(255, 252, 245)
	view.LightDirection = Vector3.new(-0.5, -1, 0.9)
	view.ZIndex = holder.ZIndex
	model.Parent = view
	local box, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	local distance = math.max(size.X, size.Y) * 1.1 / 2 / math.tan(math.rad(FOV / 2)) + size.Z / 2
	camera.CFrame = CFrame.lookAt(box.Position + ANGLE * distance, box.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = holder
	return view
end

-- Un familier ou l'emblème d'une aura (voir Dessins/Familiers)
function Icone.item(key: string, lite: boolean?): any
	local pate = Pate.new(key, lite)
	Familiers[key](pate)
	return pate
end

-- name : une case de la planche, « toy:famille:rareté » pour un jouet, ou « item:clé » pour un familier ou une aura.
-- hidden : silhouette de ce qui n'est pas encore trouvé
function Icone.fill(holder: GuiObject, name: string, hidden: boolean?)
	local family, rarity = string.match(name, "^toy:(%d+):(%d+)$")
	local key = string.match(name, "^item:(%w+)$")
	if family and rarity then
		local toy = ModeleJouet.build(tonumber(family) :: number, tonumber(rarity) :: number, false, true)
		ModeleJouet.pose(toy, CFrame.identity, 1)
		show(holder, toy.model)
	elseif key then
		local model = Icone.item(key).model
		if hidden then
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					part.Color = Color3.fromRGB(60, 45, 80)
					part.Material = Enum.Material.SmoothPlastic
					part.Transparency = 0
				end
			end
		end
		local view = show(holder, model)
		if hidden then
			view.Ambient, view.LightColor = Color3.new(), Color3.new()
		end
	else
		drawing(holder, name)
	end
end

return Icone
