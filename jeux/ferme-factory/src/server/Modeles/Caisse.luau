-- Caisse visible : carton, bois, métal ou or selon sa contenance, avec le logo de l'item entouré
-- de la couleur de sa rareté et le nombre d'objets dedans.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Icone = require(ReplicatedStorage.Shared.Icone)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Caisse = {}

Caisse.SIZE = Vector3.new(2.3, 1.7, 1.9)

local C = Palette.couleurs

-- Du plus petit au plus gros compacteur. trim : arêtes et détails.
local STYLES = {
	{ upTo = 100, kind = "carton", color = C.paille:Lerp(C.bois, 0.3), trim = C.bois, material = Enum.Material.SmoothPlastic },
	{ upTo = 250, kind = "bois", color = C.boisClair, trim = C.bois, material = Enum.Material.Wood },
	{ upTo = 500, kind = "metal", color = C.acier, trim = C.fer, material = Enum.Material.Metal },
	{ upTo = math.huge, kind = "or", color = C.jaune, trim = C.orange, material = Enum.Material.Metal },
}

-- Ce qui oblige à reconstruire la caisse ; le nombre d'objets, lui, se change sur place
function Caisse.key(crate: any): string
	return crate.item .. "." .. crate.rarity .. "." .. crate.cap
end

-- Joints entre les planches et veines, dessinés derrière le logo : des lattes sans pièce en plus
local function seams(gui: SurfaceGui, color: Color3)
	local function line(x: number, y: number, width: number, height: number, transparency: number)
		local frame = Instance.new("Frame")
		frame.BorderSizePixel = 0
		frame.Position = UDim2.fromScale(x, y)
		frame.Size = UDim2.new(width, 0, 0, height)
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = transparency
		frame.ZIndex = 0
		frame.Parent = gui
	end
	for _, y in { 0.34, 0.66 } do
		line(0, y, 1, 3, 0.15)
	end
	for _, at in { { 0.1, 0.2 }, { 0.72, 0.46 }, { 0.14, 0.55 }, { 0.68, 0.82 } } do
		line(at[1], at[2], 0.18, 2, 0.4)
	end
end

local function face(part: BasePart, side: Enum.NormalId, crate: any, style: any)
	local gui = Instance.new("SurfaceGui")
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 1
	if style.kind ~= "carton" then
		seams(gui, Palette.sombre(style.trim, 0.3))
	end

	local logo = Instance.new("Frame")
	logo.AnchorPoint = Vector2.new(0.5, 0)
	logo.Position = UDim2.fromScale(0.5, 0.08)
	logo.Size = UDim2.fromOffset(52, 52)
	logo.BackgroundColor3 = C.creme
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
	count.TextStrokeColor3 = C.encre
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

-- Arêtes, couvercle et finitions propres à chaque matière, autour du corps.
-- Toutes les tailles sont fixes : Bloc.box fabrique une forme par taille.
local function details(model: Instance, cf: CFrame, style: any, rarity: Color3)
	local size = Caisse.SIZE
	local half = size / 2
	local function box(dimensions: Vector3, x: number, y: number, z: number, color: Color3, material: Enum.Material?)
		local part = Bloc.box(model, dimensions, cf * CFrame.new(x, y, z), color, material or style.material)
		if part.Material == Enum.Material.Metal then
			part.Reflectance = 0.08
		end
	end
	local function piece(dimensions: Vector3, x: number, y: number, z: number, color: Color3, material: Enum.Material?)
		Bloc.part(model, dimensions, cf * CFrame.new(x, y, z), color, material or style.material)
	end

	if style.kind == "carton" then
		-- Deux rabats, ruban qui retombe devant et derrière, plis du bas et des angles
		for _, side in { -1, 1 } do
			box(Vector3.new(half.X - 0.05, 0.12, size.Z + 0.1), side * (half.X / 2 + 0.02), half.Y + 0.05, 0, Palette.clair(style.color, 0.12))
			piece(Vector3.new(size.X + 0.04, 0.1, 0.06), 0, -half.Y + 0.05, side * half.Z, style.trim)
			piece(Vector3.new(0.06, 0.1, size.Z), side * half.X, -half.Y + 0.05, 0, style.trim)
			box(Vector3.new(0.46, 0.24, 0.08), 0, half.Y - 0.06, side * (half.Z + 0.02), rarity)
		end
		box(Vector3.new(0.46, 0.06, size.Z + 0.16), 0, half.Y + 0.13, 0, rarity)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				box(Vector3.new(0.12, size.Y, 0.12), x * half.X, 0, z * half.Z, style.trim)
			end
		end
		return
	end

	-- Caisses rigides : cadre sur les douze arêtes, couvercle en lattes, poignées et clous aux coins
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			box(Vector3.new(0.24, size.Y + 0.1, 0.24), a * half.X, 0, b * half.Z, style.trim)
			box(Vector3.new(size.X + 0.2, 0.2, 0.2), 0, a * half.Y, b * half.Z, style.trim)
			box(Vector3.new(0.2, 0.2, size.Z), a * half.X, b * half.Y, 0, style.trim)
			-- Clou du haut, devant ou derrière
			piece(Vector3.new(0.12, 0.12, 0.08), a * half.X, half.Y - 0.22, b * (half.Z + 0.13), C.creme, Enum.Material.Metal)
		end
		-- Poignée de côté, sur deux tasseaux, au-dessus du logo
		box(Vector3.new(0.14, 0.18, 0.9), a * (half.X + 0.18), half.Y - 0.06, 0, C.boisSombre, Enum.Material.Wood)
		for _, z in { -0.34, 0.34 } do
			piece(Vector3.new(0.16, 0.12, 0.14), a * (half.X + 0.08), half.Y - 0.06, z, C.fer, Enum.Material.Metal)
		end
	end
	local light = Palette.clair(style.color, 0.18)
	for i = -1, 1 do
		box(Vector3.new(size.X / 3 - 0.08, 0.12, size.Z - 0.1), i * size.X / 3, half.Y + 0.03, 0, if i == 0 then style.color else light)
	end
	box(Vector3.new(0.42, 0.08, size.Z + 0.18), 0, half.Y + 0.11, 0, rarity, Enum.Material.SmoothPlastic)
	if style.kind == "or" then
		for _, side in { -1, 1 } do
			local gem = Bloc.box(model, Vector3.new(0.26, 0.2, 0.26), cf * CFrame.new(side * 0.68, half.Y + 0.14, 0) * CFrame.Angles(0, math.rad(45), 0), rarity, Enum.Material.Glass)
			gem.Reflectance = 0.15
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
		face(body, side, crate, style)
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

-- Tient à jour la pile de caisses posée sur une zone : list, les caisses à montrer (max au plus) ;
-- shown, ce qui est déjà construit
function Caisse.pile(parent: Instance, shown: { [number]: { key: string, model: Model } }, list: { any }, pad: BasePart, max: number)
	for i = 1, max do
		local crate = list[i]
		local current = shown[i]
		if current and (not crate or Caisse.key(crate) ~= current.key) then
			current.model:Destroy()
			shown[i] = nil
			current = nil
		end
		if crate and current then
			Caisse.update(current.model, crate)
		elseif crate then
			local column, row = (i - 1) % 3, (i - 1) // 3
			local cf = pad.CFrame * CFrame.new((column - 1) * 2.7, Caisse.SIZE.Y / 2 + 0.1, row * 2.3 - 1.1)
			shown[i] = { key = Caisse.key(crate), model = Caisse.build(parent, crate, cf) }
		end
	end
end

return Caisse
