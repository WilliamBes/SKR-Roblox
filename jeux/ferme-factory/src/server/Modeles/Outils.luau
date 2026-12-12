-- Ce que le joueur tient dans la main : houe, sac de graines ou seau.
-- Positions depuis la main, bras tendu : -Z vers l'avant, +Y vers le haut.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icone = require(ReplicatedStorage.Shared.Icone)
local Bloc = require(script.Parent.Bloc)

local Outils = {}

local WOOD = Color3.fromRGB(150, 102, 62)
local DARK = Color3.fromRGB(85, 90, 100)
local ZINC = Color3.fromRGB(176, 186, 198)
local ZINC_LIGHT = Color3.fromRGB(206, 214, 224)
local BAG = Color3.fromRGB(196, 158, 100)
local BAG_DARK = Color3.fromRGB(160, 124, 76)
local BAG_LIGHT = Color3.fromRGB(222, 190, 132)
local CREAM = Color3.fromRGB(246, 234, 204)
local TIE = Color3.fromRGB(120, 82, 52)
local SEED = Color3.fromRGB(235, 190, 70)
local WATER = Color3.fromRGB(70, 155, 230)
local FOAM = Color3.fromRGB(190, 230, 255)
local HANDLE = Color3.fromRGB(196, 142, 88)
local STEEL = Color3.fromRGB(178, 186, 200)
local EDGE = Color3.fromRGB(232, 238, 246)

local builders = {}

