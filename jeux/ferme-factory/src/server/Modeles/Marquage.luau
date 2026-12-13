-- Zone de chargement ou de déchargement : une estrade basse en planches, dont les quatre coins sont
-- marqués en jaune.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Marquage = {}

local C = Palette.couleurs

local CORNER = 1.6 -- longueur d'une branche de coin
local LINE = 0.45 -- largeur d'une branche de coin

-- cf : au sol, au centre de la zone. Renvoie une pièce invisible qui porte le panneau et les invites.
function Marquage.build(parent: Instance, cf: CFrame, width: number, depth: number): Part
	local model = Bloc.model(parent, "Marquage")
	local function piece(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?)
		Bloc.ghost(Bloc.part(model, size, cf * at, color, material))
	end
	-- Planches voisines, de teintes différentes et un peu décalées
	local count = math.clamp(math.round(width / 1.8), 3, 8)
	local plank = width / count
	for i = 1, count do
		local x = -width / 2 + (i - 0.5) * plank
		local tint = C.boisClair:Lerp(C.bois, (i * 5 % 4) / 3)
		piece(Vector3.new(plank - 0.08, 0.2, depth - (i * 7 % 3) * 0.12), CFrame.new(x, 0.1, 0), tint, Enum.Material.Wood)
	end
	for _, sideX in { -1, 1 } do
		for _, sideZ in { -1, 1 } do
			local x, z = sideX * width / 2, sideZ * depth / 2
			piece(Vector3.new(CORNER, 0.14, LINE), CFrame.new(x - sideX * CORNER / 2, 0.19, z - sideZ * LINE / 2), C.jaune)
			piece(Vector3.new(LINE, 0.14, CORNER - LINE), CFrame.new(x - sideX * LINE / 2, 0.19, z - sideZ * (CORNER + LINE) / 2), C.jaune)
		end
	end

	local pad = Bloc.ghost(Bloc.part(model, Vector3.new(width, 0.2, depth), cf * CFrame.new(0, 0.2, 0), C.jaune))
	pad.Transparency = 1
	return pad
end

-- Zone marquée avec son panneau et son invite, réservée au propriétaire de la ferme.
-- size : { largeur, profondeur }
function Marquage.zone(parent: Instance, cf: CFrame, size: { number }, sign: string, icon: string, prompt: string): (Part, ProximityPrompt)
	local pad = Marquage.build(parent, cf, size[1], size[2])
	Bloc.sign(pad, sign, 5.5, icon)
	local press = Bloc.prompt(pad, prompt, "Action")
	press.MaxActivationDistance = 10
	press:SetAttribute("FarmOnly", true)
	return pad, press
end

return Marquage
