-- L'arc-en-ciel : dans les embruns d'une cascade (voir server/Modeles/Paysage) et au-dessus de la vallée quand la pluie cesse
-- (voir client/ArcEnCiel). Debout sur ses deux pieds, au milieu, on le regarde de l'avant (-Z). À rendre presque transparent.
local Palette = require(script.Parent.Palette)

local Arc = {}

Arc.CLE = "paysage:arc"
Arc.RAYON = 27

local C = Palette.couleurs
local V = Vector3.new
local LARGE = 1.15 -- d'une couleur
local JOUR = V(-0.35, 1, 0.1).Unit -- éclairé pareil partout

function Arc.dessiner(m: any)
	local colors = { C.rouge, C.orange, C.jaune, C.feuille, C.bleuClair, C.violet }
	for k, color in colors do
		local outer, inner = Arc.RAYON - k * LARGE, Arc.RAYON - (k + 1) * LARGE
		for i = 0, 17 do
			local a, b = math.rad(i * 10), math.rad((i + 1) * 10)
			m.lisse:face({
				V(math.cos(a) * inner, math.sin(a) * inner, 0),
				V(math.cos(a) * outer, math.sin(a) * outer, 0),
				V(math.cos(b) * outer, math.sin(b) * outer, 0),
				V(math.cos(b) * inner, math.sin(b) * inner, 0),
			}, V(0, 0, -1), color:Lerp(C.neige, 0.25), JOUR)
		end
	end
end

return Arc
