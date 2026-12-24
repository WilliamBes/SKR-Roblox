-- Petit personnage du village (marchands, vendeur de véhicules, mécanicien), de la même famille que le fermier : grosses
-- bottes, chemise à carreaux, tête carrée au visage commun. Le corps est un seul moule par tenue, blanc là où va la couleur
-- de la chemise, teintée à la pose. Tout est ancré : on le déplace d'un bloc avec PivotTo. Son pivot est au sol, il regarde
-- vers -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Visage = require(ReplicatedStorage.Shared.Visage)
local Bloc = require(script.Parent.Bloc)

local Personnage = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new

local TETE = CF(0, 4.12 + Visage.TETE.Y / 2 + 0.12, 0)

-- Gris qui, teint par la couleur de la chemise, la rend by fois moins claire
local function gris(by: number): Color3
	return Color3.new(by, by, by)
end

-- Tartan sur une face de tissu : larges bandes sombres qui se croisent, et leur filet clair. cf : au centre, face vers -Z
local function carreaux(m: any, width: number, height: number, cf: CFrame)
	local function strip(couche: any, x: number, y: number, w: number, h: number, z: number, color: Color3)
		couche:face({ cf * V(x, y, z), cf * V(x + w, y, z), cf * V(x + w, y + h, z), cf * V(x, y + h, z) }, cf.LookVector, color)
	end
	local columns, rows = {}, {}
	for x = 0.06, width, 0.45 do
		table.insert(columns, { x - width / 2, math.min(0.18, width - x), x + 0.31 < width })
	end
	for y = 0.06, height, 0.45 do
		table.insert(rows, { y - height / 2, math.min(0.18, height - y), y + 0.31 < height })
	end
	for _, c in columns do
		strip(m.mur, c[1], -height / 2, c[2], height, -0.012, gris(0.74))
		if c[3] then
			strip(m.lisse, c[1] + 0.27, -height / 2, 0.035, height, -0.02, C.creme)
		end
	end
	for _, r in rows do
		strip(m.mur, -width / 2, r[1], width, r[2], -0.016, gris(0.74))
		for _, c in columns do
			strip(m.mur, c[1], r[1], c[2], r[2], -0.018, gris(0.52))
		end
		if r[3] then
			strip(m.lisse, -width / 2, r[1] + 0.27, width, 0.035, -0.02, C.creme)
		end
	end
end

