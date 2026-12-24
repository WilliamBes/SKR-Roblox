-- Une boucle fermée et lisse, qui passe par des points { x, z } : la ronde des canards. Module pur.
local Ronde = {}

export type Boucle = { points: { { number } }, along: { number }, length: number }

local FINESSE = 8 -- morceaux entre deux points

-- La boucle qui passe par ces points, dans l'ordre (courbe de Catmull-Rom)
function Ronde.new(spots: { { number } }): Boucle
	local n = #spots
	local points, along, length = {}, {}, 0
	for i = 1, n do
		local a, b, c, d = spots[(i - 2) % n + 1], spots[i], spots[i % n + 1], spots[(i + 1) % n + 1]
		for k = 0, FINESSE - 1 do
			local t = k / FINESSE
			local point = {}
			for axis = 1, 2 do
				local p0, p1, p2, p3 = a[axis], b[axis], c[axis], d[axis]
				point[axis] = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ^ 2 + (3 * p1 - p0 - 3 * p2 + p3) * t ^ 3)
			end
			local last = points[#points]
			if last then
				length += math.sqrt((point[1] - last[1]) ^ 2 + (point[2] - last[2]) ^ 2)
			end
			table.insert(points, point)
			table.insert(along, length)
		end
	end
	local first, last = points[1], points[#points]
	length += math.sqrt((first[1] - last[1]) ^ 2 + (first[2] - last[2]) ^ 2)
	return { points = points, along = along, length = length }
end

-- Le point à cette distance du départ (elle peut dépasser un tour), et la direction où l'on va, { x, z } de longueur 1
function Ronde.at(loop: Boucle, distance: number): (number, number, number, number)
	local d = distance % loop.length
	local low, high = 1, #loop.points
	while low < high do
		local middle = (low + high + 1) // 2
		if loop.along[middle] <= d then
			low = middle
		else
			high = middle - 1
		end
	end
	local a, b = loop.points[low], loop.points[low % #loop.points + 1]
	local to = loop.along[low + 1] or loop.length
	local size = math.max(to - loop.along[low], 1e-6)
	local t = math.clamp((d - loop.along[low]) / size, 0, 1)
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local norm = math.max(math.sqrt(dx * dx + dz * dz), 1e-6)
	return a[1] + dx * t, a[2] + dz * t, dx / norm, dz / norm
end

-- Avancer par à-coups : pendant move secondes on parcourt stride, puis on s'arrête pause secondes. Renvoie la distance
-- parcourue depuis le début et l'élan, de 0 à l'arrêt à 1 au plus vite
function Ronde.advance(seconds: number, move: number, pause: number, stride: number): (number, number)
	local turn = math.floor(seconds / (move + pause))
	local t = math.clamp((seconds - turn * (move + pause)) / move, 0, 1)
	return (turn + t * t * (3 - 2 * t)) * stride, 4 * t * (1 - t)
end

return Ronde
