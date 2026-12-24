-- Petit personnage en blocs (marchand, employés), de la même famille que le fermier : grosses bottes,
-- chemise à carreaux, tête carrée au visage commun. Toutes ses pièces sont ancrées : on le déplace
-- d'un bloc avec PivotTo. Son pivot est au sol, il regarde vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Bloc = require(script.Parent.Bloc)

local Personnage = {}

local C = Palette.couleurs
local PIXELS = 40 -- pixels par stud des carreaux de la chemise

-- Carreaux peints : une plaque invisible, posée à plat contre la face avant (-Z) ou arrière
local function carreaux(parent: Instance, width: number, height: number, cf: CFrame, color: Color3, face: Enum.NormalId)
	local plate = Bloc.ghost(Bloc.part(parent, Vector3.new(width, height, 0.02), cf, color))
	plate.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS
	gui.LightInfluence = 1
	local function band(x: number, y: number, w: number, h: number, tint: Color3, transparency: number)
		local frame = Instance.new("Frame")
		frame.BorderSizePixel = 0
		frame.Position = UDim2.fromOffset(x * PIXELS, y * PIXELS)
		frame.Size = UDim2.fromOffset(math.max(1, w * PIXELS), math.max(1, h * PIXELS))
		frame.BackgroundColor3 = tint
		frame.BackgroundTransparency = transparency
		frame.Parent = gui
	end
	local dark = Palette.sombre(color, 0.5)
	for x = 0.06, width, 0.45 do
		band(x, 0, math.min(0.18, width - x), height, dark, 0.45)
		if x + 0.31 < width then
			band(x + 0.27, 0, 0.04, height, C.creme, 0.35)
		end
	end
	for y = 0.06, height, 0.45 do
		band(0, y, width, math.min(0.18, height - y), dark, 0.45)
		if y + 0.31 < height then
			band(0, y + 0.27, width, 0.04, C.creme, 0.35)
		end
	end
	gui.Parent = plate
end