-- Corps, cheveux et chapeau d'une tenue (voir Personnage.build)
local function corps(m: any, hat: string)
	local function box(x: number, y: number, z: number, cf: CFrame, color: Color3, o: any)
		m.lisse:pave(V(x, y, z), cf, color, { arete = o.arete, haut = o.haut, uni = true })
	end
	-- Pièce de la couleur de la chemise, by fois moins claire
	local function tissu(x: number, y: number, z: number, cf: CFrame, by: number, o: any)
		m.mur:pave(V(x, y, z), cf, gris(by), { arete = o.arete, haut = o.haut, uni = true })
	end
	local function at(x: number, y: number, z: number): CFrame
		return CF(x, y, z)
	end

	local marchande = hat == "fleurs"
	local marchand = hat == "straw" or marchande
	local cuisinier = hat == "chef"
	local vendeur = hat == "canotier"
	local hair = Personnage.cheveux(hat)

	-- Grosses bottes et jambes courtes
	for _, side in { -1, 1 } do
		local x = side * 0.5
		box(0.94, 0.22, 1.34, at(x, 0.11, -0.16), C.boisSombre, { arete = 0.05 })
		box(0.9, 0.5, 1.26, at(x, 0.42, -0.16), C.cuir, { arete = 0.1, haut = { 1, 0.86 } })
		box(0.9, 1.45, 0.9, at(x, 1.38, 0.02), C.jean, { arete = 0.07 })
		box(0.98, 0.26, 0.98, at(x, 0.8, 0.02), C.jeanClair, { arete = 0.05 })
	end
	box(1.96, 0.5, 1.12, at(0, 2.25, 0.02), C.jean, { arete = 0.08 })
	tissu(1.94, 1.6, 1.08, at(0, 3.2, 0.02), 1, { arete = 0.1 })
	carreaux(m, 1.72, 1.38, at(0, 3.2, -0.52))
	carreaux(m, 1.72, 1.38, at(0, 3.2, 0.56) * CFrame.Angles(0, math.pi, 0))

	if vendeur then
		-- Veste ouverte sur une chemise claire, nœud papillon, pochette, trousseau de clés à la ceinture
		tissu(2.02, 0.62, 1.18, at(0, 2.36, 0.02), 1, { arete = 0.08 })
		box(0.74, 1.72, 0.1, at(0, 3.16, -0.56), C.creme, { arete = 0.03 })
		for _, side in { -1, 1 } do
			tissu(0.34, 1.5, 0.14, at(side * 0.42, 3.22, -0.6) * CFrame.Angles(0, 0, side * 0.2), 0.72, { arete = 0.05 })
			box(0.42, 0.34, 0.16, at(side * 0.24, 3.9, -0.68) * CFrame.Angles(0, 0, side * 0.24), C.rouge, { arete = 0.06, haut = { 0.7, 1 } })
		end
		box(0.2, 0.22, 0.2, at(0, 3.9, -0.68), Palette.sombre(C.rouge, 0.2), { arete = 0.05 })
		for i = 0, 1 do
			box(0.12, 0.12, 0.08, at(0, 3.3 - i * 0.44, -0.63), C.jaune, { arete = 0.03 })
		end
		box(0.4, 0.16, 0.08, at(0.72, 3.5, -0.58), C.creme, { arete = 0.02 })
		for i = 0, 2 do
			box(0.1, 0.46, 0.06, at(-0.8 + i * 0.13, 1.84, -0.64) * CFrame.Angles(0, 0, (i - 1) * 0.3), if i == 1 then C.jaune else C.acier, { arete = 0.02 })
		end
		box(0.3, 0.16, 0.1, at(-0.67, 2.1, -0.62), C.jaune, { arete = 0.04 })
	else
		-- Tablier du marchand et du cuisinier, salopette des autres ; bretelles et poche
		local cloth = if marchand then C.cuir elseif cuisinier then C.creme else C.jean
		box(1.24, 1.02, 0.14, at(0, 2.92, -0.57), cloth, { arete = 0.05 })
		if marchand or cuisinier then
			box(1.6, 1.1, 0.14, at(0, 1.96, -0.64), cloth, { arete = 0.05 })
		end
		local pocket = if marchand or cuisinier then at(0, 2.1, -0.73) else at(0, 2.82, -0.66)
		box(0.66, 0.44, 0.06, pocket, Palette.clair(cloth, 0.3), { arete = 0.02 })
		for _, side in { -1, 1 } do
			box(0.28, 0.66, 0.12, at(side * 0.5, 3.7, -0.56), cloth, { arete = 0.04 })
			box(0.28, 0.12, 1.2, at(side * 0.5, 4.02, 0.02), cloth, { arete = 0.04 })
			box(0.26, 0.26, 0.1, at(side * 0.5, 3.34, -0.66), C.jaune, { arete = 0.05 })
		end
	end
	for _, side in { -1, 1 } do
		-- Bras un peu écartés, manches retroussées et grosses mains
		local arm = at(side * 0.98, 3.95, 0.02) * CFrame.Angles(side * 0.1, 0, side * 0.14) * CF(side * 0.34, 0, 0)
		tissu(0.7, 1.15, 0.78, arm * at(0, -0.55, 0), 1, { arete = 0.08 })
		carreaux(m, 0.54, 0.98, arm * at(0, -0.55, -0.39))
		box(0.76, 0.24, 0.84, arm * at(0, -1.12, 0), C.creme, { arete = 0.05 })
		box(0.58, 0.6, 0.64, arm * at(0, -1.45, 0), C.peau, { arete = 0.07 })
		box(0.66, 0.56, 0.74, arm * at(0, -1.9, 0), C.peau, { arete = 0.1 })
		box(0.2, 0.34, 0.3, arm * at(-side * 0.36, -1.82, -0.2), C.peau, { arete = 0.06 })
	end
	-- Foulard, ou col de chemise
	if vendeur then
		box(1.16, 0.26, 0.96, at(0, 4.12, 0), C.creme, { arete = 0.08 })
	else
		local scarf = if marchand then C.jaune else C.rouge
		box(1.16, 0.26, 0.96, at(0, 4.12, 0), scarf, { arete = 0.08 })
		box(0.36, 0.34, 0.16, at(0, 3.98, -0.57), scarf, { arete = 0.06 })
	end

	-- Cheveux
	local head = TETE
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
		m.lisse:tour({ { 1.78, 0.1 }, { 1.72, 0.22 }, { 0.9, 0.2 } }, top, C.paille, { pans = 14, uni = true })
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
	elseif vendeur then
		-- Canotier : bord et calotte plats, large ruban
		m.lisse:tour({ { 1.52, 0.06 }, { 1.52, 0.2 }, { 1.02, 0.2 }, { 1.02, 0.56, C.paille }, { 1, 0.96 }, { 0, 0.98 } }, top, C.paille, { pans = 14, uni = true })
		m.lisse:tour({ { 1.06, 0.2 }, { 1.06, 0.54 } }, top, C.rouge, { pans = 14, uni = true, ouvert = true })
		box(0.3, 0.3, 0.14, top * at(1, 0.37, -0.36) * CFrame.Angles(0, math.rad(-70), 0), C.rouge, { arete = 0.04 })
	elseif cuisinier then
		box(1.7, 0.6, 1.6, top * at(0, 0.3, 0), C.creme, { arete = 0.08 })
		box(1.9, 0.8, 1.8, top * at(0, 0.95, 0), C.creme, { arete = 0.25, haut = { 1.15, 1.15 } })
	else
		tissu(1.9, 0.66, 1.8, top * at(0, 0.3, 0), 0.76, { arete = 0.14, haut = { 0.82, 0.82 } })
		tissu(1.3, 0.16, 0.8, top * at(0, 0.08, -1.15), 0.7, { arete = 0.05 })
		box(0.34, 0.2, 0.34, top * at(0, 0.7, 0), C.creme, { arete = 0.05 })
	end
