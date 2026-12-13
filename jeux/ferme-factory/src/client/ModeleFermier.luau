-- Le fermier, construit sur chaque appareil, façon dessin animé (voir direction-artistique.md) :
-- grosse tête, grands yeux, chapeau de paille, chemise à carreaux, salopette, gants et grosses bottes.
-- Chaque pièce est rattachée à une articulation, que client/Fermiers anime. Debout, pieds à
-- l'origine, il regarde vers -Z.
local Textures = require(script.Parent.Textures)

local ModeleFermier = {}

local SKIN = Color3.fromRGB(255, 204, 156)
local SKIN_SHADE = Color3.fromRGB(245, 168, 122)
local BLUSH = Color3.fromRGB(255, 112, 120)
local HAIR = Color3.fromRGB(176, 88, 36)
local SHIRT = Color3.fromRGB(240, 62, 58)
local SHIRT_DARK = Color3.fromRGB(194, 30, 52)
local DENIM = Color3.fromRGB(40, 128, 240)
local DENIM_DARK = Color3.fromRGB(26, 88, 188)
local DENIM_LIGHT = Color3.fromRGB(120, 196, 255)
local LEATHER = Color3.fromRGB(196, 104, 40)
local LEATHER_DARK = Color3.fromRGB(124, 58, 30)
local GLOVE = Color3.fromRGB(255, 176, 44)
local GOLD = Color3.fromRGB(255, 208, 50)
local STRAW = Color3.fromRGB(255, 204, 40)
local STRAW_LIGHT = Color3.fromRGB(255, 232, 108)
local STRAW_DARK = Color3.fromRGB(226, 150, 20)
local WHITE = Color3.fromRGB(255, 255, 255)
local CREAM = Color3.fromRGB(255, 244, 214)
local IRIS = Color3.fromRGB(46, 150, 90)
local EYE = Color3.fromRGB(48, 26, 52)
local KERCHIEF = Color3.fromRGB(86, 200, 64)
local OUTLINE = Color3.fromRGB(48, 26, 52)

-- Pivot de chaque articulation, debout, et l'articulation qui la porte
ModeleFermier.joints = {
	{ name = "hips", parent = nil, at = Vector3.new(0, 1.9, 0) },
	{ name = "thighL", parent = "hips", at = Vector3.new(-0.48, 1.85, 0) },
	{ name = "shinL", parent = "thighL", at = Vector3.new(-0.48, 1.15, 0) },
	{ name = "thighR", parent = "hips", at = Vector3.new(0.48, 1.85, 0) },
	{ name = "shinR", parent = "thighR", at = Vector3.new(0.48, 1.15, 0) },
	{ name = "torso", parent = "hips", at = Vector3.new(0, 2.05, 0) },
	{ name = "head", parent = "torso", at = Vector3.new(0, 3.55, 0) },
	{ name = "armL", parent = "torso", at = Vector3.new(-1.18, 3.25, 0) },
	{ name = "foreL", parent = "armL", at = Vector3.new(-1.3, 2.5, 0) },
	{ name = "armR", parent = "torso", at = Vector3.new(1.18, 3.25, 0) },
	{ name = "foreR", parent = "armR", at = Vector3.new(1.3, 2.5, 0) },
}
-- Creux de chaque main, depuis le pivot du coude
ModeleFermier.hand = Vector3.new(0, -0.9, -0.05)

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

