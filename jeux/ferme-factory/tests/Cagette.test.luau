local Cagette = require("../src/shared/Cagette")

assert(Cagette.visible(0, 100, 12) == 0, "vide")
assert(Cagette.visible(1, 100, 12) == 1, "dès le premier objet")
assert(Cagette.visible(50, 100, 12) == 6, "à moitié")
assert(Cagette.visible(99, 100, 12) == 12 and Cagette.visible(100, 100, 12) == 12, "pleine")
assert(Cagette.visible(250, 1000, 4) == 1 and Cagette.visible(251, 1000, 4) == 2, "selon la contenance")

print("Cagette OK")