end

function Personnage.cheveux(hat: string): Color3
	if hat == "fleurs" then
		return C.orange:Lerp(C.boisSombre, 0.35)
	end
	return if hat == "straw" or hat == "canotier" then C.boisSombre else C.cheveux
end

-- hat, la tenue : "straw" (tablier de cuir et chapeau de paille), "fleurs" (pareil, chapeau fleuri et tresses, pour une
-- marchande), "canotier" (veste, nœud papillon et trousseau de clés, pour le vendeur de véhicules), "chef" (cuisinier) ou
-- "cap" (salopette et casquette)
function Personnage.build(parent: Instance, name: string, shirt: Color3, hat: string): Model
	local model = Bloc.model(nil, name)
	local root = Bloc.ghost(Bloc.part(model, Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), C.peau))
	root.Name = "Racine"
	root.Transparency = 1
	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -0.1, 0)
	Bloc.moule(model, `personnage:{hat}`, CFrame.identity, function(m)
		corps(m, hat)
	end, { teinte = { mur = shirt } })
	Visage.humain(function(part: BasePart)
		part.Parent = model
	end, TETE, { moustache = hat == "straw" or hat == "chef" or hat == "canotier", cheveux = Personnage.cheveux(hat) })
	model.Parent = parent
	return model
end

return Personnage
