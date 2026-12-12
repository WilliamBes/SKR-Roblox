-- Zone de chargement ou de déchargement, façon marquage de quai : dalle de béton, cadre jaune et
-- hachures blanches en biais.
local Bloc = require(script.Parent.Bloc)

local Marquage = {}

local CONCRETE = Color3.fromRGB(128, 130, 132)
local YELLOW = Color3.fromRGB(245, 196, 40)
local WHITE = Color3.fromRGB(232, 232, 226)

local LINE = 0.45 -- largeur du cadre
local HATCH = 0.3 -- largeur d'une hachure
local STEP = 2 -- écart entre deux hachures

-- cf : au sol, au centre de la zone. Renvoie une pièce invisible qui porte le panneau et les invites.
function Marquage.build(parent: Instance, cf: CFrame, width: number, depth: number): Part
	local model = Bloc.model(parent, "Marquage")
	local function piece(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?)
		Bloc.ghost(Bloc.part(model, size, cf * at, color, material))
	end
	piece(Vector3.new(width, 0.2, depth), CFrame.new(0, 0.1, 0), CONCRETE, Enum.Material.Concrete)
	for _, side in { -1, 1 } do
		piece(Vector3.new(width, 0.06, LINE), CFrame.new(0, 0.22, side * (depth - LINE) / 2), YELLOW)
		piece(Vector3.new(LINE, 0.06, depth - LINE * 2), CFrame.new(side * (width - LINE) / 2, 0.22, 0), YELLOW)
	end
	-- Chaque hachure suit z = x + shift, coupée aux bords intérieurs du cadre
	local halfWidth, halfDepth = width / 2 - LINE - 0.3, depth / 2 - LINE - 0.3
	for shift = -(halfWidth + halfDepth) + STEP / 2, halfWidth + halfDepth, STEP do
		local from = math.max(-halfWidth, -halfDepth - shift)
		local to = math.min(halfWidth, halfDepth - shift)
		if to - from > 0.6 then
			local middle = (from + to) / 2
			local at = CFrame.new(middle, 0.21, middle + shift) * CFrame.Angles(0, math.rad(45), 0)
			piece(Vector3.new(HATCH, 0.04, (to - from) * math.sqrt(2)), at, WHITE)
		end
	end

	local pad = Bloc.ghost(Bloc.part(model, Vector3.new(width, 0.2, depth), cf * CFrame.new(0, 0.2, 0), YELLOW))
	pad.Transparency = 1
	return pad
end

return Marquage
