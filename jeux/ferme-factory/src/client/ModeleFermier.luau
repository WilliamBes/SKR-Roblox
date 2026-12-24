-- Un personnage qui marche (employé, villageois), construit sur chaque appareil : une pièce par articulation, dessinée par sa tenue
-- (voir Tenues) et animée par Poses. Debout, pieds à l'origine, il regarde vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)
local Conducteur = require(script.Parent.Conducteur)
local Tenues = require(script.Parent.Tenues)

local ModeleFermier = {}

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

export type Piece = { part: BasePart, joint: string, offset: CFrame }

-- Leurs grains se verraient à peine sur un personnage : tout est lisse, donc une seule pièce par articulation
local TOUT = { "bois", "metal", "pierre", "terre" }
-- Trop petits pour que leur ombre compte
local SANS_OMBRE = { foreL = true, foreR = true, footL = true, footR = true }

-- Construit le personnage qui porte cette tenue (voir Tenues). Renvoie le modèle et ses pièces, avec l'articulation de chacune.
function ModeleFermier.build(parent: Instance?, name: string): (Model, { Piece })
	local tenue = Tenues.employes[name] or Tenues.villageois[name] or Tenues.employes.farmer
	local model = Instance.new("Model")
	model.Name = "Fermier"
	local pivots: { [string]: Vector3 } = {}
	for _, joint in ModeleFermier.joints do
		pivots[joint.name] = joint.at
	end
	local scale = tenue.size or 1
	local pieces: { Piece } = {}
	for _, joint in ModeleFermier.joints do
		local dessin = Tenues.dessins[joint.name]
		local source = dessin.from or joint.name
		local draw = Tenues.dessins[source].draw :: any
		local origin = CFrame.new(-pivots[source])
		if dessin.turned then
			origin = CFrame.Angles(0, math.pi, 0) * origin
		end
		local morceaux = Formes.moule("personne:" .. Tenues.cle(source, tenue), function(m)
			draw(m.lisse, tenue)
		end, nil, TOUT)
		for _, morceau in morceaux do
			local part = morceau.part
			part.Name = joint.name
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = not SANS_OMBRE[joint.name]
			if part:IsA("MeshPart") then
				part.Color = Color3.new(1, 1, 1) -- les couleurs sont dans la forme
			end
			part.Size *= scale
			local offset = origin * morceau.centre
			offset = CFrame.new(offset.Position * scale) * offset.Rotation
			part.CFrame = CFrame.new(joint.at * scale) * offset
			part.Parent = model
			table.insert(pieces, { part = part, joint = joint.name, offset = offset })
		end
	end
	model.Parent = parent
	return model, pieces
end

return ModeleFermier
