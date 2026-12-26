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

-- Le grand soleil, de 100 à 130 : tout pousse deux fois plus vite
Champ.sun = { from = 100, till = 130, pace = 2 }
assert(Champ.ripeAt(20, 100) == 110, "tout sous le soleil : la moitié du temps")
assert(Champ.ripeAt(80, 100) == 150, "30 s de soleil en valent 60, puis 20 à l'ordinaire")
assert(Champ.ripeAt(20, 90) == 105, "planté avant qu'il se lève")
assert(Champ.ripeAt(5, 90) == 95 and Champ.ripeAt(20, 130) == 150, "avant et après : un temps ordinaire")
for growth = 0, 90, 7 do
	for now = 80, 140, 9 do
		assert(math.abs(Champ.left(Champ.ripeAt(growth, now), now) - growth) < 1e-9, "aller et retour")
	end
end
Champ.harvest(cell, 45)
Champ.hoe(cell)
Champ.plant(cell, 1, 100, 30, 2)
assert(cell.t == 130, "60 s de pousse sans eau, en 30")
Champ.water(cell, 110, 2)
assert(cell.t == 120, "il en restait 40, l'eau en laisse 20 : 10 s de soleil")
Champ.sun = nil

-- La pousse qui se voit : de la graine à l'épi, sans recul quand on arrose
local Config = require("../src/shared/Config")
local stages = Config.Field.stages
assert(#Config.Field.growFrom == #stages + 1, "une hauteur de départ par stade")
local grain = Champ.newPlot(1)[1]
Champ.hoe(grain)
Champ.plant(grain, 1, 0, 75, 10)
local function look(now: number): (number, number)
	return Champ.stage(stages, Champ.grown(grain.t, grain.w, grain.g, 10, now))
end
assert(look(0) == 1 and look(149) == 1 and look(151) == 2, "sans eau, elle pousse au ralenti")
local dry = Champ.grown(grain.t, false, grain.g, 10, 100)
Champ.water(grain, 100, 10)
assert(math.abs(Champ.grown(grain.t, true, grain.g, 10, 100) - dry) < 1e-9, "arroser ne la fait pas rétrécir")
local last, height = 0, 0
for now = 100, 200 do
	local stage, part = look(now)
	assert(stage > last or (stage == last and part >= height), "elle ne fait que grandir")
	last, height = stage, part
end
assert(last == #stages + 2, "mûre à la fin")

assert(#Champ.area(1, 8, 1) == 1, "houe de base : une case")
local wider = Champ.resize(plot, 9)
assert(#wider == 81 and wider[1] == plot[1] and wider[10] == plot[9] and wider[9].s == Champ.DIRT, "ancienne parcelle agrandie, chaque case à sa place")

local area = Champ.area(64, 8, 2)
assert(#area == 4 and area[1] == 55 and area[4] == 64, "au bord, le carré reste dans la parcelle")
area = Champ.area(10, 8, 3)
assert(#area == 9 and area[1] == 1 and area[5] == 10, "carré de 3 centré sur la case")

local block = Champ.block(10, 8, 1)
assert(#block == 1 and block[1] == 10, "geste simple")
block = Champ.block(12, 8, 2)
assert(#block == 4 and block[1] == 3 and block[4] == 12, "carrés de 2 qui pavent la parcelle")
block = Champ.block(64, 8, 3)
assert(#block == 9 and block[1] == 46 and block[9] == 64, "le dernier recule pour rester dedans")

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

assert(Champ.serpentine(8, 8) == 8 and Champ.serpentine(9, 8) == 16 and Champ.serpentine(17, 8) == 17, "en serpentin")

-- Le fermier finit sa parcelle avant d'aller récolter ailleurs
local two = { Champ.newPlot(8), Champ.newPlot(8) }
Champ.hoe(two[1][1])
Champ.plant(two[1][1], 1, 0, 30, 2)
p, i, action = Champ.nextTask(two, 100, { harvest = true, water = true, plant = true }, 2)
assert(p == 2 and action == "hoe", "il reste sur sa parcelle")
p, i, action = Champ.nextTask(two, 100, { harvest = true, water = false, plant = false }, 2)
assert(p == 1 and action == "harvest", "rien à faire ici : il change")

-- Il continue son geste jusqu'au bout du rang, en serpentin
local row = { Champ.newPlot(8) }
Champ.hoe(row[1][1])
p, i, action = Champ.nextTask(row, 0, { harvest = true, water = true, plant = true }, 1, { p = 1, index = 1, action = "hoe" })
assert(i == 2 and action == "hoe", "le rang d'abord, avant de planter")
for k = 2, 8 do
	Champ.hoe(row[1][k])
end
p, i, action = Champ.nextTask(row, 0, { harvest = true, water = true, plant = true }, 1, { p = 1, index = 8, action = "hoe" })
assert(i == 1 and action == "plant", "rang fini : il plante")

p, i, action = Champ.nextTask(row, 0, { harvest = true, water = true, plant = true }, 1, { p = 1, index = 8, action = "hoe" }, 2)
assert(i == 16 and action == "hoe", "par bandes de deux rangs : le second d'abord")

print("Champ OK")
