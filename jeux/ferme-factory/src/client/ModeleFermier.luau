-- Le fermier, construit sur chaque appareil, taillé dans le bois (voir direction-artistique.md) :
-- blocs à arête cassée, tête carrée au visage commun, chapeau de paille à pans, chemise à carreaux,
-- salopette, gants et grosses bottes.
-- Chaque pièce est rattachée à une articulation, que client/Fermiers anime. Debout, pieds à
-- l'origine, il regarde vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Conducteur = require(script.Parent.Conducteur)
local Textures = require(script.Parent.Textures)

local ModeleFermier = {}

local C = Palette.couleurs
local SHIRT = C.orange:Lerp(C.rouge, 0.35)

-- Pivot de chaque articulation, debout, et l'articulation qui la porte
ModeleFermier.joints = {
	{ name = "hips", parent = nil, at = Vector3.new(0, 1.9, 0) },
	{ name = "thighL", parent = "hips", at = Vector3.new(-0.48, 1.85, 0) },
	{ name = "shinL", parent = "thighL", at = Vector3.new(-0.48, 1.15, 0) },
	{ name = "footL", parent = "shinL", at = Vector3.new(-0.48, 0.55, 0.05) },
	{ name = "thighR", parent = "hips", at = Vector3.new(0.48, 1.85, 0) },
	{ name = "shinR", parent = "thighR", at = Vector3.new(0.48, 1.15, 0) },
	{ name = "footR", parent = "shinR", at = Vector3.new(0.48, 0.55, 0.05) },
	{ name = "torso", parent = "hips", at = Vector3.new(0, 2.05, 0) },
	{ name = "head", parent = "torso", at = Vector3.new(0, 3.8, 0) },
	{ name = "armL", parent = "torso", at = Vector3.new(-1.2, 3.45, 0) },
	{ name = "foreL", parent = "armL", at = Vector3.new(-1.32, 2.6, 0) },
	{ name = "armR", parent = "torso", at = Vector3.new(1.2, 3.45, 0) },
	{ name = "foreR", parent = "armR", at = Vector3.new(1.32, 2.6, 0) },
}
-- Creux de chaque main, depuis le pivot du coude
ModeleFermier.hand = Vector3.new(0, -0.9, -0.05)
-- Nom de ces articulations chez un personnage R15 : le livreur conduit comme les joueurs (voir Conducteur)
ModeleFermier.R15 = {
	hips = "Root",
	torso = "Waist",
	head = "Neck",
	armL = "LeftShoulder",
	foreL = "LeftElbow",
	thighL = "LeftHip",
	shinL = "LeftKnee",
	footL = "LeftAnkle",
	armR = "RightShoulder",
	foreR = "RightElbow",
	thighR = "RightHip",
	shinR = "RightKnee",
	footR = "RightAnkle",
}

-- Ses mesures de conducteur ; son repère est à ses pieds
function ModeleFermier.corps(): any
	local joints, at = {}, {}
	for _, joint in ModeleFermier.joints do
		at[joint.name] = joint.at
		local from = if joint.parent then joint.at - at[joint.parent] else joint.at
		joints[ModeleFermier.R15[joint.name]] = { from = CFrame.new(from), to = CFrame.identity }
	end
	local wrist = { from = CFrame.new(ModeleFermier.hand), to = CFrame.identity }
	joints.LeftWrist, joints.RightWrist = wrist, wrist
	local sole = CFrame.new(0, 0.55, 0.21) -- du milieu de la semelle à la cheville
	return Conducteur.mesurer(joints, CFrame.identity, { Left = sole, Right = sole }, 0.45)
end

function ModeleFermier.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = size.X * size.Y * size.Z > 0.3
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Les employés partagent ce personnage, en d'autres couleurs
ModeleFermier.styles = {
	farmer = { shirt = SHIRT, band = C.rouge, scarf = C.feuille, moustache = true },
	keeper = { shirt = C.bleu, band = C.turquoise, scarf = C.jaune, moustache = false },
	porter = { shirt = C.feuille, band = C.cuir, scarf = C.rouge, moustache = true },
	artisan = { shirt = C.creme, band = C.boisSombre, scarf = C.orange, moustache = true },
	baker = { shirt = C.rose, band = C.rouge, scarf = C.creme, moustache = false },
	courier = { shirt = C.turquoise, band = C.orange, scarf = C.creme, moustache = false, cap = true },
}

