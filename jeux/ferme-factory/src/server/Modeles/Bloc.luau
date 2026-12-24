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

function Bloc.wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): WedgePart
	local part = Instance.new("WedgePart")
	setup(part, size, cf, color, material, parent)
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

-- Tronc de cône à pans plats, debout, cf au centre. diameter : le plus large des deux bouts.
-- top : diamètre du haut divisé par celui du bas (0 : pointe, plus de 1 : évasé)
function Bloc.taper(parent: Instance, height: number, diameter: number, top: number, cf: CFrame, color: Color3, material: Enum.Material?, sides: number?): BasePart
	local part = Formes.tronc(sides or sidesFor(diameter), top)
	setup(part, Vector3.new(diameter, height, diameter), cf, color, material, parent)
	return part
end

-- Boule à facettes
function Bloc.ball(parent: Instance, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	local part = Formes.facettes("boule")
	setup(part, Vector3.new(diameter, diameter, diameter), cf, color, material, parent)
	return part
end

-- Œuf lisse, debout, le gros bout en bas. size : largeur et hauteur
function Bloc.egg(parent: Instance, size: Vector2, cf: CFrame, color: Color3): BasePart
	local part = Formes.oeuf()
	setup(part, Vector3.new(size.X, size.Y, size.X), cf, color, nil, parent)
	return part
end

-- Épi de blé mûr, le même qu'au champ. cf à son pied ; scale : 1 pour la taille du champ
function Bloc.ear(parent: Instance, cf: CFrame, scale: number): BasePart
	local part = Formes.epi(C.ble, Palette.clair(C.ble, 0.2), Palette.clair(C.ble, 0.4))
	setup(part, part.Size * scale, cf * CFrame.new(0, Formes.EPI.Y / 2 * scale, 0), part.Color, nil, parent)
	return part
end

-- Forme irrégulière à facettes. kind : "caillou", "rocher", "feuillage" ou "colline" ; seed : variante
function Bloc.facets(parent: Instance, kind: string, size: Vector3, cf: CFrame, color: Color3, seed: number, material: Enum.Material?): BasePart
	local part = Formes.facettes(kind, seed)
	setup(part, size, cf, color, material, parent)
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

-- Mur en planches : le pavé size est découpé en planches de teintes voisines, un peu décalées.
-- flat : planches couchées, au lieu de debout
function Bloc.planks(parent: Instance, size: Vector3, cf: CFrame, color: Color3, flat: boolean?)
	local alongX = size.X >= size.Z
	local length = if flat then size.Y elseif alongX then size.X else size.Z
	local count = math.clamp(math.round(length / 1.4), 2, 12)
	local dark = Palette.sombre(color, 0.16)
	for i = 1, count do
		local at = ((i - 0.5) / count - 0.5) * length
		local bump = (i * 7 % 3) * 0.05
		local tint = color:Lerp(dark, (i * 5 % 4) / 3)
		local plank, offset
		if flat then
			plank = Vector3.new(if alongX then size.X else size.X + bump, size.Y / count, if alongX then size.Z + bump else size.Z)
			offset = CFrame.new(0, at, 0)
		elseif alongX then
			plank = Vector3.new(size.X / count, size.Y, size.Z + bump)
			offset = CFrame.new(at, 0, 0)
		else
			plank = Vector3.new(size.X + bump, size.Y, size.Z / count)
			offset = CFrame.new(0, 0, at)
		end
		Bloc.part(parent, plank, cf * offset, tint, WOOD)
	end
end

-- Toit à deux pentes, faîtage le long de X, posé sur cf (centre de sa base) : rangées de bardeaux
-- de deux teintes, qui se chevauchent, et planches de rive crème.
function Bloc.roof(parent: Instance, width: number, height: number, depth: number, cf: CFrame, color: Color3)
	local half = Vector3.new(width - 0.3, height, depth / 2)
	local under = Palette.sombre(color, 0.35)
	Bloc.wedge(parent, half, cf * CFrame.new(0, height / 2, -depth / 4), under)
	Bloc.wedge(parent, half, cf * CFrame.new(0, height / 2, depth / 4) * CFrame.Angles(0, math.pi, 0), under)
	local slope = math.atan2(height, depth / 2)
	local length = math.sqrt(height * height + depth * depth / 4)
	local rows = math.clamp(math.round(length / 1.5), 2, 6)
	local light = Palette.clair(color, 0.16)
	for _, turn in { 0, math.pi } do
		-- Repère de la pente : -Z vers le bas, Y vers le ciel
		local pane = cf * CFrame.Angles(0, turn, 0) * CFrame.new(0, height / 2, -depth / 4) * CFrame.Angles(-slope, 0, 0)
		for row = 1, rows do
			local z = ((row - 0.5) / rows - 0.5) * length
			local shingle = pane * CFrame.new(0, 0.16, z) * CFrame.Angles(0.07, 0, 0)
			Bloc.ghost(Bloc.part(parent, Vector3.new(width, 0.24, length / rows + 0.4), shingle, if row % 2 == 0 then color else light, WOOD)).CastShadow = true
		end
		for _, side in { -1, 1 } do
			Bloc.ghost(Bloc.part(parent, Vector3.new(0.35, 0.6, length + 0.3), pane * CFrame.new(side * (width / 2 + 0.1), 0.1, 0), C.creme, WOOD))
		end
	end
	Bloc.ghost(Bloc.part(parent, Vector3.new(width + 0.5, 0.45, 0.9), cf * CFrame.new(0, height + 0.25, 0), Palette.sombre(color, 0.15), WOOD))
end

-- Habillage d'un mur rectangulaire : soubassement en pierre, poteaux d'angle et poutre haute.
-- cf : au sol, au centre du bâtiment.
function Bloc.timber(parent: Instance, width: number, height: number, depth: number, cf: CFrame, wood: Color3)
	Bloc.part(parent, Vector3.new(width + 0.3, 1.2, depth + 0.3), cf * CFrame.new(0, 0.6, 0), C.pierre, Enum.Material.Slate)
	for _, x in { -width / 2, width / 2 } do
		for _, z in { -depth / 2, depth / 2 } do
			Bloc.part(parent, Vector3.new(0.7, height, 0.7), cf * CFrame.new(x, height / 2, z), wood, WOOD)
		end
		Bloc.part(parent, Vector3.new(0.45, 0.45, depth), cf * CFrame.new(x, height - 0.25, 0), wood, WOOD)
	end
	for _, z in { -depth / 2, depth / 2 } do
		Bloc.part(parent, Vector3.new(width, 0.45, 0.45), cf * CFrame.new(0, height - 0.25, z), wood, WOOD)
	end
end

-- Fenêtre avec cadre. cf : centre de la vitre, face avant vers -Z.
-- shutter : ajoute des volets de cette couleur et une jardinière (sur un mur plat seulement).
function Bloc.window(parent: Instance, cf: CFrame, shutter: Color3?)
	local glass = Bloc.part(parent, Vector3.new(2, 2, 0.3), cf, C.vitre, Enum.Material.Glass)
	glass.Reflectance = 0.15
	Bloc.ghost(Bloc.part(parent, Vector3.new(2, 0.18, 0.4), cf, C.creme, WOOD))
	Bloc.ghost(Bloc.part(parent, Vector3.new(0.18, 2, 0.4), cf, C.creme, WOOD))
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(2.5, 0.3, 0.5), cf * CFrame.new(0, side * 1.1, 0), C.creme, WOOD))
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.3, 2.4, 0.45), cf * CFrame.new(side * 1.1, 0, 0), C.creme, WOOD))
	end
	if not shutter then
		return
	end
	for _, side in { -1, 1 } do
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.75, 2.3, 0.25), cf * CFrame.new(side * 1.65, 0, -0.05), shutter, WOOD))
		Bloc.ghost(Bloc.part(parent, Vector3.new(0.75, 0.22, 0.1), cf * CFrame.new(side * 1.65, 0.6, -0.2), C.creme, WOOD))
	end
	Bloc.ghost(Bloc.part(parent, Vector3.new(2.6, 0.5, 0.7), cf * CFrame.new(0, -1.45, -0.2), C.bois, WOOD))
	for i = -2, 2 do
		Bloc.ghost(Bloc.ball(parent, 0.45, cf * CFrame.new(i * 0.5, -1.05, -0.25), if i % 2 == 0 then C.rose else C.jaune))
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
