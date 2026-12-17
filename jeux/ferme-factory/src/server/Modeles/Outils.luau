-- Ce que le joueur tient dans la main : houe, sac de graines ou seau.
-- Positions depuis la main, bras tendu : -Z vers l'avant, +Y vers le haut.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icone = require(ReplicatedStorage.Shared.Icone)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Outils = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal

local ACIER_CLAIR = Palette.clair(C.acier, 0.5) -- tranchant des lames
local TOILE = C.paille
local TOILE_SOMBRE = Palette.sombre(C.paille, 0.18)
local TOILE_CLAIRE = Palette.clair(C.paille, 0.3)

local builders = {}

-- Petit reflet des métaux (voir direction-artistique.md)
local function shine(part: BasePart)
	part.Reflectance = 0.08
end

-- Vraie houe : manche à poignée, virole rivetée, col coudé et large lame affûtée
function builders.hoe(model: Instance)
	local shaft = CFrame.Angles(math.rad(-35), 0, 0)
	local function at(x: number, y: number, z: number): CFrame
		return shaft * CFrame.new(x, y, z)
	end
	Bloc.cylinder(model, 4.1, 0.28, at(0, 1.2, 0), C.boisClair, WOOD)
	Bloc.box(model, Vector3.new(0.4, 0.3, 0.4), at(0, -0.88, 0), C.boisSombre, WOOD)
	Bloc.cylinder(model, 1, 0.34, at(0, -0.1, 0), C.cuir)
	for _, y in { -0.62, -0.1, 0.42 } do
		Bloc.cylinder(model, 0.1, 0.4, at(0, y, 0), C.paille)
	end
	-- Virole et rivets
	shine(Bloc.cylinder(model, 0.6, 0.4, at(0, 3.05, 0), C.fer, METAL))
	for _, y in { 2.74, 3.36 } do
		shine(Bloc.cylinder(model, 0.1, 0.48, at(0, y, 0), C.acier, METAL))
	end
	for _, side in { -1, 1 } do
		Bloc.part(model, Vector3.new(0.1, 0.12, 0.12), at(side * 0.2, 3.05, 0), C.jaune, METAL)
	end
	-- Col coudé
	Bloc.part(model, Vector3.new(0.2, 0.2, 0.42), at(0, 3.45, -0.14) * CFrame.Angles(math.rad(35), 0, 0), C.fer, METAL)
	Bloc.part(model, Vector3.new(0.2, 0.2, 0.4), at(0, 3.55, -0.47), C.fer, METAL)
	-- Lame : plaque large, renfort rouge clouté, joues et tranchant clair
	local head = at(0, 3.45, -1.05) * CFrame.Angles(math.rad(-20), 0, 0)
	shine(Bloc.box(model, Vector3.new(1.7, 0.16, 0.86), head, C.acier, METAL))
	Bloc.box(model, Vector3.new(1.3, 0.14, 0.3), head * CFrame.new(0, 0.1, 0.24), C.rouge)
	shine(Bloc.part(model, Vector3.new(1.74, 0.08, 0.24), head * CFrame.new(0, -0.01, -0.52), ACIER_CLAIR, METAL))
	for _, side in { -1, 1 } do
		Bloc.box(model, Vector3.new(0.16, 0.24, 0.9), head * CFrame.new(side * 0.86, 0.03, 0), C.fer, METAL)
		Bloc.part(model, Vector3.new(0.12, 0.08, 0.12), head * CFrame.new(side * 0.42, 0.2, 0.24), C.jaune, METAL)
	end
end

-- Couronne de planchettes autour de l'axe vertical : paroi, cerclage ou bord.
-- bottom, top : rayon en bas et en haut de la couronne ; other : teinte d'une planchette sur deux
local function ring(model: Instance, count: number, y: number, height: number, bottom: number, top: number, thickness: number, color: Color3, material: Enum.Material?, other: Color3?)
	local lean = math.atan((top - bottom) / height)
	local width = 2 * math.max(top, bottom) * math.tan(math.pi / count) + 0.01
	for i = 1, count do
		local at = CFrame.new(0, y, 0) * CFrame.Angles(0, i * 2 * math.pi / count, 0) * CFrame.new(0, 0, -(top + bottom) / 2) * CFrame.Angles(-lean, 0, 0)
		Bloc.part(model, Vector3.new(width, height / math.cos(lean), thickness), at, if other and i % 2 == 0 then other else color, material)
	end
end

