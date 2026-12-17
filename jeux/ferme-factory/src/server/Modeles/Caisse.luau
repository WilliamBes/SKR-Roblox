-- Caisse visible : une cagette ouverte d'où dépasse la récolte. Bois clair, bois sombre, métal ou or selon
-- sa contenance, un bord de la couleur de sa rareté et une étiquette avec le dessin de l'article et le nombre.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cagette = require(ReplicatedStorage.Shared.Cagette)
local Config = require(ReplicatedStorage.Shared.Config)
local Icone = require(ReplicatedStorage.Shared.Icone)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Caisse = {}

-- Encombrement, récolte comprise : les caisses s'empilent et se rangent sur les étagères
Caisse.SIZE = Vector3.new(2.3, 1.7, 1.9)
Caisse.DETAILED = 6 -- caisses dessinées en détail dans un chargement

local C = Palette.couleurs
local RIM = 1.2 -- hauteur du bord ; la récolte dépasse au-dessus
local TAG = Vector2.new(1.5, 0.74)

-- Du plus petit au plus gros compacteur. slat : lattes ; post : montants.
local STYLES = {
	{ upTo = 100, slat = C.boisClair, post = C.bois, material = Enum.Material.Wood },
	{ upTo = 250, slat = C.bois, post = C.boisSombre, material = Enum.Material.Wood },
	{ upTo = 500, slat = C.acier, post = C.fer, material = Enum.Material.Metal },
	{ upTo = math.huge, slat = C.jaune, post = C.orange, material = Enum.Material.Metal },
}

