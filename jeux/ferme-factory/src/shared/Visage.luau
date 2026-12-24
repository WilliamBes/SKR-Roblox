-- Le visage commun aux personnages (voir direction-artistique.md), dessiné dans un moule (voir Moule) avec le reste de la tête : il
-- ne coûte aucune pièce. Sert au serveur (marchands du village) comme au client (employés, villageois). Il regarde vers -Z.
local Palette = require(script.Parent.Palette)

local Visage = {}

export type Options = {
	moustache: boolean?,
	cheveux: Color3?, -- sourcils et moustache
	peau: Color3?,
	dodo: boolean?, -- les yeux fermés
}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local BLANC = Color3.new(1, 1, 1)

Visage.TETE = V(1.8, 1.72, 1.6) -- taille de la tête d'un adulte

-- Œil ovale noir à deux reflets. cf : sur la surface de la tête, face vers -Z.
function Visage.oeil(couche: any, cf: CFrame, echelle: number?)
	local s = echelle or 1
	couche:pastille(0.3 * s, 0.4 * s, cf * CF(0, 0, -0.02), C.encre, 14)
	couche:pastille(0.12 * s, 0.14 * s, cf * CF(0.05 * s, 0.08 * s, -0.035), BLANC, 10)
	couche:pastille(0.06 * s, 0.06 * s, cf * CF(-0.05 * s, -0.09 * s, -0.035), BLANC, 8)
end

-- Tête carrée et son visage : yeux, sourcils, joues, nez, sourire à dents, oreilles. couche : celle du moule où la dessiner ;
-- tete : centre de la tête. Cheveux et chapeau restent à l'appelant.
function Visage.humain(couche: any, tete: CFrame, options: Options?)
	local o: Options = options or {}
	local skin = o.peau or C.peau
	local hair = o.cheveux or C.cheveux
	local function bloc(size: Vector3, cf: CFrame, color: Color3, arete: number)
		couche:pave(size, cf, color, { arete = arete, uni = true })
	end
	bloc(Visage.TETE, tete, skin, 0.17)
	local face = tete * CF(0, 0, -Visage.TETE.Z / 2 - 0.01)
	for _, side in { -1, 1 } do
		if o.dodo then
			bloc(V(0.34, 0.07, 0.05), face * CF(side * 0.4, 0, 0), C.encre, 0.02)
		else
			Visage.oeil(couche, face * CF(side * 0.4, 0.02, 0), 1.05)
		end
		bloc(V(0.36, 0.1, 0.07), face * CF(side * 0.42, 0.4, 0) * CFrame.Angles(0, 0, -side * 0.1) * CF(0, 0.02, 0), Palette.sombre(hair, 0.25), 0.025)
		couche:pastille(0.3, 0.18, face * CF(side * 0.6, -0.27, -0.012), skin:Lerp(C.rose, 0.65), 12)
		if o.moustache then
			bloc(V(0.42, 0.22, 0.16), face * CF(side * 0.19, -0.36, -0.03) * CFrame.Angles(0, 0, side * 0.12), hair, 0.05)
		end
		bloc(V(0.16, 0.42, 0.34), tete * CF(side * 0.94, -0.08, 0.05), skin, 0.05)
	end
	bloc(V(0.24, 0.2, 0.16), face * CF(0, -0.17, -0.04), skin:Lerp(C.rose, 0.4), 0.06)
	couche:pastille(0.44, 0.34, face * CF(0, -0.5, -0.016), Palette.sombre(C.rouge, 0.6), 14)
	bloc(V(0.26, 0.07, 0.03), face * CF(0, -0.5, -0.02), BLANC, 0.01)
end

return Visage
