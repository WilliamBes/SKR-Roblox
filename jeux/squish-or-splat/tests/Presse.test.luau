-- Tests des tirages, des chances et de la presse.
local Config = require("../src/shared/Config")
local Donnees = require("../src/shared/Donnees")
local Presse = require("../src/shared/Presse")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- Chances affichées avant un achat : le total doit toujours faire 100 %
for power = 0, Config.Upgrades.power.max do
	for _, kind in { "bubble", "jumbo", "party", "golden" } do
		local total = 0
		for _, chance in Presse.baseChances(Config, power, kind) do
			assert(chance >= 0, "chance négative")
			total += chance
		end
		assert(near(total, 1), "total des chances à la puissance " .. power .. " : " .. total)
	end
end

-- Chances de chaque pression, celles du concept
assert(near(Presse.odds(Config, 1, 1) :: number, 1), "1re pression sûre")
assert(near(Presse.odds(Config, 2, 1) :: number, 0.75), "2e pression")
assert(near(Presse.odds(Config, 3, 2) :: number, 0.6), "3e pression")
assert(near(Presse.odds(Config, 4, 3) :: number, 0.45), "4e pression")
assert(Presse.odds(Config, 5, 1) == nil, "pas de 5e pression")
assert(Presse.odds(Config, 2, Config.MaxRarity) == nil, "rareté maximale")
assert(near(Presse.odds(Config, 2, 1, nil, true) :: number, 0.85), "chance améliorée")
assert(near(Presse.odds(Config, 2, 1, "jelly", true) :: number, 0.95), "jamais plus que le maximum")

-- Le tirage suit les chances
assert(Presse.draw({ 0.5, 0.3, 0.2 }, 0) == 1, "tirage bas")
assert(Presse.draw({ 0.5, 0.3, 0.2 }, 0.79) == 2, "tirage milieu")
assert(Presse.draw({ 0.5, 0.3, 0.2 }, 0.999999) == 3, "tirage haut")
assert(Presse.draw({ 1, 0, 0 }, 0.9999999) == 1, "chance nulle jamais tirée")

-- Trois blocs différents, un cadeau servi en premier
local data = Donnees.new(Config)
table.insert(data.gifts, "golden")
local blocks = Presse.offer(Config, data, 0, math.random)
local golden = false
for _, block in blocks do
	golden = golden or block.kind == "golden"
	assert(block.family <= Config.FamiliesStart, "seulement les familles du départ")
end
assert(#blocks == 3 and golden and #data.gifts == 0, "bloc offert servi")
data.rebirths = 9
for _ = 1, 200 do
	for _, block in Presse.offer(Config, data, 0, math.random) do
		assert(block.family >= 1 and block.family <= Config.Families, "famille existante")
		assert(block.kind ~= "party", "pas de bloc de fête en semaine")
	end
end
assert(Presse.weekend(1798243200) == true and Presse.weekend(1798416000) == false, "samedi 26 décembre 2026, puis lundi")

local toy = Presse.first(Config, 0, { kind = "rich", family = 1 }, function()
	return Config.Secret.chance -- le plus bas tirage qui ne donne pas le jouet secret
end)
assert(toy.r == 1 and near(toy.v, 1.5), "bloc riche")
Presse.up(Config, toy)
assert(toy.r == 2 and near(toy.v, 3), "réussite : une rareté de plus, deux fois plus de gains")
Presse.flatten(Config, toy)
assert(toy.flat and near(toy.v, 0.75), "crêpe : quatre fois moins")
assert(Presse.duration(Config, 99) < Presse.duration(Config, 0), "la vitesse raccourcit la pression")

assert(near(Presse.reach(Config, 1), 1) and near(Presse.reach(Config, 3), 0.45), "chance d'aller au bout")

print("Presse OK")
