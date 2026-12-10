-- Caisse visible : carton, bois, métal ou or selon sa contenance, avec le logo de l'item entouré
-- de la couleur de sa rareté et le nombre d'objets dedans.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Bloc = require(script.Parent.Bloc)

local Caisse = {}

Caisse.SIZE = Vector3.new(2.3, 1.7, 1.9)

-- Du plus petit au plus gros compacteur
local STYLES = {
	{ upTo = 100, color = Color3.fromRGB(196, 150, 100), material = Enum.Material.Cardboard },
	{ upTo = 250, color = Color3.fromRGB(150, 102, 62), material = Enum.Material.WoodPlanks },
	{ upTo = 500, color = Color3.fromRGB(165, 175, 185), material = Enum.Material.Metal },
	{ upTo = math.huge, color = Color3.fromRGB(255, 195, 50), material = Enum.Material.Metal },
}

-- Ce qui oblige à reconstruire la caisse ; le nombre d'objets, lui, se change sur place
function Caisse.key(crate: any): string
	return crate.item .. "." .. crate.rarity .. "." .. crate.cap
end

local function face(part: BasePart, side: Enum.NormalId, crate: any)
	local gui = Instance.new("SurfaceGui")
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 1

	local logo = Instance.new("TextLabel")
	logo.AnchorPoint = Vector2.new(0.5, 0)
	logo.Position = UDim2.fromScale(0.5, 0.08)
	logo.Size = UDim2.fromOffset(52, 52)
	logo.BackgroundColor3 = Color3.fromRGB(250, 240, 215)
	logo.Text = Config.Items[crate.item].icon
	logo.TextScaled = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = logo
	local border = Instance.new("UIStroke")
	border.Color = Bloc.rgb(Config.Rarities[crate.rarity].color)
	border.Thickness = 6
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Parent = logo
	logo.Parent = gui

	local count = Instance.new("TextLabel")
	count.Name = "Compte"
	count.Position = UDim2.new(0, 0, 1, -28)
	count.Size = UDim2.new(1, 0, 0, 26)
	count.BackgroundTransparency = 1
	count.Font = Enum.Font.FredokaOne
	count.TextColor3 = Color3.new(1, 1, 1)
	count.TextStrokeTransparency = 0
	count.TextScaled = true
	count.Parent = gui

	gui.Parent = part
end

-- Met à jour le nombre d'objets affiché
function Caisse.update(model: Model, crate: any)
	for _, label in model:GetDescendants() do
		if label:IsA("TextLabel") and label.Name == "Compte" then
			label.Text = tostring(math.floor(crate.n))
		end
	end
end

-- cf : centre de la caisse
function Caisse.build(parent: Instance, crate: any, cf: CFrame): Model
	local model = Bloc.model(parent, "Caisse")
	local style = STYLES[#STYLES]
	for _, candidate in STYLES do
		if crate.cap <= candidate.upTo then
			style = candidate
			break
		end
	end
	local size = Caisse.SIZE
	local body = Bloc.part(model, size, cf, style.color, style.material)
	body.Name = "Corps"
	model.PrimaryPart = body
	-- Rabats et ruban du dessus
	Bloc.part(model, Vector3.new(size.X + 0.1, 0.15, size.Z + 0.1), cf * CFrame.new(0, size.Y / 2, 0), style.color:Lerp(Color3.new(0, 0, 0), 0.2), style.material)
	Bloc.part(model, Vector3.new(0.45, 0.08, size.Z + 0.15), cf * CFrame.new(0, size.Y / 2 + 0.1, 0), Bloc.rgb(Config.Rarities[crate.rarity].color))
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		face(body, side, crate)
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			Bloc.ghost(part)
			part.CastShadow = true
		end
	end
	Caisse.update(model, crate)
	return model
end

return Caisse
