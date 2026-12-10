local Champ = require("../src/shared/Champ")

local plot = Champ.newPlot(8)
assert(#plot == 64 and plot[1].s == Champ.DIRT, "parcelle de 64 cases en terre")

local cell = plot[1]
assert(not Champ.plant(cell, 1, 0, 30, 2), "pas de graine sur de la terre non labourée")
assert(Champ.hoe(cell) and not Champ.hoe(cell), "on ne laboure qu'une fois")
assert(Champ.plant(cell, 2, 100, 30, 2), "plantée")
assert(cell.t == 160, "sans eau : deux fois plus long")
assert(Champ.needsWater(cell, 100), "elle attend de l'eau")
assert(Champ.water(cell, 100, 2) and cell.t == 130, "arrosée : 30 s")
assert(not Champ.water(cell, 101, 2), "une seule fois")
assert(Champ.harvest(cell, 129) == nil, "pas encore mûre")
assert(Champ.harvest(cell, 130) == 2, "récolte la rareté de la graine")
assert(cell.s == Champ.DIRT, "la case redevient de la terre")

-- Arrosée à mi-pousse : seul le temps restant est divisé
Champ.hoe(cell)
Champ.plant(cell, 1, 0, 30, 2)
Champ.water(cell, 30, 2)
assert(cell.t == 45, "il restait 30 s, il en reste 15")

assert(#Champ.area(1, 8, 1) == 1, "houe de base : une case")
local area = Champ.area(64, 8, 2)
assert(#area == 4 and area[1] == 55 and area[4] == 64, "au bord, le carré reste dans la parcelle")
area = Champ.area(10, 8, 3)
assert(#area == 9 and area[1] == 1 and area[5] == 10, "carré de 3 centré sur la case")

local plots = { Champ.newPlot(8) }
local p, i, action = Champ.nextTask(plots, 0, { harvest = true, water = true, plant = true })
assert(p == 1 and i == 1 and action == "hoe", "rien de planté : labourer")
Champ.hoe(plots[1][3])
p, i, action = Champ.nextTask(plots, 0, { harvest = true, water = true, plant = true })
assert(i == 3 and action == "plant", "planter avant de labourer")
Champ.plant(plots[1][3], 1, 0, 30, 2)
p, i, action = Champ.nextTask(plots, 0, { harvest = true, water = true, plant = true })
assert(i == 3 and action == "water", "arroser avant de planter")
p, i, action = Champ.nextTask(plots, 100, { harvest = true, water = true, plant = true })
assert(i == 3 and action == "harvest", "récolter en premier")
p, i, action = Champ.nextTask(plots, 100, { harvest = false, water = false, plant = false })
assert(p == nil, "rien de permis")

print("Champ OK")