-- Vraie houe : manche à poignée, virole rivetée, col coudé et large lame affûtée
function builders.hoe(model: Instance)
	local shaft = CFrame.Angles(math.rad(-35), 0, 0)
	local function at(x: number, y: number, z: number): CFrame
		return shaft * CFrame.new(x, y, z)
	end
	Bloc.cylinder(model, 4.1, 0.22, at(0, 1.2, 0), HANDLE, Enum.Material.Wood)
	Bloc.ball(model, 0.34, at(0, -0.88, 0), TIE, Enum.Material.Wood)
	Bloc.cylinder(model, 1, 0.28, at(0, -0.1, 0), TIE, Enum.Material.Fabric)
	for _, y in { -0.62, -0.1, 0.42 } do
		Bloc.cylinder(model, 0.1, 0.33, at(0, y, 0), BAG, Enum.Material.Fabric)
	end
	-- Virole et rivets
	Bloc.cylinder(model, 0.6, 0.34, at(0, 3.05, 0), DARK, Enum.Material.Metal)
	for _, y in { 2.77, 3.33 } do
		Bloc.cylinder(model, 0.08, 0.4, at(0, y, 0), STEEL, Enum.Material.Metal)
	end
	for _, side in { -1, 1 } do
		Bloc.ball(model, 0.1, at(side * 0.17, 3.05, 0), EDGE, Enum.Material.Metal)
	end
	-- Col coudé
	Bloc.part(model, Vector3.new(0.17, 0.17, 0.42), at(0, 3.45, -0.14) * CFrame.Angles(math.rad(35), 0, 0), DARK, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(0.17, 0.17, 0.4), at(0, 3.55, -0.47), DARK, Enum.Material.Metal)
	-- Lame : plaque large, renfort, joues et tranchant clair
	local head = at(0, 3.45, -1.05) * CFrame.Angles(math.rad(-20), 0, 0)
	Bloc.part(model, Vector3.new(1.7, 0.13, 0.85), head, STEEL, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(0.6, 0.2, 0.3), head * CFrame.new(0, 0.07, 0.28), DARK, Enum.Material.Metal)
	Bloc.part(model, Vector3.new(1.74, 0.07, 0.24), head * CFrame.new(0, -0.01, -0.5), EDGE, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		Bloc.part(model, Vector3.new(0.11, 0.2, 0.85), head * CFrame.new(side * 0.85, 0.03, 0), DARK, Enum.Material.Metal)
		Bloc.ball(model, 0.13, head * CFrame.new(side * 0.2, 0.18, 0.28), EDGE, Enum.Material.Metal)
	end
end

-- Couronne de planchettes autour de l'axe vertical : paroi, cerclage ou bord.
-- bottom, top : rayon en bas et en haut de la couronne
local function ring(model: Instance, count: number, y: number, height: number, bottom: number, top: number, thickness: number, color: Color3, material: Enum.Material?)
	local lean = math.atan((top - bottom) / height)
	local width = 2 * math.max(top, bottom) * math.tan(math.pi / count) + 0.01
	for i = 1, count do
		local at = CFrame.new(0, y, 0) * CFrame.Angles(0, i * 2 * math.pi / count, 0) * CFrame.new(0, 0, -(top + bottom) / 2) * CFrame.Angles(-lean, 0, 0)
		Bloc.part(model, Vector3.new(width, height / math.cos(lean), thickness), at, color, material)
	end
end

-- Sac de toile ouvert : ventre rebondi, col roulé, ficelle nouée, étiquette et graines qui dépassent
function builders.seed(model: Instance)
	-- Le fond, le ventre et l'épaule
	Bloc.cylinder(model, 0.18, 1, CFrame.new(0, -1.78, 0), BAG_DARK, Enum.Material.Fabric)
	Bloc.cylinder(model, 0.28, 1.28, CFrame.new(0, -1.6, 0), BAG, Enum.Material.Fabric)
	Bloc.cylinder(model, 0.55, 1.42, CFrame.new(0, -1.2, 0), BAG, Enum.Material.Fabric)
	Bloc.cylinder(model, 0.25, 1.28, CFrame.new(0, -0.81, 0), BAG, Enum.Material.Fabric)
	Bloc.cylinder(model, 0.2, 1.02, CFrame.new(0, -0.6, 0), BAG, Enum.Material.Fabric)
	-- Plis de la toile
	for _, turn in { 40, 140, 230, 310 } do
		local fold = CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(0, -1.2, -0.7)
		Bloc.part(model, Vector3.new(0.07, 0.75, 0.05), fold * CFrame.Angles(0, 0, math.rad(9)), BAG_DARK, Enum.Material.Fabric)
	end
	-- Col : évasé, avec son ourlet roulé
	ring(model, 14, -0.3, 0.45, 0.36, 0.55, 0.07, BAG, Enum.Material.Fabric)
	ring(model, 14, -0.04, 0.13, 0.57, 0.6, 0.14, BAG_LIGHT, Enum.Material.Fabric)
	-- Ficelle en deux tours, nœud et bouts qui pendent
	for _, y in { -0.5, -0.4 } do
		Bloc.cylinder(model, 0.07, 0.84, CFrame.new(0, y, 0), TIE, Enum.Material.Fabric)
	end
	Bloc.ball(model, 0.2, CFrame.new(0.16, -0.45, -0.42), TIE, Enum.Material.Fabric)
	for _, side in { -1, 1 } do
		Bloc.part(model, Vector3.new(0.06, 0.42, 0.06), CFrame.new(0.16 + side * 0.1, -0.65, -0.55) * CFrame.Angles(math.rad(16), 0, side * math.rad(22)), TIE, Enum.Material.Fabric)
	end
	-- Graines : un tas dans le col
	Bloc.cylinder(model, 0.12, 0.92, CFrame.new(0, -0.17, 0), SEED, Enum.Material.Sand)
	for i = 1, 14 do
		local radius = 0.38 * math.sqrt(i / 14)
		local turn = i * 2.4
		local at = CFrame.new(math.cos(turn) * radius, -0.06 + 0.1 * (1 - i / 14), math.sin(turn) * radius)
		Bloc.ball(model, 0.15, at, if i % 3 == 0 then BAG_LIGHT else SEED)
	end
	-- Étiquette cousue, avec l'épi
	local tag = Bloc.part(model, Vector3.new(0.72, 0.62, 0.06), CFrame.new(0, -1.2, -0.72), CREAM, Enum.Material.Fabric)
	for _, side in { -1, 1 } do
		for _, offset in { -0.22, 0, 0.22 } do
			Bloc.part(model, Vector3.new(0.13, 0.03, 0.02), CFrame.new(offset, -1.2 + side * 0.34, -0.75), TIE)
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 120
	gui.LightInfluence = 1
	gui.Parent = tag
	Icone.draw(gui, "🌾", { position = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(68, 68), pixels = 68 })
end

-- Seau en zinc : douves évasées, cercles, bord roulé, oreilles rivetées et anse à poignée de bois.
-- Anse dans la main, le seau pend dessous.
function builders.can(model: Instance)
	local top, bottom = -0.78, -2.02
	local wide, narrow = 0.74, 0.55
	local height = top - bottom
	local function radius(y: number): number
		return narrow + (wide - narrow) * (y - bottom) / height
	end
	ring(model, 18, (top + bottom) / 2, height, narrow, wide, 0.06, ZINC, Enum.Material.Metal)
	Bloc.cylinder(model, 0.08, narrow * 2, CFrame.new(0, bottom + 0.06, 0), DARK, Enum.Material.Metal)
	for _, y in { bottom + 0.05, bottom + 0.38, top - 0.34 } do
		local r = radius(y) + 0.035
		ring(model, 18, y, 0.09, r - 0.006, r + 0.006, 0.05, DARK, Enum.Material.Metal)
	end
	ring(model, 18, top, 0.11, wide + 0.035, wide + 0.04, 0.13, ZINC_LIGHT, Enum.Material.Metal)
	-- L'eau, avec deux reflets
	local level = top - 0.22
	Bloc.cylinder(model, 0.06, radius(level) * 2 - 0.02, CFrame.new(0, level, 0), WATER, Enum.Material.Glass)
	Bloc.cylinder(model, 0.02, 0.45, CFrame.new(-0.18, level + 0.035, -0.12), FOAM)
	Bloc.cylinder(model, 0.02, 0.18, CFrame.new(0.28, level + 0.035, 0.2), FOAM)
	-- Oreilles et rivets
	for _, side in { -1, 1 } do
		Bloc.part(model, Vector3.new(0.08, 0.3, 0.28), CFrame.new(side * (wide + 0.04), top - 0.1, 0), DARK, Enum.Material.Metal)
		for _, z in { -0.08, 0.08 } do
			Bloc.ball(model, 0.07, CFrame.new(side * (wide + 0.09), top - 0.19, z), ZINC_LIGHT, Enum.Material.Metal)
		end
	end
	-- Anse arrondie, d'une oreille à l'autre, qui passe par la main
	local steps = 10
	local function point(i: number): Vector3
		local angle = math.pi * i / steps
		return Vector3.new(math.cos(angle) * (wide + 0.08), top - 0.04 + math.sin(angle) * (0.04 - top), 0)
	end
	for i = 1, steps do
		local from, to = point(i - 1), point(i)
		Bloc.part(model, Vector3.new(0.08, 0.08, (to - from).Magnitude + 0.04), CFrame.lookAt((from + to) / 2, to), DARK, Enum.Material.Metal)
	end
	local grip = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
	Bloc.cylinder(model, 0.62, 0.22, grip, HANDLE, Enum.Material.Wood)
	for _, x in { -0.33, 0.33 } do
		Bloc.cylinder(model, 0.06, 0.24, CFrame.new(x, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), TIE, Enum.Material.Wood)
	end
end

-- Faucille du fermier : manche verni, virole de laiton et lame courbe à tranchant clair
function builders.sickle(model: Instance)
	Bloc.cylinder(model, 0.9, 0.24, CFrame.new(0, -0.05, 0), HANDLE, Enum.Material.Wood)
	Bloc.ball(model, 0.34, CFrame.new(0, -0.52, 0), TIE, Enum.Material.Wood)
	for _, y in { -0.3, -0.05, 0.2 } do
		Bloc.cylinder(model, 0.06, 0.27, CFrame.new(0, y, 0), TIE, Enum.Material.Fabric)
	end
	Bloc.cylinder(model, 0.18, 0.32, CFrame.new(0, 0.48, 0), SEED, Enum.Material.Metal)
	Bloc.cylinder(model, 0.3, 0.12, CFrame.new(0, 0.68, 0), DARK, Enum.Material.Metal)
	-- Lame : un arc de segments qui s'affine vers la pointe, devant la main
	local radius, steps = 0.78, 12
	local center = Vector3.new(0, 0.82, -radius)
	local function point(i: number): Vector3
		local angle = math.rad(-4 + 230 * i / steps)
		return center + Vector3.new(0, math.sin(angle) * radius, math.cos(angle) * radius)
	end
	for i = 1, steps do
		local from, to = point(i - 1), point(i)
		local width = 0.26 * (1 - 0.75 * (i - 1) / steps)
		local cf = CFrame.lookAt((from + to) / 2, to, center - (from + to) / 2)
		Bloc.part(model, Vector3.new(0.07, width, (to - from).Magnitude + 0.04), cf, STEEL, Enum.Material.Metal)
		Bloc.part(model, Vector3.new(0.04, 0.05, (to - from).Magnitude + 0.04), cf * CFrame.new(0, width / 2, 0), EDGE, Enum.Material.Metal)
	end
end

-- kind : un des outils de Travail.TOOLS, ou "sickle" pour le fermier
function Outils.build(kind: string): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Outil"
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	tool:SetAttribute("Kind", kind)
	local handle = Bloc.part(tool, Vector3.new(0.2, 0.2, 0.2), CFrame.identity, WOOD)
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