local function styleOf(crate: any): any
	for _, style in STYLES do
		if crate.cap <= style.upTo then
			return style
		end
	end
	return STYLES[#STYLES]
end

-- Ce qui oblige à reconstruire la caisse ; le nombre d'objets, lui, se change sur place
function Caisse.key(crate: any): string
	return crate.item .. "." .. crate.rarity .. "." .. crate.cap
end

-- La récolte qui dépasse, pièce par pièce dans l'ordre où elle apparaît quand la caisse se remplit (voir
-- shared/Cagette). draw(model, at, i) dessine la i-ème ; at(x, y, z) : y compté depuis le lit. Tailles fixes.
type Fill = { bed: Color3, count: number, draw: (Instance, (number, number, number) -> CFrame, number) -> () }
local FILLS: { [string]: Fill } = {
	wheat = {
		bed = C.paille,
		count = 12,
		draw = function(model, at, i)
			local column, row = (i - 1) % 4, (i - 1) // 4
			local lean = CFrame.Angles(math.rad(row * 11 - 11), i * 1.3, 0)
			local tilt = CFrame.Angles(0, 0, math.rad(10.5 - column * 7))
			Bloc.ear(model, at(-0.69 + column * 0.46, -0.2, row * 0.5 - 0.5) * tilt * lean, 0.9)
		end,
	},
	egg = {
		bed = C.paille,
		count = 12,
		draw = function(model, at, i)
			local column, row = (i - 1) % 4, (i - 1) // 4
			local lean = CFrame.Angles(math.rad((i * 37 % 25) - 12), i * 2, math.rad((i * 53 % 25) - 12))
			Bloc.egg(model, Vector2.new(0.46, 0.6), at(-0.72 + column * 0.48, 0.19, row * 0.5 - 0.5) * lean, if i % 3 == 0 then Palette.clair(C.creme, 0.35) else C.creme)
		end,
	},
	flour = {
		bed = C.boisSombre,
		count = 4,
		draw = function(model, at, i)
			local x, z = ((i - 1) % 2) * 0.96 - 0.48, ((i - 1) // 2) * 0.76 - 0.38
			Bloc.box(model, Vector3.new(0.9, 0.5, 0.7), at(x, 0.16, z), C.creme, nil, { arete = 0.14 })
			Bloc.box(model, Vector3.new(0.2, 0.14, 0.74), at(x, 0.36, z), C.rouge, nil, { arete = 0.04 })
		end,
	},
	brioche = {
		bed = C.creme,
		count = 6,
		draw = function(model, at, i)
			local x, z = ((i - 1) % 3) * 0.64 - 0.64, ((i - 1) // 3) * 0.76 - 0.38
			Bloc.box(model, Vector3.new(0.6, 0.42, 0.7), at(x, 0.16, z), C.orange:Lerp(C.bois, 0.5), nil, { arete = 0.15 })
			Bloc.ball(model, 0.34, at(x, 0.4, z), C.orange:Lerp(C.paille, 0.45))
		end,
	},
}

-- L'étiquette : le dessin de l'article à gauche, le nombre à droite
local function label(tag: BasePart, side: Enum.NormalId, crate: any)
	local gui = Instance.new("SurfaceGui")
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 80
	gui.LightInfluence = 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Icone.draw(gui, Config.Items[crate.item].icon, { position = UDim2.new(0, 30, 0.5, 0), size = UDim2.fromOffset(48, 48), pixels = 48 })
	local count = Instance.new("TextLabel")
	count.Name = "Compte"
	count.Position = UDim2.new(0, 58, 0.5, -21)
	count.Size = UDim2.new(1, -64, 0, 42)
	count.BackgroundTransparency = 1
	count.Font = Enum.Font.FredokaOne
	count.TextColor3 = C.encre
	count.TextScaled = true
	count.Parent = gui
	gui.Parent = tag
end

-- Met à jour le nombre affiché et la récolte visible
function Caisse.update(model: Model, crate: any)
	Cagette.fill(model, crate.n, crate.cap)
end

-- La même en quelques pavés, pour les gros chargements : ni étiquette ni récolte détaillée
function Caisse.light(parent: Instance, crate: any, cf: CFrame): Model
	local model = Bloc.model(parent, "Caisse")
	local style = styleOf(crate)
	local size = Caisse.SIZE
	local function box(width: number, height: number, depth: number, y: number, color: Color3, material: Enum.Material?): BasePart
		local part = Bloc.ghost(Bloc.box(model, Vector3.new(width, height, depth), cf * CFrame.new(0, y - size.Y / 2, 0), color, material, { arete = 0.04 }))
		part.CastShadow = true
		return part
	end
	model.PrimaryPart = box(size.X - 0.2, RIM - 0.08, size.Z - 0.2, RIM / 2 - 0.02, Palette.sombre(style.post, 0.35))
	for i = 0, 2 do
		box(size.X - 0.08, 0.33, size.Z - 0.08, 0.18 + i * 0.39, if i == 1 then Palette.clair(style.slat, 0.15) else style.slat, style.material)
	end
	box(size.X + 0.06, 0.12, size.Z + 0.06, RIM + 0.04, Bloc.rgb(Config.Rarities[crate.rarity].color))
	box(size.X - 0.3, 0.3, size.Z - 0.3, RIM + 0.1, FILLS[crate.item].bed)
	return model
end

-- cf : centre de la caisse
function Caisse.build(parent: Instance, crate: any, cf: CFrame): Model
	local model = Bloc.model(parent, "Caisse")
	local style = styleOf(crate)
	local size = Caisse.SIZE
	local half = size / 2
	local rarity = Bloc.rgb(Config.Rarities[crate.rarity].color)
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y - half.Y, z)
	end
	local function box(dimensions: Vector3, where: CFrame, color: Color3, material: Enum.Material?)
		local part = Bloc.box(model, dimensions, where, color, material, { arete = 0.04 })
		if part.Material == Enum.Material.Metal then
			part.Reflectance = 0.08
		end
	end

	-- Cœur sombre, visible entre les lattes ; son pivot est le centre de la caisse
	local body = Bloc.part(model, Vector3.new(size.X - 0.2, RIM - 0.08, size.Z - 0.2), at(0, RIM / 2 - 0.02, 0), Palette.sombre(style.post, 0.35))
	body.Name = "Corps"
	body.PivotOffset = body.CFrame:ToObjectSpace(cf)
	model.PrimaryPart = body
	for i = 0, 2 do
		local color = if i == 1 then Palette.clair(style.slat, 0.15) else style.slat
		box(Vector3.new(size.X - 0.08, 0.33, size.Z - 0.08), at(0, 0.18 + i * 0.39, 0), color, style.material)
	end
	for _, side in { -1, 1 } do
		for _, z in { -1, 1 } do
			box(Vector3.new(0.2, RIM, 0.2), at(side * (half.X - 0.08), RIM / 2, z * (half.Z - 0.08)), style.post, style.material)
		end
		box(Vector3.new(size.X + 0.06, 0.12, 0.18), at(0, RIM + 0.04, side * (half.Z - 0.06)), rarity)
		box(Vector3.new(0.18, 0.12, size.Z - 0.2), at(side * (half.X - 0.06), RIM + 0.04, 0), rarity)
	end

	local fill = FILLS[crate.item]
	Bloc.part(model, Vector3.new(size.X - 0.3, 0.1, size.Z - 0.3), at(0, RIM - 0.06, 0), fill.bed)
	local function onBed(x: number, y: number, z: number): CFrame
		return at(x, RIM - 0.01 + y, z)
	end
	model:SetAttribute("Pieces", fill.count)
	for i = 1, fill.count do
		local before = #model:GetChildren()
		fill.draw(model, onBed, i)
		for k, piece in model:GetChildren() do
			if k > before then
				piece:SetAttribute("Rang", i)
			end
		end
	end

	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
		local normal = Vector3.FromNormalId(side)
		local across = normal.X ~= 0
		local dimensions = if across then Vector3.new(0.08, TAG.Y, TAG.X - 0.1) else Vector3.new(TAG.X, TAG.Y, 0.08)
		label(Bloc.part(model, dimensions, at(normal.X * half.X, 0.6, normal.Z * half.Z), C.creme), side, crate)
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

-- La i-ème caisse d'un chargement : les premières en détail, les suivantes plus simples. Un camion plein en
-- porte des dizaines.
function Caisse.loaded(parent: Instance, crate: any, cf: CFrame, i: number): Model
	if i <= Caisse.DETAILED then
		return Caisse.build(parent, crate, cf)
	end
	return Caisse.light(parent, crate, cf)
end

return Caisse
