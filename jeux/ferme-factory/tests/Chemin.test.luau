local Chemin = require("../src/shared/Chemin")
local Config = require("../src/shared/Config")

local village = -Config.Map.farmDistance
local front = -Config.Map.farmDepth / 2

local direct = Chemin.route(Config, { 10, 0 }, { 20, -50 })
assert(#direct == 2, "sur la ferme : tout droit")

local out = Chemin.route(Config, { 40, -40 }, { 30, village + 20 })
assert(out[2][1] == 0 and out[2][2] > front and out[3][2] < front, "sortie par le portail")
assert(out[#out][1] == 30, "jusqu'au but")

local back = Chemin.route(Config, { 30, village + 20 }, { 40, -40 })
assert(#back == #out and back[1][1] == 30 and back[#back][1] == 40, "le retour suit l'aller")

-- La fontaine, au centre du village, se contourne
local across = Chemin.route(Config, { 0, village + 60 }, { 0, village - 30 })
assert(#across == 3, "un détour")
assert(math.abs(across[2][1]) >= Config.Tutorial.fountain, "hors de la fontaine")

local marks = Chemin.spread({ { 0, 0 }, { 0, 20 }, { 10, 20 } }, 5, 5, 6, 40)
assert(#marks == 4 and marks[1][2] == 5 and marks[4][2] == 20, "tous les 5, sans toucher l'arrivée")
assert(#Chemin.spread({ { 0, 0 }, { 0, 1000 } }, 5, 5, 0, 12) == 12, "pas plus que le maximum")
assert(#Chemin.spread({ { 0, 0 }, { 0, 0 } }, 5, 5, 0, 12) == 0, "déjà arrivé")

print("Chemin OK")
