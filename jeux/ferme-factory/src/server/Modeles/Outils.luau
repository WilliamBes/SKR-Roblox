-- Ce que le joueur tient dans la main : houe, sac de graines ou seau.
-- Positions depuis la main, bras tendu : -Z vers l'avant, +Y vers le haut.
local Bloc = require(script.Parent.Bloc)

local Outils = {}

local WOOD = Color3.fromRGB(150, 102, 62)
local METAL = Color3.fromRGB(150, 156, 166)
local DARK = Color3.fromRGB(85, 90, 100)
local BAG = Color3.fromRGB(205, 175, 120)
local TIE = Color3.fromRGB(120, 82, 52)
local LEAF = Color3.fromRGB(90, 170, 60)
local WATER = Color3.fromRGB(90, 175, 235)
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

function builders.seed(model: Instance)
	Bloc.ball(model, 1.3, CFrame.new(0, -0.85, 0), BAG, Enum.Material.Fabric)
	Bloc.cylinder(model, 0.5, 0.6, CFrame.new(0, -0.15, 0), BAG, Enum.Material.Fabric)
	Bloc.cylinder(model, 0.14, 0.72, CFrame.new(0, -0.22, 0), TIE, Enum.Material.Fabric)
	Bloc.ball(model, 0.3, CFrame.new(0.15, 0.15, 0), LEAF)
end

-- Anse dans la main, le seau pend dessous
function builders.can(model: Instance)
	Bloc.part(model, Vector3.new(0.6, 0.14, 0.14), CFrame.new(0, 0, 0), DARK, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		Bloc.part(model, Vector3.new(0.1, 0.8, 0.1), CFrame.new(side * 0.48, -0.3, 0) * CFrame.Angles(0, 0, side * math.rad(32)), DARK, Enum.Material.Metal)
	end
	Bloc.cylinder(model, 1.1, 1.35, CFrame.new(0, -1.2, 0), METAL, Enum.Material.Metal)
	for _, y in { -1.65, -0.7 } do
		Bloc.cylinder(model, 0.14, 1.45, CFrame.new(0, y, 0), DARK, Enum.Material.Metal)
	end
	Bloc.cylinder(model, 0.06, 1.15, CFrame.new(0, -0.61, 0), WATER, Enum.Material.Glass)
end

-- kind : un des outils de Travail.TOOLS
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
