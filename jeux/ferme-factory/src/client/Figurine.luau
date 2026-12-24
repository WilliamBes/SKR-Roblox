-- Une figurine que chaque appareil anime lui-même (personnage, chien, oiseau…) : des articulations, chacune dessinée dans un
-- moule (voir shared/Moule) et ramenée à son pivot. On la pose ensuite en donnant le repère de chaque articulation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)

local Figurine = {}

export type Piece = { part: BasePart, joint: string, offset: CFrame }

-- Leurs grains se verraient à peine sur une figurine : tout est lisse, donc une seule pièce par articulation
local TOUT = { "bois", "metal", "pierre", "terre" }

-- Ajoute à pieces ce que draw dessine pour cette articulation. origin : du repère du dessin à celui de l'articulation ; scale :
-- taille ; shadow : porte-t-elle une ombre ? À éviter sur ce qui est petit
function Figurine.mouler(pieces: { Piece }, parent: Instance, joint: string, key: string, draw: (any) -> (), origin: CFrame, scale: number, shadow: boolean)
	for _, morceau in Formes.moule(key, function(m)
		draw(m.lisse)
	end, nil, TOUT) do
		local part = morceau.part
		part.Name = joint
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = shadow
		if part:IsA("MeshPart") then
			part.Color = Color3.new(1, 1, 1) -- les couleurs sont dans la forme
		end
		part.Size *= scale
		local offset = origin * morceau.centre
		offset = CFrame.new(offset.Position * scale) * offset.Rotation
		part.CFrame = offset
		part.Parent = parent
		table.insert(pieces, { part = part, joint = joint, offset = offset })
	end
end

-- Ajoute à parts et à frames de quoi la poser, pour workspace:BulkMoveTo. joints : le repère de chaque articulation
function Figurine.poser(pieces: { Piece }, joints: { [string]: CFrame }, parts: { BasePart }, frames: { CFrame })
	for _, piece in pieces do
		table.insert(parts, piece.part)
		table.insert(frames, joints[piece.joint] * piece.offset)
	end
end

return Figurine
