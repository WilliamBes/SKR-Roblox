-- Montre un jouet dans une fenêtre (ViewportFrame). hidden : silhouette noire d'un jouet pas encore trouvé.
local Cadrage = require(script.Parent.Cadrage)
local ModeleJouet = require(script.Parent.ModeleJouet)
local UI = require(script.Parent.Composants)

local Vitrine = {}

function Vitrine.show(parent: GuiObject, position: UDim2, size: UDim2, family: number, rarity: number, flat: boolean?, hidden: boolean?): ViewportFrame
	local view = UI.make("ViewportFrame", {
		Name = "Vitrine",
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 180, 205),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.6, -1, 1),
		ZIndex = 3,
		Parent = parent,
	})
	local pate = ModeleJouet.build(family, rarity, flat, hidden)
	ModeleJouet.pose(pate, CFrame.identity, 1)
	if hidden then
		view.Ambient = Color3.new()
		view.LightColor = Color3.new()
		for _, piece in pate.pieces do
			piece.part.Color = Color3.fromRGB(60, 45, 80)
			piece.part.Material = Enum.Material.SmoothPlastic
			piece.part.Transparency = 0
		end
	end
	pate.model.Parent = view
	local camera = Instance.new("Camera")
	Cadrage.fit(camera, pate.model, Vector3.new(-0.2, 0.16, -1), 30, 1.04)
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

return Vitrine
