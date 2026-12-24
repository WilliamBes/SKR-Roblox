-- De quoi dessiner un pays toujours pareil : bruits doux, tirages rejouables, courbes qui font le tour. Module pur.
local Hasard = {}

-- De 0 à 1, sans à-coup au départ ni à l'arrivée
local function doux(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end
Hasard.doux = doux

-- Bruit doux entre -1 et 1
function Hasard.bruit(x: number, y: number, z: number?): number
	return math.clamp(math.noise(x, y, z or 0) * 1.5, -1, 1)
end

-- Tirages toujours pareils pour une même graine, entre 0 et 1
function Hasard.tirage(graine: number): () -> number
	local etat = graine * 7919 % 2147483646 + 1
	return function()
		etat = etat * 48271 % 2147483647
		return etat / 2147483647
	end
end

-- Valeur d'une courbe { { angle, valeur }, ... } rangée par angle : elle glisse en douceur d'un point au suivant, et fait le tour
function Hasard.courbe(points: { { number } }, angle: number): number
	local count = #points
	local at = angle % 360
	if at < points[1][1] then
		at += 360
	end
	for i = 1, count do
		local from, to = points[i], points[i % count + 1]
		local stop = if i == count then to[1] + 360 else to[1]
		if at <= stop then
			return from[2] + (to[2] - from[2]) * doux((at - from[1]) / (stop - from[1]))
		end
	end
	return points[count][2]
end

return Hasard