-- Sac de toile ouvert, taillé à pans : col rabattu, cordon rouge noué, étiquette et graines qui dépassent
function builders.seed(model: Instance)
	-- Le fond, le ventre, l'épaule et le col
	Bloc.box(model, Vector3.new(1.14, 0.24, 1), CFrame.new(0, -1.76, 0), TOILE_SOMBRE)
	Bloc.box(model, Vector3.new(1.42, 0.82, 1.24), CFrame.new(0, -1.26, 0), TOILE, nil, { arete = 0.16 })
	Bloc.box(model, Vector3.new(1.18, 0.3, 1.04), CFrame.new(0, -0.72, 0), TOILE, nil, { arete = 0.12 })
	Bloc.box(model, Vector3.new(0.84, 0.2, 0.74), CFrame.new(0, -0.49, 0), TOILE_SOMBRE)
	-- Col : quatre rabats évasés
	for turn = 0, 3 do
		local flap = CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, -0.24, -0.45) * CFrame.Angles(math.rad(-24), 0, 0)
		Bloc.box(model, Vector3.new(0.9, 0.36, 0.12), flap, TOILE_CLAIRE)
	end
	-- Cordon rouge, nœud et bouts qui pendent
	for _, side in { -1, 1 } do
		Bloc.box(model, Vector3.new(1, 0.12, 0.12), CFrame.new(0, -0.47, side * 0.4), C.rouge)
		Bloc.box(model, Vector3.new(0.12, 0.12, 0.9), CFrame.new(side * 0.45, -0.47, 0), C.rouge)
		Bloc.part(model, Vector3.new(0.08, 0.4, 0.08), CFrame.new(0.2 + side * 0.1, -0.66, -0.58) * CFrame.Angles(math.rad(14), 0, side * math.rad(22)), C.rouge)
	end
	Bloc.box(model, Vector3.new(0.22, 0.2, 0.16), CFrame.new(0.2, -0.47, -0.48), C.rougeSombre)
	-- Pièce cousue sur le côté
	Bloc.part(model, Vector3.new(0.05, 0.44, 0.48), CFrame.new(0.72, -1.3, 0.1), C.bleu)
	-- Graines : un tas dans le col
	Bloc.box(model, Vector3.new(0.82, 0.14, 0.72), CFrame.new(0, -0.24, 0), C.ble)
	for i = 1, 10 do
		local radius = 0.34 * math.sqrt(i / 10)
		local turn = i * 2.4
		local at = CFrame.new(math.cos(turn) * radius, -0.13 + 0.09 * (1 - i / 10), math.sin(turn) * radius) * CFrame.Angles(i, turn, 0)
		Bloc.part(model, Vector3.new(0.14, 0.12, 0.14), at, if i % 3 == 0 then TOILE_CLAIRE else C.jaune)
	end
	-- Étiquette cousue, avec l'épi. Pièce simple : un dessin ne tient pas sur un maillage
	local tag = Bloc.part(model, Vector3.new(0.72, 0.62, 0.06), CFrame.new(0, -1.26, -0.64), C.creme)
	for _, side in { -1, 1 } do
		for _, offset in { -0.22, 0, 0.22 } do
			Bloc.part(model, Vector3.new(0.13, 0.04, 0.02), CFrame.new(offset, -1.26 + side * 0.35, -0.67), C.boisSombre)
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 120
	gui.LightInfluence = 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = tag
	Icone.draw(gui, "🌾", { position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(68, 68), pixels = 68 })
end

