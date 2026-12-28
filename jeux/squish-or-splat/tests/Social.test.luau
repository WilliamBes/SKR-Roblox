-- Tests de la bataille de slime et des cœurs.
local Coeurs = require("../src/shared/Coeurs")
local Config = require("../src/shared/Config") :: any
local Slime = require("../src/shared/Slime")

local info = Config.Slime
-- Visée : le plus proche en face, jamais derrière ni trop loin
local others = { { id = "loin", x = 0, z = 40 }, { id = "pres", x = 3, z = 20 }, { id = "derriere", x = 0, z = -5 } }
local target = Slime.aim(Config, 0, 0, 0, 1, others)
assert(target and target.id == "pres", "le plus proche en face")
target = Slime.aim(Config, 0, 0, 0, -1, others)
assert(target and target.id == "derriere", "demi-tour")
assert(Slime.aim(Config, 0, 0, 1, 0, others) == nil, "personne sur le côté")
assert(Slime.aim(Config, 0, 0, 0, 1, { { id = 1, x = 0, z = info.reach + 1 } }) == nil, "trop loin")
assert(Slime.aim(Config, 0, 0, 0, 1, {}) == nil, "seul")
assert(Slime.aim(Config, 0, 0, 0, 1, { { id = 1, x = 0, z = 0 } }) ~= nil, "au même endroit")

-- Vol : plus long quand c'est loin, dans les bornes ; on peut esquiver
assert(Slime.flight(Config, 0) == info.flight[1] and Slime.flight(Config, 1000) == info.flight[2], "bornes du vol")
assert(Slime.flight(Config, 20) <= Slime.flight(Config, info.reach), "plus loin, plus long")
local hit = Slime.splashed(Config, 0, 0, { { id = "a", x = info.radius - 0.1, z = 0 }, { id = "b", x = info.radius + 0.1, z = 0 } })
assert(#hit == 1 and hit[1].id == "a", "rayon")
assert(info.shield > info.flat, "on se relève avant d'être visé à nouveau")

-- Cœurs : un par jour et par stand
local given = {}
assert(Coeurs.give(given, 12, 5) and not Coeurs.give(given, 12, 5), "un par jour")
assert(Coeurs.give(given, 13, 5) and Coeurs.give(given, 12, 6), "un autre stand, un autre jour")

-- Couronne
assert(Coeurs.leader({}, nil) == nil and Coeurs.leader({ [1] = 0, [4] = 0 }, 4) == nil, "sans cœur, sans couronne")
assert(Coeurs.leader({ [1] = 2, [3] = 5, [6] = 1 }, nil) == 3, "le plus aimé")
assert(Coeurs.leader({ [2] = 4, [5] = 4 }, 5) == 5, "à égalité, elle reste")
assert(Coeurs.leader({ [2] = 4, [5] = 4 }, nil) == 2, "à égalité sans couronne, toujours le même")
assert(Coeurs.leader({ [2] = 5, [5] = 4 }, 5) == 2, "dépassé")
assert(Coeurs.leader({ [2] = 1 }, 5) == 2, "celui qui la portait est parti")