-- Construit le personnage. Renvoie le modèle et ses pièces, avec l'articulation de chacune.
function ModeleFermier.build(parent: Instance?, kind: string?): (Model, { { part: BasePart, joint: string, offset: CFrame } })
	local style = ModeleFermier.styles[kind or "farmer"]
	local model = Instance.new("Model")
	model.Name = "Fermier"
	local pieces = {}
	local pivots: { [string]: Vector3 } = {}
	for _, joint in ModeleFermier.joints do
		pivots[joint.name] = joint.at
	end
	local current = "hips"

	local function add(part: BasePart): BasePart
		table.insert(pieces, { part = part, joint = current, offset = CFrame.new(-pivots[current]) * part.CFrame })
		return part
	end
	-- Pavé à arête cassée. top : largeurs du haut par rapport au bas. Les tailles sont fixes : une
	-- forme est fabriquée par taille, au démarrage (voir Main).
	local function block(sx: number, sy: number, sz: number, cf: CFrame, color: Color3, edge: number, top: { number }?): BasePart
		local part = Formes.boite(Vector3.new(sx, sy, sz), { arete = edge, haut = top })
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = sx * sy * sz > 0.3
		part.CFrame = cf
		part.Color = color
		part.Parent = model
		return add(part)
	end
	-- Prisme ou cône à pans, debout
	local function cone(sides: number, top: number, diameter: number, height: number, cf: CFrame, color: Color3)
		local part = Formes.tronc(sides, top)
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Size = Vector3.new(diameter, height, diameter)
		part.CFrame = cf
		part.Color = color
		part.Parent = model
		add(part)
	end
	-- Calques des motifs : ils suivent la même articulation que leur pièce
	local function motif(layers: { BasePart })
		for _, layer in layers do
			add(layer)
		end
	end
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z)
	end

	------------------------------------------------------------------------------------------------
	-- Jambes courtes : jean surpiqué, gros ourlet, grosses bottes à semelle épaisse.
	-- La cuisse est créée en premier : la bulle de client/Fermiers s'accroche à la première pièce.
	for _, side in { -1, 1 } do
		local name = if side < 0 then "L" else "R"
		local x = side * 0.5
		local outer = if side < 0 then Enum.NormalId.Left else Enum.NormalId.Right
		local faces = { Enum.NormalId.Front, Enum.NormalId.Back, outer }
		current = "thigh" .. name
		motif(Textures.denim(block(0.9, 0.76, 0.9, at(x, 1.55, 0.02), C.jean, 0.07), 0.07, faces))
		if side > 0 then
			motif(Textures.patch(block(0.5, 0.46, 0.06, at(x, 1.55, -0.45), C.orange, 0.02), 0.02))
		end

		current = "shin" .. name
		motif(Textures.denim(block(0.86, 0.54, 0.86, at(x, 1.02, 0.02), C.jean, 0.07), 0.07, faces))
		block(0.98, 0.26, 0.98, at(x, 0.9, 0.02), C.jeanClair, 0.05)
		-- Botte : tige, puis semelle et gros bout, qui plient à la cheville
		block(0.86, 0.5, 0.8, at(x, 0.72, 0.05), C.cuir, 0.08)
		current = "foot" .. name
		block(0.94, 0.22, 1.34, at(x, 0.11, -0.16), C.boisSombre, 0.05)
		block(0.9, 0.5, 1.26, at(x, 0.42, -0.16), C.cuir, 0.1, { 1, 0.86 })
	end

	------------------------------------------------------------------------------------------------
	-- Bassin : le bas de la salopette
	current = "hips"
	block(1.96, 0.5, 1.12, at(0, 2.14, 0.02), C.jean, 0.08)

	------------------------------------------------------------------------------------------------
	-- Buste : chemise à carreaux, plastron à poche, bretelles, boutons jaunes et foulard vert
	current = "torso"
	motif(Textures.plaid(block(1.94, 1.5, 1.08, at(0, 2.98, 0.02), style.shirt, 0.1), 0.1))
	motif(Textures.bib(block(1.24, 1.02, 0.14, at(0, 2.7, -0.55), C.jean, 0.05), 0.05))
	block(0.66, 0.44, 0.06, at(0, 2.6, -0.64), C.jeanClair:Lerp(C.jean, 0.5), 0.02)
	block(1.24, 0.7, 0.14, at(0, 2.54, 0.58), C.jean, 0.05)
	for _, side in { -1, 1 } do
		block(0.28, 0.66, 0.12, at(side * 0.5, 3.44, -0.54), C.jean, 0.04)
		block(0.28, 0.12, 1.2, at(side * 0.5, 3.75, 0.02), C.jean, 0.04)
		block(0.28, 1.2, 0.12, at(side * 0.5, 3.18, 0.58), C.jean, 0.04)
		block(0.26, 0.26, 0.1, at(side * 0.5, 3.1, -0.63), C.jaune, 0.05)
	end
	block(1.16, 0.26, 0.96, at(0, 3.8, 0), style.scarf, 0.08)
	block(0.36, 0.34, 0.16, at(0, 3.66, -0.55), style.scarf, 0.06)

	------------------------------------------------------------------------------------------------
	-- Bras : manche à carreaux retroussée, avant-bras nu, gros gants
	for _, side in { -1, 1 } do
		local name = if side < 0 then "L" else "R"
		local x = side * 1.32
		local outer = if side < 0 then Enum.NormalId.Left else Enum.NormalId.Right
		current = "arm" .. name
		motif(Textures.plaid(block(0.7, 1.16, 0.78, at(x, 3.13, 0), style.shirt, 0.08), 0.08, { Enum.NormalId.Front, Enum.NormalId.Back, outer }))

		current = "fore" .. name
		block(0.76, 0.24, 0.84, at(x, 2.56, 0), C.creme, 0.05)
		block(0.58, 0.6, 0.64, at(x, 2.23, 0), C.peau, 0.07)
		-- Gant plein et son pouce
		block(0.66, 0.6, 0.74, at(x, 1.74, -0.02), C.boisClair, 0.1)
		block(0.22, 0.36, 0.26, at(x - side * 0.34, 1.86, -0.24), C.boisClair, 0.05)
	end

	------------------------------------------------------------------------------------------------
	-- Grosse tête carrée : le visage commun, avec sa moustache, puis les cheveux
	current = "head"
	local head = at(0, 4.7, 0)
	Visage.humain(function(part: BasePart)
		part.Parent = model
		add(part)
	end, head, { moustache = style.moustache })
	for _, side in { -1, 1 } do
		block(0.18, 0.96, 1.02, head * at(side * 0.91, 0.4, 0.38), C.cheveux, 0.05)
		block(0.16, 0.5, 0.66, head * at(side * 0.9, 0.62, -0.42), C.cheveux, 0.05)
	end
	block(1.86, 1.36, 0.36, head * at(0, 0.25, 0.78), C.cheveux, 0.1)
	-- Mèches sur le front : place, largeur, inclinaison
	for i, lock in { { -0.66, 0.5, 0.15 }, { -0.2, 0.56, -0.1 }, { 0.28, 0.5, 0.12 }, { 0.7, 0.42, -0.18 } } do
		block(lock[2], 0.36, 0.24, head * at(lock[1], 0.74, -0.78) * CFrame.Angles(0, 0, lock[3]), Palette.clair(C.cheveux, (i % 2) * 0.08), 0.06)
	end

	if style.cap then
		-- Casquette de livreur, à visière et à écusson : un chapeau de paille ne tiendrait pas dans une cabine
		local cap = head * at(0, 0.82, 0.08) * CFrame.Angles(math.rad(5), 0, 0)
		block(1.96, 0.28, 1.86, cap * at(0, 0.02, 0), style.band, 0.06)
		block(1.9, 0.38, 1.8, cap * at(0, 0.28, 0), style.shirt, 0.12, { 0.8, 0.8 })
		block(1.5, 0.12, 0.9, cap * at(0, -0.02, -1.2) * CFrame.Angles(math.rad(-10), 0, 0), style.band, 0.05, { 0.9, 0.9 })
		block(0.5, 0.44, 0.06, cap * at(0, 0.22, -0.9) * CFrame.Angles(math.rad(14), 0, 0), C.creme, 0.02)
		block(0.2, 0.26, 0.24, cap * at(0, 0.22, -0.86) * CFrame.Angles(math.rad(14), 0, 0), C.ble, 0.04, { 1.3, 1.3 })
		model.Parent = parent
		return model, pieces
	end
	-- Chapeau de paille à pans, posé en arrière pour laisser le visage à la lumière, et son épi
	local hat = head * at(0, 0.9, 0.14) * CFrame.Angles(math.rad(9), 0, 0)
	cone(10, 1.45, 3.44, 0.16, hat * at(0, 0.08, 0), C.paille)
	cone(10, 1, 3.44, 0.14, hat * at(0, 0.22, 0), C.paille)
	block(1.9, 0.9, 1.8, hat * at(0, 0.55, 0), C.paille, 0.14, { 0.8, 0.8 })
	block(1.96, 0.28, 1.86, hat * at(0, 0.34, 0), style.band, 0.06)
	for i = 0, 2 do
		block(0.26, 0.26, 0.24, hat * at(1.02 + i * 0.07, 0.6 + i * 0.22, -0.28) * CFrame.Angles(0, 0, -0.35), C.ble, 0.04, { 1.3, 1.3 })
	end

	model.Parent = parent
	return model, pieces
end

return ModeleFermier
