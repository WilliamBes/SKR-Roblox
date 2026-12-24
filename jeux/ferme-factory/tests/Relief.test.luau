local Config = require("../src/shared/Config")
local Relief = require("../src/shared/Relief")

-- La carte garde sa place : la rivière passe derrière les fermes et le village, les falaises derrière la rivière
for angle = 0, 359 do
	local rive = Relief.rive(Config, angle)
	assert(rive > Relief.lisiere(Config, angle) + 25, `la rivière mord sur une ferme à {angle} degrés`)
	assert(Relief.base(Config, angle) > rive + 20, `la rivière est trop étroite à {angle} degrés`)
	assert(rive < Config.Map.limit - 5, "le sol porte jusqu'à la rive")
end
assert(math.abs(Relief.lisiere(Config, 0) - (Config.Map.farmDistance + Config.Map.farmDepth / 2)) < 0.01, "le fond d'une ferme")
assert(math.abs(Relief.lisiere(Config, 45) - Relief.lisiere(Config, 135)) < 0.01, "les quatre coins se ressemblent")

-- Où l'on marche, où pousse l'herbe
assert(Relief.terre(Config, 300, 0) > 0 and Relief.terre(Config, 700, 0) < 0, "dedans, dehors")
assert(Relief.herbe(Config, 400, 0), "de l'herbe sur une ferme")
assert(not Relief.herbe(Config, Relief.rive(Config, 0) - 1, 0), "pas sur la berge")
local lac = math.rad(135)
local sable = Relief.rive(Config, 135) - 6
assert(not Relief.herbe(Config, math.cos(lac) * sable, math.sin(lac) * sable), "pas sur la plage d'un lac")

-- Une courbe passe par ses points et fait le tour
local courbe = { { 10, 1 }, { 100, 3 }, { 300, 5 } }
assert(Relief.courbe(courbe, 100) == 3 and Relief.courbe(courbe, 370) == 1, "aux points")
local milieu = Relief.courbe(courbe, 335)
assert(math.abs(milieu - 3) < 0.01, "entre le dernier et le premier")

-- Les tirages d'une même graine sont toujours les mêmes : tout le monde voit les mêmes montagnes
local a, b = Relief.hasard(4), Relief.hasard(4)
for _ = 1, 20 do
	local x = a()
	assert(x == b() and x > 0 and x < 1, "tirage")
end

local dessin = Relief.dessiner(Config)
assert(dessin == Relief.dessiner(Config), "calculé une seule fois")
assert(#dessin.pied == #dessin.profils, "un profil par point du pied")
for i, rows in dessin.profils do
	assert(#rows == #Relief.COUCHES + 1, "autant de rangs partout")
	for k = 4, 14 do
		assert(rows[k][2] >= rows[k - 1][2], `la falaise {i} monte toujours`)
	end
end

-- Sommets : plus hauts que les falaises, et la chaîne se referme
for _, chaine in { dessin.massif, dessin.lointain } do
	local plus = 0
	for _, line in chaine do
		assert(line[1] == line[#line], "la chaîne fait le tour")
		for _, point in line do
			plus = math.max(plus, point.y)
			assert(point.y == point.y and math.abs(point.x) < 2048 and math.abs(point.z) < 2048, "une pièce ne dépasse pas 2048 studs")
		end
	end
	assert(plus > 400, "de grands sommets")
end

-- Les cascades descendent de la montagne jusqu'à l'eau
assert(#dessin.chutes == #Config.Relief.chutes, "toutes les cascades")
for n, chute in dessin.chutes do
	for i = 2, #chute.points do
		assert(chute.points[i][2] < chute.points[i - 1][2] + 1.6, `la cascade {n} descend`)
	end
	local top, foot = chute.points[1], chute.points[#chute.points]
	assert(top[2] > 30 and math.abs(foot[2] - Config.Relief.eau) < 1, `la cascade {n} tombe dans l'eau`)
	assert(Relief.terre(Config, foot[1], foot[3]) < -15, `la cascade {n} tombe derrière la rivière`)
	local last = chute.torrent[#chute.torrent]
	assert(last[1] == top[1] and last[2] == top[2], "son torrent la rejoint")
end

print("Relief OK")
