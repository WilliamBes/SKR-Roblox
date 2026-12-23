-- Un convoyeur posé au sol : deux longerons en bois, un tapis sombre à flèches jaunes et des rouleaux aux coudes.
-- On marche et on roule par-dessus. Ce qu'il porte est dessiné par chaque appareil (client/Convoyeurs).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)

local Convoyeur = {}

local C = Palette.couleurs
local WOOD = Enum.Material.Wood
local METAL = Enum.Material.Metal
local RAIL = 0.35 -- largeur d'un longeron
local ARROW = 9 -- écart entre deux flèches

-- base : repère de la ferme ; path : points { x, z } au sol
function Convoyeur.build(parent: Instance, base: CFrame, path: { { number } }): Model
	local model = Bloc.model(parent, "Convoyeur")
	local width, height = Config.BeltLook.width, Config.BeltLook.height
	local function piece(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		Bloc.ghost(Bloc.part(model, size, cf, color, material))
	end
	for i = 1, #path - 1 do
		local from = Vector3.new(path[i][1], 0, path[i][2])
		local to = Vector3.new(path[i + 1][1], 0, path[i + 1][2])
		local length = (to - from).Magnitude
		-- Repère du tronçon : son milieu, l'avant vers l'arrivée
		local middle = base * CFrame.lookAt(from:Lerp(to, 0.5), to)
		-- Le tapis dépasse au coude pour ne pas laisser de trou ; un rien plus bas à chaque tronçon : pas de
		-- faces confondues
		piece(Vector3.new(width, height, length + width), middle * CFrame.new(0, height / 2 - i * 0.01, 0), C.boisSombre)
		for _, side in { -1, 1 } do
			local x = side * (width + RAIL) / 2
			piece(Vector3.new(RAIL, height + 0.2, length - width), middle * CFrame.new(x, (height + 0.2) / 2, 0), C.boisClair, WOOD)
			for j = 0, math.floor((length - width) / 12) do
				local z = -length / 2 + width / 2 + 1 + j * 12
				piece(Vector3.new(RAIL + 0.16, height + 0.34, 0.5), middle * CFrame.new(x, (height + 0.34) / 2, z), C.fer, METAL)
			end
		end
		for j = 0, math.floor((length - ARROW / 2) / ARROW) do
			local tip = middle * CFrame.new(0, height, length / 2 - ARROW / 2 - j * ARROW)
			for _, side in { -1, 1 } do
				piece(Vector3.new(0.9, 0.06, 0.24), tip * CFrame.Angles(0, side * math.rad(-40), 0) * CFrame.new(side * 0.4, 0, 0), C.jaune)
			end
		end
	end
	-- Un cadre jaune à chaque bout : l'entrée et la sortie du tapis
	for _, spot in { path[1], path[#path] } do
		local other = if spot == path[1] then path[2] else path[#path - 1]
		local at = Vector3.new(spot[1], 0, spot[2])
		local frame = base * CFrame.lookAt(at, Vector3.new(other[1], 0, other[2]))
		piece(Vector3.new(width + 2 * RAIL + 0.2, height + 0.3, 0.4), frame * CFrame.new(0, (height + 0.3) / 2, width / 2 + 0.1), C.jaune, WOOD)
	end
	return model
end

return Convoyeur
