local Regles = require("../src/shared/Regles")

assert(Regles.friendMultiplier(0, 0.1, 3) == 1, "sans ami, pas de bonus")
assert(math.abs(Regles.friendMultiplier(2, 0.1, 3) - 1.2) < 1e-9, "deux amis donnent +20 %")
assert(math.abs(Regles.friendMultiplier(10, 0.1, 3) - 1.3) < 1e-9, "plafonné au maximum d'amis")

local ok, day, count = Regles.inviteQuota(0, 0, 100, 2)
assert(ok and day == 100 and count == 1, "premier parrainage du jour")
ok, day, count = Regles.inviteQuota(100, 2, 100, 2)
assert(not ok and count == 2, "quota du jour atteint")
ok, day, count = Regles.inviteQuota(100, 2, 101, 2)
assert(ok and day == 101 and count == 1, "le compteur repart le lendemain")
