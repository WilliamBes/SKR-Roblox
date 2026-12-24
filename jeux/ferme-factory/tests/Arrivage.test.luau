local Arrivage = require("../src/shared/Arrivage")

-- La distance se compte depuis le bord du cercle, et vers le joueur le plus proche
assert(Arrivage.distance(0, 0, 5, { { x = 3, z = 0 } }) == 0, "dedans")
assert(Arrivage.distance(0, 0, 5, { { x = 30, z = 40 } }) == 45, "depuis le bord")
assert(Arrivage.distance(0, 0, 5, { { x = 30, z = 40 }, { x = 0, z = -11 } }) == 6, "le joueur le plus proche")
assert(Arrivage.distance(0, 0, 5, {}) == math.huge, "personne")
assert(Arrivage.distance(0, 0, math.huge, { { x = 30, z = 40 } }) == 0, "partout")

local function zone(rang: number, x: number, rayon: number): Arrivage.Place
	return { rang = rang, x = x, z = 0, rayon = rayon }
end
local zones = { zone(2, 10, 0), zone(1, 500, 0), zone(2, 80, 75), zone(2, 200, 0) }
local joueur = { { x = 0, z = 0 } }

-- Le rang passe avant la distance, puis du plus proche au plus loin
local order = {}
local left = table.clone(zones)
while #left > 0 do
	local i = Arrivage.suivante(left, joueur) :: number
	table.insert(order, table.find(zones, table.remove(left, i) :: any))
end
assert(table.concat(order, ",") == "2,3,1,4", "du plus proche au plus loin : " .. table.concat(order, ","))
assert(Arrivage.suivante({}, joueur) == nil, "plus rien")

-- L'ordre suit le joueur, et celui de la liste sert tant qu'il n'y a personne
assert(Arrivage.suivante({ zones[1], zones[4] }, { { x = 190, z = 0 } }) == 2, "le joueur a bougé")
assert(Arrivage.suivante({ zones[4], zones[1] }, {}) == 1, "personne : l'ordre de la liste")
