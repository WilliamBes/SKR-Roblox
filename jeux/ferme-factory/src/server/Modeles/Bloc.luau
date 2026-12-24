-- Briques pour construire les modèles en code : pièces ancrées, dans le style de direction-artistique.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dessins = require(ReplicatedStorage.Shared.Dessins)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Icone = require(ReplicatedStorage.Shared.Icone)
local Lang = require(ReplicatedStorage.Shared.Lang)
local Moule = require(ReplicatedStorage.Shared.Moule)
local Palette = require(ReplicatedStorage.Shared.Palette)

local Bloc = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local SMOOTH = Enum.Material.SmoothPlastic

-- Ces matières assombrissent la couleur : on l'éclaircit d'autant pour retrouver celle de la palette
local BOOST = {
	[Enum.Material.Wood] = 1.08,
	[Enum.Material.Slate] = 1.1,
	[Enum.Material.Ground] = 1.7,
}

function Bloc.rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function setup(part: BasePart, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, parent: Instance)
	local boost = if material then BOOST[material] or 1 else 1
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	part.Color = if boost == 1 then color else Color3.new(math.min(1, color.R * boost), math.min(1, color.G * boost), math.min(1, color.B * boost))
	part.Material = material or SMOOTH
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

-- Pavé simple, aux arêtes vives : murs, sols, poutres, tout ce qui est grand ou de taille variable
function Bloc.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	setup(part, size, cf, color, material, parent)
	return part
end

-- Pavé à arête cassée : objets vus de près et de taille fixe (caisses, outils, personnages, animaux).
-- Une forme est fabriquée par taille : jamais pour une taille tirée au hasard.
function Bloc.box(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, options: Formes.BoiteOptions?): BasePart
	local part = Formes.boite(size, options)
	local evase = if part:IsA("MeshPart") then part.Size else size
	setup(part, evase, cf, color, material, parent)
	return part
end

-- Nombre de pans d'un objet rond : 6 pour un tuyau, 12 pour une cuve
local function sidesFor(diameter: number): number
	return if diameter < 0.8 then 6 elseif diameter < 3 then 8 else 12
end

