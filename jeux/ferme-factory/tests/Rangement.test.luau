local Config = require("../src/shared/Config")
local Rangement = require("../src/shared/Rangement")

local storage = Config.Storage
local halfWidth, halfDepth = storage.zone[1] / 2, storage.zone[2] / 2
local floor = storage.floor.columns * storage.floor.rows
local shelf = storage.shelf.levels * storage.shelf.perLevel

-- Autant d'étagères qu'il en faut pour les caisses gardées, sans dépasser la zone
assert(Rangement.shelfCount(storage, 3) == 0 and Rangement.shelfCount(storage, floor) == 0, "au sol d'abord")
assert(Rangement.shelfCount(storage, floor + 1) == 1 and Rangement.shelfCount(storage, 24) == 3, "une étagère de plus par plateau rempli")
assert(Rangement.shelfCount(storage, 200) == storage.shelf.count, "pas plus que la zone")
for building, branch in storage.shelves do
	for _, info in Config.Trees[building] do
		if info.key == branch then
			for _, capacity in info.values do
				local places = #Rangement.places(storage, Rangement.shelfCount(storage, capacity))
				assert(places >= math.min(capacity, floor + storage.shelf.count * shelf), building .. " : une place par caisse gardée, " .. capacity)
			end
		end
	end
end

-- Le dos des étagères de côté donne sur l'extérieur : leur fond local (+Z tourné) s'éloigne du milieu
for _, at in Rangement.shelves(storage, 5) do
	if at.turn ~= 0 then
		assert(math.sin(math.rad(at.turn)) * at.x > 0, "étagère de côté tournée vers le milieu")
	end
end

-- Les caisses (2,9 de large poignées comprises, 1,9 de profondeur) tiennent dans la zone sans se toucher
for count = 0, 5 do
	local places = Rangement.places(storage, count)
	assert(#places == floor + count * shelf, "places au sol et sur les étagères")
	for i, a in places do
		local turned = a.turn ~= 0
		assert(math.abs(a.x) + (if turned then 0.95 else 1.4) <= halfWidth + 0.05, "dans la largeur")
		assert(math.abs(a.z) + (if turned then 1.4 else 0.95) <= halfDepth + 0.05, "dans la profondeur")
		for j = i + 1, #places do
			local b = places[j]
			if math.abs(a.y - b.y) < 1.9 then
				local wideA, wideB = if turned then 0.95 else 1.4, if b.turn ~= 0 then 0.95 else 1.4
				local deepA, deepB = if turned then 1.4 else 0.95, if b.turn ~= 0 then 1.4 else 0.95
				local apart = math.abs(a.x - b.x) >= wideA + wideB - 0.01 or math.abs(a.z - b.z) >= deepA + deepB - 0.01
				assert(apart, "caisses " .. i .. " et " .. j .. " qui se touchent")
			end
		end
	end
end

-- Une caisse prise laisse un trou : les autres ne bougent pas
local function crate(n: number, rarity: number?): any
	return { item = "wheat", rarity = rarity or 1, n = n, cap = 100 }
end
local shown = Rangement.assign({}, { crate(100), crate(100), crate(40) }, 6)
assert(shown[1].n == 100 and shown[2].n == 100 and shown[3].n == 40 and shown[4] == nil, "dans l'ordre au départ")
shown[1] = nil
shown = Rangement.assign(shown, { crate(100), crate(40) }, 6)
assert(shown[1] == nil and shown[2].n == 100 and shown[3].n == 40, "le trou reste où la caisse a été prise")
shown = Rangement.assign(shown, { crate(10, 3), crate(100), crate(55) }, 6)
assert(shown[1].rarity == 3 and shown[2].n == 100 and shown[3].n == 55, "la nouvelle comble le trou, l'entamée se remplit sur place")
-- Caisses du stockage : c'est le même objet qui garde sa place
local a, b = crate(100), crate(100)
shown = Rangement.assign({ [1] = a, [2] = b }, { b }, 6)
assert(shown[1] == nil and shown[2] == b, "la même caisse garde sa place")
local many = {}
for i = 1, 20 do
	many[i] = crate(100)
end
shown = Rangement.assign({}, many, 6)
assert(#shown == 6, "pas plus que la place montrée")

print("Rangement OK")
