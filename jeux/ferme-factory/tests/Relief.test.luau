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
local map = Config.Map
local far = map.farmDistance + map.farmDepth / 2
for i, half in { -map.farmSides[1], map.farmSides[2] } do
	local corner = math.deg(math.atan2(half, far)) * (if i == 1 then 1 else -1)
	assert(math.abs(Relief.lisiere(Config, corner) - math.sqrt(half * half + far * far)) < 0.01, "le coin du fond d'une ferme")
end

-- Où l'on marche, où pousse l'herbe
assert(Relief.terre(Config, 300, 0) > 0 and Relief.terre(Config, 700, 0) < 0, "dedans, dehors")
assert(Relief.herbe(Config, 400, 0), "de l'herbe sur une ferme")
assert(not Relief.herbe(Config, Relief.rive(Config, 0) - 1, 0), "pas sur la berge")
local lac = math.rad(135)
local sable = Relief.rive(Config, 135) - 6
assert(not Relief.herbe(Config, math.cos(lac) * sable, math.sin(lac) * sable), "pas sur la plage d'un lac")

local dessin = Relief.dessiner(Config)
assert(dessin == Relief.dessiner(Config), "calculé une seule fois")
local pied, roches = dessin.pied, dessin.roches
assert(#pied == #roches, "un profil par point du pied")
for i, rows in roches do
	assert(#rows == #Relief.COUCHES + 1, "autant de rangs partout")
	for k = 4, Relief.HAUT do
		assert(rows[k][2] >= rows[k - 1][2], `la falaise {i} monte toujours`)
	end
end

-- Les falaises ne sont pas un mur : des pentes, des terrasses, des bastions, et des bords qui changent d'une colonne à l'autre
local pentes, terrasses = 0, 0
for i, p in pied do
	local rows = roches[i]
	local function fond(k: number): number
		return (rows[k][1] - p.x) * p.nx + (rows[k][3] - p.z) * p.nz
	end
	for k = 3, Relief.HAUT - 1 do
		local recul, monte = fond(k + 1) - fond(k), rows[k + 1][2] - rows[k][2]
		if Relief.COUCHES[k] == "paroi" and recul > monte * 0.8 then
			pentes += 1
		elseif Relief.COUCHES[k] == "replat" and recul > 12 then
			terrasses += 1
		end
	end
end
assert(pentes > #pied * 0.5 and terrasses > #pied * 0.2, `des formes variées : {pentes} pentes, {terrasses} terrasses`)

-- Aucune paroi ne se retourne : ses facettes ne se voient que de la vallée
for i, p in pied do
	local j = i % #pied + 1
	if not p.gorge and not pied[j].gorge then
		for k = 3, Relief.HAUT - 1 do
			local a, b, c = roches[i][k], roches[j][k], roches[j][k + 1]
			local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
			local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
			local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
			local size = math.sqrt(nx * nx + ny * ny + nz * nz)
			local vers = (nx * p.nx + nz * p.nz) / math.max(size, 1e-6)
			assert(size < 1 or vers < 0.5 or math.abs(ny) > size * 0.6, `la falaise se retourne vers {math.floor(p.angle)} degrés, rang {k}`)
		end
	end
end

-- Un chalet a du plat sous lui
for _, angle in Config.Relief.chalets do
	local best = Relief.colonne(pied, angle)
	local y = roches[best][Relief.HAUT][2]
	local plates = 0
	for i, p in pied do
		if p.terrasse and math.abs((p.angle - angle + 180) % 360 - 180) < 4 then
			plates += 1
			assert(math.abs(roches[i][Relief.HAUT][2] - y) < 0.01, `le chalet à {angle} degrés penche`)
		end
	end
	assert(plates >= 3, `pas de terrasse pour le chalet à {angle} degrés`)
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
	-- Son torrent : des rangées de trois points, posées de plus en plus bas jusqu'au haut de la chute
	local last = chute.torrent[#chute.torrent]
	assert(#last == 3 and math.abs(last[2][1] - top[1]) < 0.01 and math.abs(last[2][2] - top[2]) < 0.01, `le torrent de la cascade {n} la rejoint`)
	local avant = math.huge
	for _, row in chute.torrent do
		local bas = math.min(row[1][2], row[2][2], row[3][2])
		assert(bas < avant + 0.9, `le torrent de la cascade {n} remonte`)
		avant = bas
	end
	-- Derrière elle, un mur droit : l'eau tombe devant la roche
	if not Config.Relief.chutes[n].gorge then
		local best = Relief.colonne(pied, Config.Relief.chutes[n].angle)
		assert(pied[best].bonds, `la falaise se creuse derrière la cascade {n}`)
		for i = best - 3, best + 3 do
			local p, rows = pied[(i - 1) % #pied + 1], roches[(i - 1) % #pied + 1]
			if p.bonds then
				local devant = (rows[4][1] - foot[1]) * chute.nx + (rows[4][3] - foot[3]) * chute.nz
				assert(devant > 0, `la cascade {n} passe devant la roche`)
			end
		end
	end
end

print("Relief OK")
