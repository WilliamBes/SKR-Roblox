-- Caisse visible : carton, bois, métal ou or selon sa contenance, avec le logo de l'item entouré
-- de la couleur de sa rareté et le nombre d'objets dedans.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Icone = require(ReplicatedStorage.Shared.Icone)
local Bloc = require(script.Parent.Bloc)

local Caisse = {}

Caisse.SIZE = Vector3.new(2.3, 1.7, 1.9)

-- Du plus petit au plus gros compacteur. trim : arêtes et détails.
local STYLES = {
	{ upTo = 100, kind = "carton", color = Color3.fromRGB(226, 178, 118), trim = Color3.fromRGB(194, 144, 92), material = Enum.Material.SmoothPlastic },
	{ upTo = 250, kind = "bois", color = Color3.fromRGB(216, 164, 104), trim = Color3.fromRGB(176, 122, 72), material = Enum.Material.WoodPlanks },
	{ upTo = 500, kind = "metal", color = Color3.fromRGB(202, 212, 224), trim = Color3.fromRGB(140, 152, 170), material = Enum.Material.Metal },
	{ upTo = math.huge, kind = "or", color = Color3.fromRGB(255, 214, 80), trim = Color3.fromRGB(222, 160, 36), material = Enum.Material.Metal },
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

	local logo = Instance.new("Frame")
	logo.AnchorPoint = Vector2.new(0.5, 0)
	logo.Position = UDim2.fromScale(0.5, 0.08)
	logo.Size = UDim2.fromOffset(52, 52)
	logo.BackgroundColor3 = Color3.fromRGB(250, 240, 215)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = logo
	local border = Instance.new("UIStroke")
	border.Color = Bloc.rgb(Config.Rarities[crate.rarity].color)
	border.Thickness = 6
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Parent = logo
	Icone.draw(logo, Config.Items[crate.item].icon, { position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(46, 46), pixels = 46 })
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

-- Arêtes, couvercle et finitions propres à chaque matière, autour du corps
local function details(model: Instance, cf: CFrame, style: any, rarity: Color3)
	local size = Caisse.SIZE
	local half = size / 2
	local function piece(dimensions: Vector3, x: number, y: number, z: number, color: Color3, material: Enum.Material?)
		return Bloc.part(model, dimensions, cf * CFrame.new(x, y, z), color, material or style.material)
	end

	if style.kind == "carton" then
		-- Deux rabats, ruban qui retombe devant et derrière, plis du bas, poignées découpées
		for _, side in { -1, 1 } do
			piece(Vector3.new(half.X - 0.03, 0.09, size.Z + 0.08), side * (half.X / 2 + 0.02), half.Y + 0.04, 0, style.color)
			piece(Vector3.new(0.06, 0.1, size.Z + 0.1), side * half.X, half.Y + 0.04, 0, style.trim)
			piece(Vector3.new(size.X + 0.04, 0.09, 0.05), 0, -half.Y + 0.05, side * half.Z, style.trim)
			piece(Vector3.new(0.05, 0.09, size.Z), side * half.X, -half.Y + 0.05, 0, style.trim)
			piece(Vector3.new(0.05, 0.2, 0.62), side * (half.X + 0.01), half.Y - 0.3, 0, Color3.fromRGB(140, 104, 68))
			piece(Vector3.new(0.44, 0.24, 0.05), 0, half.Y - 0.08, side * (half.Z + 0.02), rarity)
		end
		piece(Vector3.new(0.44, 0.04, size.Z + 0.14), 0, half.Y + 0.11, 0, rarity)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				piece(Vector3.new(0.06, size.Y, 0.06), x * half.X, 0, z * half.Z, style.trim)
			end
		end
		return
	end

	-- Caisses rigides : cadre sur les douze arêtes, couvercle en lattes et clous ou rivets aux coins
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			piece(Vector3.new(0.2, size.Y + 0.1, 0.2), a * half.X, 0, b * half.Z, style.trim)
			piece(Vector3.new(size.X + 0.2, 0.18, 0.18), 0, a * half.Y, b * half.Z, style.trim)
			piece(Vector3.new(0.18, 0.18, size.Z), a * half.X, b * half.Y, 0, style.trim)
			for _, y in { -1, 1 } do
				Bloc.ball(model, 0.14, cf * CFrame.new(a * (half.X + 0.04), y * (half.Y - 0.2), b * (half.Z + 0.06)), Color3.fromRGB(240, 240, 235), Enum.Material.Metal)
			end
		end
	end
	for i = -1, 1 do
		piece(Vector3.new(size.X / 3 - 0.08, 0.1, size.Z - 0.1), i * size.X / 3, half.Y + 0.03, 0, style.color)
	end
	piece(Vector3.new(0.42, 0.05, size.Z + 0.16), 0, half.Y + 0.11, 0, rarity, Enum.Material.SmoothPlastic)
	if style.kind == "or" then
		for _, side in { -1, 1 } do
			Bloc.ball(model, 0.3, cf * CFrame.new(side * 0.6, half.Y + 0.12, 0), rarity, Enum.Material.Glass)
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
	details(model, cf, style, Bloc.rgb(Config.Rarities[crate.rarity].color))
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