-- hat : "straw" (paille), "fleurs" (paille fleurie et tresses, pour une marchande), "cap" ou "chef"
function Personnage.build(parent: Instance, name: string, shirt: Color3, hat: string): Model
	local model = Bloc.model(nil, name)
	local root = Bloc.ghost(Bloc.part(model, Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), C.peau))
	root.Name = "Racine"
	root.Transparency = 1
	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -0.1, 0)

	local function box(x: number, y: number, z: number, cf: CFrame, color: Color3, options: any): BasePart
		return Bloc.ghost(Bloc.box(model, Vector3.new(x, y, z), cf, color, nil, options))
	end
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z)
	end

	local marchande = hat == "fleurs"
	local marchand = hat == "straw" or marchande
	local cuisinier = hat == "chef"
	local hair = if marchande then C.orange:Lerp(C.boisSombre, 0.35) elseif marchand then C.boisSombre else C.cheveux

	-- Grosses bottes et jambes courtes
	for _, side in { -1, 1 } do
		local x = side * 0.5
		box(0.94, 0.22, 1.34, at(x, 0.11, -0.16), C.boisSombre, { arete = 0.05 })
		box(0.9, 0.5, 1.26, at(x, 0.42, -0.16), C.cuir, { arete = 0.1, haut = { 1, 0.86 } })
		box(0.9, 1.45, 0.9, at(x, 1.38, 0.02), C.jean, { arete = 0.07 })
		box(0.98, 0.26, 0.98, at(x, 0.8, 0.02), C.jeanClair, { arete = 0.05 })
	end
	box(1.96, 0.5, 1.12, at(0, 2.25, 0.02), C.jean, { arete = 0.08 })
	box(1.94, 1.6, 1.08, at(0, 3.2, 0.02), shirt, { arete = 0.1 }).CastShadow = true
	carreaux(model, 1.72, 1.38, at(0, 3.2, -0.535), shirt, Enum.NormalId.Front)
	carreaux(model, 1.72, 1.38, at(0, 3.2, 0.575), shirt, Enum.NormalId.Back)

	-- Devant : tablier du marchand et du cuisinier, salopette des autres
	local cloth = if marchand then C.cuir elseif cuisinier then C.creme else C.jean
	box(1.24, 1.02, 0.14, at(0, 2.92, -0.57), cloth, { arete = 0.05 })
	if marchand or cuisinier then
		box(1.6, 1.1, 0.14, at(0, 1.96, -0.64), cloth, { arete = 0.05 })
	end
	-- Poche, sur le tablier ou sur le plastron
	local pocket = if marchand or cuisinier then at(0, 2.1, -0.73) else at(0, 2.82, -0.66)
	box(0.66, 0.44, 0.06, pocket, Palette.clair(cloth, 0.3), { arete = 0.02 })
	for _, side in { -1, 1 } do
		box(0.28, 0.66, 0.12, at(side * 0.5, 3.7, -0.56), cloth, { arete = 0.04 })
		box(0.28, 0.12, 1.2, at(side * 0.5, 4.02, 0.02), cloth, { arete = 0.04 })
		box(0.26, 0.26, 0.1, at(side * 0.5, 3.34, -0.66), C.jaune, { arete = 0.05 })

		-- Bras un peu écartés, manches retroussées et grosses mains
		local arm = at(side * 0.98, 3.95, 0.02)
			* CFrame.Angles(side * 0.1, 0, side * 0.14)
			* CFrame.new(side * 0.34, 0, 0)
		box(0.7, 1.15, 0.78, arm * at(0, -0.55, 0), shirt, { arete = 0.08 })
		carreaux(model, 0.54, 0.98, arm * at(0, -0.55, -0.4), shirt, Enum.NormalId.Front)
		box(0.76, 0.24, 0.84, arm * at(0, -1.12, 0), C.creme, { arete = 0.05 })
		box(0.58, 0.6, 0.64, arm * at(0, -1.45, 0), C.peau, { arete = 0.07 })
		box(0.66, 0.56, 0.74, arm * at(0, -1.9, 0), C.peau, { arete = 0.1 })
	end
	-- Foulard
	box(1.16, 0.26, 0.96, at(0, 4.12, 0), if marchand then C.jaune else C.rouge, { arete = 0.08 })
	box(0.36, 0.34, 0.16, at(0, 3.98, -0.57), if marchand then C.jaune else C.rouge, { arete = 0.06 })

	-- Tête, visage commun et cheveux
	local head = at(0, 4.12 + Visage.TETE.Y / 2 + 0.12, 0)
	Visage.humain(function(part: BasePart)
		part.Parent = model
	end, head, { moustache = (marchand and not marchande) or cuisinier, cheveux = hair })
	box(1.86, 1.35, 0.35, head * at(0, 0.25, 0.78), hair, { arete = 0.1 })
	for _, side in { -1, 1 } do
		box(0.18, 0.95, 1.02, head * at(side * 0.91, 0.4, 0.38), hair, { arete = 0.05 })
	end
	for i, lock in { { -0.55, 0.56, 0.15 }, { 0, 0.6, -0.1 }, { 0.55, 0.5, 0.14 } } do
		box(lock[2], 0.36, 0.24, head * at(lock[1], 0.74, -0.78) * CFrame.Angles(0, 0, lock[3]), Palette.clair(hair, (i % 2) * 0.08), { arete = 0.06 })
	end

	if marchande then
		-- Deux tresses, nouées d'un ruban
		for _, side in { -1, 1 } do
			for i = 0, 3 do
				box(0.42 - i * 0.03, 0.4, 0.42 - i * 0.03, head * at(side * (0.98 + (i % 2) * 0.05), -0.12 - i * 0.36, 0.1 - i * 0.07) * CFrame.Angles(0, i * 0.5, 0), Palette.clair(hair, (i % 2) * 0.1), { arete = 0.1 })
			end
			box(0.48, 0.18, 0.48, head * at(side * 1, -1.4, -0.12), C.rouge, { arete = 0.05 })
			box(0.3, 0.32, 0.3, head * at(side * 1, -1.64, -0.14), hair, { arete = 0.08 })
		end
	end

	-- Chapeau posé en arrière, pour laisser le visage à la lumière
	local top = head * at(0, 0.9, 0.14) * CFrame.Angles(math.rad(9), 0, 0)
	if marchand then
		Bloc.ghost(Bloc.cylinder(model, 0.2, 3.4, top * at(0, 0.12, 0), C.paille))
		box(1.9, 0.9, 1.8, top * at(0, 0.6, 0), C.paille, { arete = 0.14, haut = { 0.8, 0.8 } })
		box(1.96, 0.28, 1.86, top * at(0, 0.35, 0), if marchande then C.sapin else C.rouge, { arete = 0.06 })
		if marchande then
			-- Couronne de fleurs
			for i, petal in { C.rose, C.jaune, C.creme, C.violet, C.rouge } do
				local angle = math.rad(-150 + i * 40)
				local flower = top * at(math.cos(angle) * 1.12, 0.42, math.sin(angle) * 1.08) * CFrame.Angles(0, -angle, math.rad(-20))
				box(0.2, 0.5, 0.5, flower, petal, { arete = 0.12 })
				box(0.26, 0.2, 0.2, flower, if petal == C.jaune then C.orange else C.jaune, { arete = 0.05 })
			end
		end
		for i = 0, if marchande then -1 else 2 do
			box(0.26, 0.26, 0.24, top * at(1.02 + i * 0.07, 0.6 + i * 0.22, -0.28) * CFrame.Angles(0, 0, -0.35), C.jaune, { arete = 0.03, haut = { 1.3, 1.3 } })
		end
	elseif cuisinier then
		box(1.7, 0.6, 1.6, top * at(0, 0.3, 0), C.creme, { arete = 0.08 })
		box(1.9, 0.8, 1.8, top * at(0, 0.95, 0), C.creme, { arete = 0.25, haut = { 1.15, 1.15 } })
	else
		local cap = Palette.sombre(shirt, 0.25)
		box(1.9, 0.66, 1.8, top * at(0, 0.3, 0), cap, { arete = 0.14, haut = { 0.82, 0.82 } })
		box(1.3, 0.16, 0.8, top * at(0, 0.08, -1.15), cap, { arete = 0.05 })
		box(0.34, 0.2, 0.34, top * at(0, 0.7, 0), C.creme, { arete = 0.05 })
	end
	model.Parent = parent
	return model
end

return Personnage