-- Construit le personnage. Renvoie le modèle et ses pièces, avec l'articulation de chacune.
function ModeleFermier.build(parent: Instance?): (Model, { { part: BasePart, joint: string, offset: CFrame } })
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
	local function block(sx: number, sy: number, sz: number, cf: CFrame, color: Color3): BasePart
		return add(ModeleFermier.part(model, Vector3.new(sx, sy, sz), cf, color))
	end
	-- Forme ronde étirée
	local function oval(sx: number, sy: number, sz: number, cf: CFrame, color: Color3): BasePart
		local part = block(sx, sy, sz, cf, color)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return part
	end
	-- Cylindre debout
	local function tube(height: number, diameter: number, cf: CFrame, color: Color3): BasePart
		local part = ModeleFermier.part(model, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color)
		part.Shape = Enum.PartType.Cylinder
		return add(part)
	end
	-- Pavé aux quatre arêtes verticales arrondies. Renvoie ses deux blocs, où dessiner les motifs.
	local function soft(sx: number, sy: number, sz: number, radius: number, cf: CFrame, color: Color3): (BasePart, BasePart)
		local faces = block(sx - radius * 2, sy, sz, cf, color)
		local flanks = block(sx, sy, sz - radius * 2, cf, color)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				tube(sy, radius * 2, cf * CFrame.new(x * (sx / 2 - radius), 0, z * (sz / 2 - radius)), color)
			end
		end
		return faces, flanks
	end
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z)
	end

	------------------------------------------------------------------------------------------------
	-- Jambes courtes : jean, gros ourlet, bottes rondes à semelle épaisse
	for _, side in { -1, 1 } do
		local name = if side < 0 then "L" else "R"
		local x = side * 0.48
		current = "thigh" .. name
		local thigh, flank = soft(0.82, 0.74, 0.84, 0.22, at(x, 1.5, 0), DENIM)
		Textures.denim(thigh, { Enum.NormalId.Front, Enum.NormalId.Back })
		Textures.denim(flank, { Enum.NormalId.Left, Enum.NormalId.Right })
		oval(0.8, 0.46, 0.82, at(x, 1.15, 0), DENIM)

		current = "shin" .. name
		local shin = soft(0.8, 0.46, 0.82, 0.22, at(x, 0.93, 0), DENIM)
		Textures.denim(shin, { Enum.NormalId.Front, Enum.NormalId.Back })
		if side > 0 then
			local patch = block(0.46, 0.44, 0.06, at(x, 1.08, -0.43) * CFrame.Angles(0, 0, 0.1), GOLD)
			Textures.patch(patch, Enum.NormalId.Front)
		end
		tube(0.2, 0.98, at(x, 0.68, 0), DENIM_LIGHT)
		-- Botte : tige, gros bout rond, semelle et lacets
		tube(0.34, 0.86, at(x, 0.52, 0.02), LEATHER)
		tube(0.1, 0.94, at(x, 0.66, 0.02), LEATHER_DARK)
		oval(0.98, 0.72, 1.36, at(x, 0.34, -0.24), LEATHER)
		oval(0.6, 0.24, 0.42, at(x, 0.54, -0.6) * CFrame.Angles(0.4, 0, 0), GOLD)
		block(0.86, 0.16, 1.02, at(x, 0.09, -0.24), LEATHER_DARK)
		for _, z in { -0.75, 0.27 } do
			tube(0.16, 0.86, at(x, 0.09, z), LEATHER_DARK)
		end
		for i = 0, 1 do
			for _, turn in { -0.4, 0.4 } do
				block(0.34, 0.06, 0.07, at(x, 0.66 - i * 0.04, -0.47 - i * 0.12) * CFrame.Angles(0.45, 0, turn), CREAM)
			end
		end
	end

	------------------------------------------------------------------------------------------------
	-- Bassin : jean, ceinture et grosse boucle dorée
	current = "hips"
	local pelvis = soft(1.84, 0.46, 1.24, 0.32, at(0, 1.98, 0), DENIM)
	Textures.denim(pelvis, { Enum.NormalId.Back })
	soft(1.9, 0.24, 1.3, 0.33, at(0, 2.27, 0), LEATHER_DARK)
	oval(0.54, 0.4, 0.14, at(0, 2.27, -0.66), GOLD)
	oval(0.28, 0.2, 0.08, at(0, 2.27, -0.73), LEATHER)
	-- Sacoche à la hanche, avec un chiffon jaune qui dépasse
	soft(0.36, 0.56, 0.66, 0.12, at(-1.04, 1.92, 0.05), LEATHER)
	oval(0.46, 0.24, 0.74, at(-1.04, 2.18, 0.05), LEATHER_DARK)
	oval(0.14, 0.14, 0.14, at(-1.24, 2.12, 0.05), GOLD)
	block(0.1, 0.56, 0.3, at(-1.08, 2.44, 0.2) * CFrame.Angles(0.25, 0, 0.28), GOLD)

	------------------------------------------------------------------------------------------------
	-- Buste : chemise à carreaux, plastron, bretelles croisées dans le dos, col et foulard vert
	current = "torso"
	local chest, flanks = soft(1.9, 1.24, 1.2, 0.3, at(0, 2.93, 0), SHIRT)
	Textures.plaid(chest)
	Textures.plaid(flanks)
	for _, x in { -0.72, 0.72 } do
		oval(0.84, 0.66, 1.14, at(x, 3.42, 0), SHIRT)
	end
	local bib = block(1.2, 0.98, 0.12, at(0, 2.8, -0.64), DENIM)
	Textures.bib(bib, Enum.NormalId.Front)
	local back = block(1.2, 0.56, 0.12, at(0, 2.6, 0.64), DENIM)
	Textures.denim(back, { Enum.NormalId.Back })
	for _, side in { -1, 1 } do
		block(0.26, 0.5, 0.1, at(side * 0.52, 3.42, -0.63) * CFrame.Angles(0, 0, side * 0.1), DENIM)
		block(0.26, 0.11, 1.3, at(side * 0.55, 3.69, 0), DENIM)
		block(0.26, 1.24, 0.08, at(0, 3.2, 0.66 + side * 0.014) * CFrame.Angles(0, 0, -side * 0.72), DENIM)
		-- Gros boutons dorés
		oval(0.3, 0.3, 0.16, at(side * 0.46, 3.14, -0.72), GOLD)
		oval(0.1, 0.1, 0.08, at(side * 0.46, 3.14, -0.8), DENIM_DARK)
		-- Col de chemise
		oval(0.56, 0.18, 0.5, at(side * 0.36, 3.66, -0.46) * CFrame.Angles(-0.35, side * 0.35, -side * 0.25), SHIRT_DARK)
	end
	tube(0.26, 1.06, at(0, 3.62, 0), KERCHIEF)
	-- Nœud et ses deux pans à pois
	for _, side in { -1, 1 } do
		local tail = at(side * 0.19, 3.4, -0.68) * CFrame.Angles(0, 0, side * 0.55)
		oval(0.26, 0.6, 0.12, tail, KERCHIEF)
		oval(0.09, 0.09, 0.04, tail * CFrame.new(0, -0.1, -0.06), CREAM)
	end
	oval(0.34, 0.28, 0.24, at(0, 3.58, -0.66), KERCHIEF)

	------------------------------------------------------------------------------------------------
	-- Bras : manche bouffante retroussée, avant-bras nu, gros gants orange
	for _, side in { -1, 1 } do
		local name = if side < 0 then "L" else "R"
		current = "arm" .. name
		local sleeve, outer = soft(0.64, 0.66, 0.68, 0.2, at(side * 1.24, 2.93, 0), SHIRT)
		Textures.plaid(sleeve)
		Textures.plaid(outer)
		oval(0.68, 0.54, 0.72, at(side * 1.21, 3.27, 0), SHIRT)

		current = "fore" .. name
		local x = side * 1.3
		tube(0.2, 0.76, at(x, 2.52, 0), SHIRT)
		tube(0.08, 0.8, at(x, 2.44, 0), CREAM)
		tube(0.46, 0.48, at(x, 2.2, 0), SKIN)
		-- Gant : poignet, paume ronde, pouce et trois doigts
		tube(0.22, 0.68, at(x, 1.95, 0), LEATHER)
		oval(0.74, 0.72, 0.72, at(x, 1.6, -0.03), GLOVE)
		oval(0.28, 0.44, 0.3, at(x - side * 0.27, 1.66, -0.32) * CFrame.Angles(0.45, 0, -side * 0.35), GLOVE)
		for i = -1, 1 do
			oval(0.21, 0.3, 0.26, at(x + i * 0.2, 1.31, -0.1), GLOVE)
		end
		oval(0.34, 0.34, 0.06, at(x, 1.66, -0.39), LEATHER)
	end

	------------------------------------------------------------------------------------------------
	-- Grosse tête : grands yeux à reflets, nez rond, grand sourire, moustache et mèches rousses
	current = "head"
	oval(2.18, 2.06, 2.02, at(0, 4.56, 0), SKIN)
	for _, side in { -1, 1 } do
		oval(0.36, 0.54, 0.38, at(side * 1.08, 4.46, 0.04), SKIN)
		oval(0.16, 0.28, 0.2, at(side * 1.21, 4.46, 0.01), SKIN_SHADE)
		-- Œil : blanc, iris vert, pupille et deux reflets
		oval(0.56, 0.68, 0.24, at(side * 0.36, 4.7, -0.9), WHITE)
		oval(0.36, 0.44, 0.1, at(side * 0.33, 4.67, -1.02), IRIS)
		oval(0.24, 0.3, 0.08, at(side * 0.32, 4.66, -1.06), EYE)
		oval(0.13, 0.13, 0.05, at(side * 0.38, 4.76, -1.1), WHITE)
		oval(0.06, 0.06, 0.04, at(side * 0.27, 4.57, -1.1), WHITE)
		oval(0.5, 0.14, 0.14, at(side * 0.38, 5.13, -0.92) * CFrame.Angles(0, -side * 0.3, side * 0.14), HAIR)
		oval(0.4, 0.26, 0.1, at(side * 0.68, 4.3, -0.79) * CFrame.Angles(0, -side * 0.7, 0), BLUSH)
		-- Moustache en guidon
		oval(0.54, 0.24, 0.26, at(side * 0.24, 4.15, -1.02) * CFrame.Angles(0, -side * 0.2, -side * 0.2), HAIR)
		oval(0.2, 0.2, 0.16, at(side * 0.52, 4.19, -0.92), HAIR)
		-- Mèches sur les côtés
		oval(0.34, 0.78, 0.68, at(side * 0.93, 4.86, 0.2), HAIR)
		oval(0.18, 0.46, 0.24, at(side * 1.0, 4.42, -0.3), HAIR)
	end
	oval(0.46, 0.38, 0.42, at(0, 4.36, -1.06), SKIN_SHADE)
	oval(0.1, 0.08, 0.04, at(-0.08, 4.46, -1.25), WHITE)
	-- Sourire : un croissant aux coins relevés, avec les dents
	oval(0.6, 0.2, 0.16, at(0, 3.91, -0.91), EYE)
	block(0.34, 0.06, 0.05, at(0, 3.95, -0.99), WHITE)
	for _, side in { -1, 1 } do
		oval(0.24, 0.1, 0.12, at(side * 0.32, 3.99, -0.88) * CFrame.Angles(0, -side * 0.35, side * 0.6), EYE)
	end
	oval(2.1, 1.5, 1.3, at(0, 4.76, 0.46), HAIR)
	for i = -2, 2 do
		oval(0.54, 0.6, 0.46, at(i * 0.38, 4.18 - (i % 2) * 0.08, 0.84 - math.abs(i) * 0.1), HAIR)
	end
	for i = -1, 1 do
		oval(0.52, 0.34, 0.4, at(i * 0.34, 5.36 - math.abs(i) * 0.06, -0.72) * CFrame.Angles(0.35, 0, i * 0.4), HAIR)
	end

	-- Grand chapeau de paille : bord en anneaux, brins, ruban rouge, fleur et épi de blé
	local hat = at(0, 5.34, 0.1) * CFrame.Angles(math.rad(10), 0, 0)
	for i, diameter in { 3.5, 3.06, 2.62, 2.18 } do
		tube(0.12 + i * 0.014, diameter, hat, if i % 2 == 1 then STRAW else STRAW_LIGHT)
	end
	for i = 0, 19 do
		local turn = hat * CFrame.Angles(0, i * math.pi / 10, 0)
		block(0.07, 0.03, 0.66, turn * CFrame.new(0, 0.092, -1.38), STRAW_DARK)
		oval(0.2, 0.12, 0.3, turn * CFrame.new(0, 0, -1.74), STRAW)
	end
	tube(0.62, 1.94, hat * CFrame.new(0, 0.34, 0), STRAW)
	oval(1.94, 0.92, 1.94, hat * CFrame.new(0, 0.66, 0), STRAW)
	for i = 0, 23 do
		local turn = hat * CFrame.Angles(0, i * math.pi / 12, 0)
		block(0.07, 0.3, 0.03, turn * CFrame.new(0, 0.53, -0.972) * CFrame.Angles(0, 0, if i % 2 == 0 then 0.6 else -0.6), if i % 2 == 0 then STRAW_LIGHT else STRAW_DARK)
	end
	tube(0.3, 2.02, hat * CFrame.new(0, 0.22, 0), SHIRT)
	tube(0.06, 2.06, hat * CFrame.new(0, 0.22, 0), CREAM)
	-- Marguerite piquée dans le ruban
	local flower = hat * CFrame.Angles(0, math.rad(-38), 0) * CFrame.new(0, 0.26, -1.06)
	for i = 0, 5 do
		oval(0.17, 0.34, 0.07, flower * CFrame.Angles(0, 0, i * math.pi / 3) * CFrame.new(0, 0.18, 0), WHITE)
	end
	oval(0.22, 0.22, 0.12, flower * CFrame.new(0, 0, -0.04), GOLD)
	local ear = hat * CFrame.new(-1.02, 0.24, -0.16) * CFrame.Angles(math.rad(-10), 0, math.rad(30))
	block(0.08, 1, 0.08, ear * CFrame.new(0, 0.26, 0), STRAW_DARK)
	for i = 0, 3 do
		for _, side in { -1, 1 } do
			oval(0.2, 0.34, 0.2, ear * CFrame.new(side * 0.1, 0.74 + i * 0.2, 0) * CFrame.Angles(0, 0, -side * 0.5), GOLD)
		end
	end
	oval(0.18, 0.34, 0.18, ear * CFrame.new(0, 1.56, 0), GOLD)

	-- Contour de dessin animé
	local outline = Instance.new("Highlight")
	outline.Name = "Contour"
	outline.FillTransparency = 1
	outline.OutlineColor = OUTLINE
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model

	model.Parent = parent
	return model, pieces
end

return ModeleFermier
