local Config = require("../src/shared/Config")
local Sommets = require("../src/shared/Sommets")

local function depart(_angle: number): (number, number)
	return 640, 70
end

for nom, graine in { massif = 5, lointain = 9 } do
	local reglage = (Config.Relief :: any)[nom]
	local grid = Sommets.chaine(reglage, graine, depart)
	assert(#grid == reglage.rangs + 2, "autant de rangs que demandé")
	for _, line in grid do
		assert(#line == reglage.colonnes + 1 and line[1] == line[#line], "la chaîne fait le tour")
	end

	-- Toujours la même
	local encore = Sommets.chaine(reglage, graine, depart)
	for k, line in grid do
		for i, p in line do
			local q = encore[k][i]
			assert(p.x == q.x and p.y == q.y and p.z == q.z and p.pli == q.pli, "les mêmes montagnes pour tous")
		end
	end

	-- Aucune maille ne se retourne : on verrait le ciel à travers la montagne
	local function endroit(p: any, q: any, r: any): boolean
		return (q.z - p.z) * (r.x - q.x) - (q.x - p.x) * (r.z - q.z) > 0
	end
	for k = 1, #grid - 1 do
		for i = 1, #grid[1] - 1 do
			local a, b, c, d = grid[k][i], grid[k][i + 1], grid[k + 1][i + 1], grid[k + 1][i]
			local bien = if a.pli then endroit(a, b, c) and endroit(a, c, d) else endroit(a, b, d) and endroit(b, c, d)
			assert(bien, `{nom} : la maille {k}, {i} se retourne`)
		end
	end

	-- Chaque sommet a sa pointe, à sa hauteur
	local pointes = 0
	for _, pic in reglage.sommets do
		local x, z = math.cos(math.rad(pic[1])) * pic[2], math.sin(math.rad(pic[1])) * pic[2]
		for _, line in grid do
			for i = 1, #line - 1 do
				local p = line[i]
				if math.abs(p.x - x) < 0.5 and math.abs(p.z - z) < 0.5 and math.abs(p.y - pic[3]) < 2 then
					pointes += 1
				end
			end
		end
	end
	assert(pointes >= #reglage.sommets * 0.8, `{nom} : {pointes} pointes sur {#reglage.sommets}`)
end

-- Aucun trait ne descend du sommet à la vallée : sous chaque pointe, toutes les descentes tournent ou changent de pente
local reglage = Config.Relief.massif
local grid = Sommets.chaine(reglage, 5, depart)
for k = 7, #grid - 1 do
	for i = 1, #grid[1] - 1 do
		local top = grid[k][i]
		if top.y > 330 then
			local x, y, z = top.x, top.y, top.z
			local col, fin, ecart = i, top, 0
			local suite = {}
			for row = k - 1, 4, -1 do
				-- Le coin d'en dessous le plus proche
				local best, near = 1, math.huge
				for c = col - 1, col + 1 do
					local p = grid[row][(c - 1) % (#grid[1] - 1) + 1]
					local d = (p.x - fin.x) ^ 2 + (p.z - fin.z) ^ 2
					if d < near then
						best, near = (c - 1) % (#grid[1] - 1) + 1, d
					end
				end
				col = best
				fin = grid[row][col]
				table.insert(suite, fin)
			end
			local vx, vy, vz = fin.x - x, fin.y - y, fin.z - z
			local length = math.sqrt(vx * vx + vy * vy + vz * vz)
			for _, p in suite do
				local wx, wy, wz = p.x - x, p.y - y, p.z - z
				local cx, cy, cz = wy * vz - wz * vy, wz * vx - wx * vz, wx * vy - wy * vx
				ecart = math.max(ecart, math.sqrt(cx * cx + cy * cy + cz * cz) / length)
			end
			assert(ecart > 20, `un trait descend tout droit depuis le sommet à {math.floor(top.angle)} degrés`)
		end
	end
end

print("Sommets OK")
