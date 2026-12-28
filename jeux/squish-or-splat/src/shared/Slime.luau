-- Bataille de slime : qui l'on vise, combien de temps la boule vole et qui elle touche. Module pur : positions au sol en x et z.
-- L'écran s'en sert pour montrer la cible, le serveur pour décider.
local Slime = {}

export type Spot = { id: any, x: number, z: number }

-- Joueur visé depuis (x, z) dans la direction unitaire (dx, dz) : proche et bien en face. nil : personne.
function Slime.aim(config: any, x: number, z: number, dx: number, dz: number, others: { Spot }): Spot?
	local best, bestScore = nil, math.huge
	for _, spot in others do
		local tx, tz = spot.x - x, spot.z - z
		local distance = math.sqrt(tx * tx + tz * tz)
		if distance <= config.Slime.reach then
			local facing = if distance < 1 then 1 else (tx * dx + tz * dz) / distance
			local score = distance * (2 - facing)
			if facing >= config.Slime.cone and score < bestScore then
				best, bestScore = spot, score
			end
		end
	end
	return best
end

-- Secondes de vol pour cette distance
function Slime.flight(config: any, distance: number): number
	return math.clamp(distance / config.Slime.speed, config.Slime.flight[1], config.Slime.flight[2])
end

-- Joueurs éclaboussés quand la boule tombe en (x, z)
function Slime.splashed(config: any, x: number, z: number, others: { Spot }): { Spot }
	local list = {}
	for _, spot in others do
		if (spot.x - x) ^ 2 + (spot.z - z) ^ 2 <= config.Slime.radius ^ 2 then
			table.insert(list, spot)
		end
	end
	return list
end

return Slime
