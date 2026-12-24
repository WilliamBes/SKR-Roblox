local Hasard = require("../src/shared/Hasard")

-- Glisser de 0 à 1
assert(Hasard.doux(-1) == 0 and Hasard.doux(0.5) == 0.5 and Hasard.doux(3) == 1, "doux")

-- Le bruit reste entre -1 et 1
for i = 1, 200 do
	local b = Hasard.bruit(i * 0.37, i * 0.91, 4.2)
	assert(b >= -1 and b <= 1, "bruit")
end

-- Les tirages d'une même graine sont toujours les mêmes : tout le monde voit les mêmes montagnes
local a, b, autre = Hasard.tirage(4), Hasard.tirage(4), Hasard.tirage(5)
local pareils = 0
for _ = 1, 20 do
	local x = a()
	assert(x == b() and x > 0 and x < 1, "tirage")
	pareils += if x == autre() then 1 else 0
end
assert(pareils == 0, "une autre graine, d'autres tirages")

-- Une courbe passe par ses points et fait le tour
local courbe = { { 10, 1 }, { 100, 3 }, { 300, 5 } }
assert(Hasard.courbe(courbe, 100) == 3 and Hasard.courbe(courbe, 370) == 1, "aux points")
assert(math.abs(Hasard.courbe(courbe, 335) - 3) < 0.01, "entre le dernier et le premier")

print("Hasard OK")
