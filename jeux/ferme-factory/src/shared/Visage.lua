-- Le visage commun aux personnages et aux animaux (voir direction-artistique.md). Sert au serveur
-- (personnages du village) comme au client (le fermier).
--
-- Chaque fonction crée des pièces ancrées, sans collision, déjà placées, et les passe à « poser » :
-- à l'appelant de leur donner un parent. Les visages regardent vers -Z.
local Formes = require(script.Parent.Formes)
local Palette = require(script.Parent.Palette)

local Visage = {}

export type Poser = (part: BasePart) -> ()
export type Options = {
	moustache: boolean?,
	cheveux: Color3?, -- sourcils et moustache
	peau: Color3?,
}

local C = Palette.couleurs

Visage.TETE = Vector3.new(1.8, 1.72, 1.6) -- taille de la tête d'un adulte

local function place(part: BasePart, size: Vector3, cf: CFrame, color: Color3): BasePart
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	return part
end

-- Petit volume à arête cassée, sans ombre peinte
local function bloc(poser: Poser, size: Vector3, cf: CFrame, color: Color3, arete: number): BasePart
	local part = Formes.boite(size, { arete = arete, uni = true })
	local result = place(part, if part:IsA("MeshPart") then part.Size else size, cf, color)
	poser(result)
	return result
end

-- Disque plat posé sur une surface. cf : sur la surface, face vers -Z.
function Visage.pastille(poser: Poser, width: number, height: number, cf: CFrame, color: Color3, transparency: number?): BasePart
	local part = place(Formes.pastille(), Vector3.new(width, height, 0.04), cf, color)
	part.Transparency = transparency or 0
	poser(part)
	return part
end

-- Œil ovale noir à deux reflets. cf : sur la surface de la tête, face vers -Z.
function Visage.oeil(poser: Poser, cf: CFrame, echelle: number?)
	local s = echelle or 1
	Visage.pastille(poser, 0.3 * s, 0.4 * s, cf, C.encre)
	Visage.pastille(poser, 0.12 * s, 0.14 * s, cf * CFrame.new(0.05 * s, 0.08 * s, -0.02), Color3.new(1, 1, 1))
	Visage.pastille(poser, 0.06 * s, 0.06 * s, cf * CFrame.new(-0.05 * s, -0.09 * s, -0.02), Color3.new(1, 1, 1))
end

-- Tête carrée et son visage : yeux, sourcils, joues, nez, sourire à dents, oreilles.
-- tete : centre de la tête. Cheveux et chapeau restent à l'appelant. Renvoie la tête.
function Visage.humain(poser: Poser, tete: CFrame, options: Options?): BasePart
	local o: Options = options or {}
	local skin = o.peau or C.peau
	local hair = o.cheveux or C.cheveux
	local head = bloc(poser, Visage.TETE, tete, skin, 0.17)
	head.CastShadow = true
	local face = tete * CFrame.new(0, 0, -Visage.TETE.Z / 2 - 0.01)
	for _, side in { -1, 1 } do
		Visage.oeil(poser, face * CFrame.new(side * 0.4, 0.02, 0), 1.05)
		bloc(poser, Vector3.new(0.36, 0.1, 0.07), face * CFrame.new(side * 0.42, 0.4, 0) * CFrame.Angles(0, 0, -side * 0.1) * CFrame.new(0, 0.02, 0), Palette.sombre(hair, 0.25), 0.025)
		Visage.pastille(poser, 0.3, 0.18, face * CFrame.new(side * 0.6, -0.27, 0.005), C.rose, 0.35)
		if o.moustache then
			bloc(poser, Vector3.new(0.42, 0.22, 0.16), face * CFrame.new(side * 0.19, -0.36, -0.03) * CFrame.Angles(0, 0, side * 0.12), hair, 0.05)
		end
		bloc(poser, Vector3.new(0.16, 0.42, 0.34), tete * CFrame.new(side * 0.94, -0.08, 0.05), skin, 0.05)
	end
	bloc(poser, Vector3.new(0.24, 0.2, 0.16), face * CFrame.new(0, -0.17, -0.04), skin:Lerp(C.rose, 0.4), 0.06)
	Visage.pastille(poser, 0.44, 0.34, face * CFrame.new(0, -0.5, 0.004), Palette.sombre(C.rouge, 0.6))
	bloc(poser, Vector3.new(0.26, 0.07, 0.03), face * CFrame.new(0, -0.5, -0.02), Color3.new(1, 1, 1), 0.01)
	return head
end

return Visage