-- Seau en bois : lattes évasées, cerclages de fer, bord clair, oreilles et anse à poignée de bois.
-- Anse dans la main, le seau pend dessous. Le seau se porte bras le long du corps (client/Portage) :
-- Grip met la poignée dans le poing, d'avant en arrière, et le seau à la verticale.
function builders.can(model: Instance)
	if model:IsA("Tool") then
		model.Grip = CFrame.Angles(0, math.rad(-90), 0) * CFrame.new(0, -0.06, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	end
	local top, bottom = -0.78, -2.02
	local wide, narrow = 0.74, 0.55
	local height = top - bottom
	local function radius(y: number): number
		return narrow + (wide - narrow) * (y - bottom) / height
	end
	-- Huit pans, comme les prismes de cette taille
	ring(model, 8, (top + bottom) / 2, height, narrow, wide, 0.1, C.bois, WOOD, C.boisClair)
	Bloc.cylinder(model, 0.1, narrow * 2.1, CFrame.new(0, bottom + 0.07, 0), C.boisSombre, WOOD)
	for _, y in { bottom + 0.22, top - 0.32 } do
		local r = radius(y) + 0.07
		ring(model, 8, y, 0.14, r - 0.008, r + 0.008, 0.06, C.fer, METAL)
	end
	ring(model, 8, top + 0.02, 0.12, wide + 0.02, wide + 0.02, 0.18, C.creme, WOOD)
	-- L'eau, avec deux reflets
	local level = top - 0.14
	local water = Bloc.cylinder(model, 0.06, (radius(level) - 0.04) * 2.14, CFrame.new(0, level, 0), C.eau, Enum.Material.Glass)
	water.Reflectance = 0.15
	Bloc.cylinder(model, 0.02, 0.45, CFrame.new(-0.18, level + 0.035, -0.12), C.vitre)
	Bloc.cylinder(model, 0.02, 0.18, CFrame.new(0.28, level + 0.035, 0.2), C.vitre)
	-- Oreilles et rivets
	for _, side in { -1, 1 } do
		Bloc.box(model, Vector3.new(0.12, 0.34, 0.3), CFrame.new(side * (wide + 0.08), top - 0.08, 0), C.fer, METAL)
		Bloc.part(model, Vector3.new(0.08, 0.1, 0.1), CFrame.new(side * (wide + 0.15), top - 0.12, 0), C.jaune, METAL)
	end
	-- Anse à pans : elle monte de chaque oreille jusqu'aux bouts de la poignée. La poignée dépasse
	-- du poing devant et derrière, pour qu'on voie la main la serrer
	for _, side in { -1, 1 } do
		local points = {
			Vector3.new(side * (wide + 0.1), top - 0.02, 0),
			Vector3.new(side * (wide + 0.07), -0.36, 0),
			Vector3.new(side * 0.64, 0, 0),
		}
		for i = 2, #points do
			local from, to = points[i - 1], points[i]
			shine(Bloc.part(model, Vector3.new(0.1, 0.1, (to - from).Magnitude + 0.05), CFrame.lookAt((from + to) / 2, to), C.fer, METAL))
		end
	end
	local grip = CFrame.Angles(0, 0, math.rad(90))
	Bloc.cylinder(model, 1.24, 0.28, grip, C.boisClair, WOOD)
	for _, x in { -0.65, 0.65 } do
		Bloc.cylinder(model, 0.1, 0.36, CFrame.new(x, 0, 0) * grip, C.rouge)
	end
end

-- Faucille du fermier : manche en bois, virole dorée et lame courbe à tranchant clair
function builders.sickle(model: Instance)
	Bloc.cylinder(model, 0.9, 0.3, CFrame.new(0, -0.05, 0), C.boisClair, WOOD)
	Bloc.box(model, Vector3.new(0.4, 0.26, 0.4), CFrame.new(0, -0.55, 0), C.boisSombre, WOOD)
	for _, y in { -0.3, -0.05, 0.2 } do
		Bloc.cylinder(model, 0.08, 0.36, CFrame.new(0, y, 0), C.rouge)
	end
	shine(Bloc.cylinder(model, 0.2, 0.4, CFrame.new(0, 0.48, 0), C.jaune, METAL))
	Bloc.cylinder(model, 0.3, 0.16, CFrame.new(0, 0.68, 0), C.fer, METAL)
	-- Lame : un arc de pans qui s'affine vers la pointe, devant la main
	local radius, steps = 0.78, 8
	local center = Vector3.new(0, 0.82, -radius)
	local function point(i: number): Vector3
		local angle = math.rad(-4 + 230 * i / steps)
		return center + Vector3.new(0, math.sin(angle) * radius, math.cos(angle) * radius)
	end
	for i = 1, steps do
		local from, to = point(i - 1), point(i)
		local width = 0.3 * (1 - 0.75 * (i - 1) / steps)
		local cf = CFrame.lookAt((from + to) / 2, to, center - (from + to) / 2)
		shine(Bloc.part(model, Vector3.new(0.09, width, (to - from).Magnitude + 0.06), cf, C.acier, METAL))
		shine(Bloc.part(model, Vector3.new(0.05, 0.06, (to - from).Magnitude + 0.06), cf * CFrame.new(0, width / 2, 0), ACIER_CLAIR, METAL))
	end
end

-- kind : un des outils de Travail.TOOLS, ou "sickle" pour le fermier
function Outils.build(kind: string): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Outil"
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	tool:SetAttribute("Kind", kind)
	local handle = Bloc.part(tool, Vector3.new(0.2, 0.2, 0.2), CFrame.identity, C.bois)
	handle.Name = "Handle"
	handle.Transparency = 1
	builders[kind](tool)
	for _, part in tool:GetChildren() do
		if part:IsA("BasePart") then
			Bloc.ghost(part)
			part.Massless = true
			part.Anchored = false
			if part ~= handle then
				local weld = Instance.new("Weld")
				weld.Part0 = handle
				weld.Part1 = part
				weld.C0 = part.CFrame -- la poignée est à l'origine
				weld.Parent = part
			end
		end
	end
	return tool
end

return Outils