-- Cylindre à pans plats, debout, cf au centre
function Bloc.cylinder(parent: Instance, height: number, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	local part = Formes.prisme(sidesFor(diameter))
	setup(part, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, parent)
	return part
end

-- Matière Roblox de chaque couche d'un moule
local MATIERES = {
	lisse = SMOOTH,
	bois = WOOD,
	pierre = Enum.Material.Slate,
	metal = Enum.Material.Metal,
	terre = Enum.Material.Ground,
	verre = Enum.Material.Glass,
	lumiere = Enum.Material.Neon,
	eau = Enum.Material.Glass,
	mur = SMOOTH,
	toit = SMOOTH,
}
-- Transparence et reflet des couches qu'on voit à travers
local CLAIRES = { verre = { 0.15, 0.15 }, eau = { 0.12, 0.1 } }
type MouleOptions = {
	solide: { string }?, -- matières qui arrêtent le joueur (enveloppe convexe) ; les autres se traversent
	ombre: boolean?, -- faux : aucune ombre portée
	echelle: number?,
	etire: Vector3?, -- étirement selon chaque axe de l'objet, à la place d'echelle
	fondre: { string }?, -- matières rangées avec « lisse » : une forme et une pièce de moins pour chacune
	teinte: { [string]: Color3 }?, -- couleur donnée à une matière moulée en blanc : la même forme sert à toutes les nuances
}

-- Objet détaillé fondu en une pièce par matière : make(m) le décrit volume par volume (voir shared/Moule), une seule fois
-- par key. cf : son origine. C'est la façon normale de faire un modèle riche : cent volumes coûtent une ou deux pièces.
function Bloc.moule(parent: Instance, key: string, cf: CFrame, make: (Moule.Moule) -> (), options: MouleOptions?): { [string]: BasePart }
	local o: MouleOptions = options or {}
	local scale = o.etire or Vector3.one * (o.echelle or 1)
	local resized = scale ~= Vector3.one
	local collisions: { [string]: Enum.CollisionFidelity } = {}
	local solides: { string } = o.solide or {}
	for _, matiere in solides do
		collisions[matiere] = Enum.CollisionFidelity.Hull
	end
	local parts: { [string]: BasePart } = {}
	for _, morceau in Formes.moule(key, make, collisions, o.fondre) do
		local part, matiere = morceau.part, morceau.matiere
		local centre = if resized then CFrame.new(morceau.centre.Position * scale) * morceau.centre.Rotation else morceau.centre
		part.Name = matiere
		part.Anchored = true
		if o.teinte and o.teinte[matiere] then
			part.Color = o.teinte[matiere]
		elseif part:IsA("MeshPart") then
			part.Color = Color3.new(1, 1, 1) -- les couleurs sont dans la forme
		end
		part.Material = MATIERES[matiere]
		if resized then
			part.Size *= scale
		end
		part.CFrame = cf * centre
		part.PivotOffset = centre:Inverse()
		local solid = collisions[matiere] ~= nil
		part.CanCollide = solid
		part.CanTouch = false
		part.CanQuery = solid
		local claire = CLAIRES[matiere]
		part.CastShadow = o.ombre ~= false and matiere ~= "lumiere" and not claire
		if claire then
			part.Transparency, part.Reflectance = claire[1], claire[2]
		end
		part.Parent = parent
		parts[matiere] = parts[matiere] or part
	end
	return parts
end

-- Obstacle ou sol invisible : arrête le joueur, les véhicules et les rayons, à la place d'un modèle moulé qu'on traverse.
-- material : ce qu'on entend en marchant dessus
function Bloc.mur(parent: Instance, size: Vector3, cf: CFrame, material: Enum.Material?): Part
	local part = Bloc.part(parent, size, cf, C.pierre, material)
	part.Name = "Mur"
	part.Transparency = 1
	part.CastShadow = false
	part.CanTouch = false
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

-- Un endroit que les appareils retrouvent par son étiquette : un point invisible (mare, ruches, miettes… : voir client/Faune)
function Bloc.repere(parent: Instance, tag: string, cf: CFrame)
	local part = Bloc.ghost(Bloc.part(parent, Vector3.one, cf, Color3.new(1, 1, 1)))
	part.Name = tag
	part.Transparency = 1
	part:AddTag(tag)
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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

-- Enseigne peinte : le texte de la clé key, en anglais, que le client réécrit dans la langue du joueur (voir client/Panneaux)
function Bloc.lettres(part: BasePart, key: string, face: Enum.NormalId, color: Color3?): TextLabel
	local label = Bloc.paint(part, Lang.en[key], face, color)
	label:SetAttribute("TextKey", key)
	label:AddTag("Lettres")
	return label
end

-- Texte flottant traduit par le client : il lit la clé dans les attributs (voir client/Panneaux)
function Bloc.sign(part: BasePart, key: string, height: number, icon: string?)
	part:SetAttribute("SignKey", key)
	part:SetAttribute("SignHeight", height)
	part:SetAttribute("SignIcon", icon or "")
	part:AddTag("Panneau")
end

-- Objets comptés sous un panneau, dessinés par le client : { icon, n, text, rarities }. Un n à 0 s'écrit en rouge.
-- rarities : quantité de chaque rareté, montrée au joueur qui s'approche.
function Bloc.signItems(part: BasePart, items: { { icon: string, n: number, text: string, rarities: { number }? } })
	local words = {}
	for _, item in items do
		local word = item.icon .. "|" .. (if item.n > 0 then "1" else "0") .. "|" .. item.text
		if item.rarities then
			word ..= "|" .. table.concat(item.rarities, ",")
		end
		table.insert(words, word)
	end
	part:SetAttribute("SignItems", table.concat(words, ";"))
end

-- Fumée d'une cheminée. cf : au-dessus de la mitre ; force : 1 pour une cheminée de maison
function Bloc.fumee(parent: Instance, cf: CFrame, force: number?)
	local k = force or 1
	local part = Bloc.ghost(Bloc.part(parent, Vector3.new(0.4, 0.4, 0.4), cf, C.pierre))
	part.Name = "Fumee"
	part.Transparency = 1
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Palette.clair(C.creme, 0.5))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7 * k), NumberSequenceKeypoint.new(1, 3.4 * k) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(4, 6)
	smoke.Rate = 2
	smoke.Speed = NumberRange.new(1.6, 2.4)
	smoke.SpreadAngle = Vector2.new(9, 9)
	smoke.Acceleration = Vector3.new(0.35, 0.2, 0)
	smoke.RotSpeed = NumberRange.new(-20, 20)
	smoke.Parent = part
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
