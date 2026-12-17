-- Disposition d'un arbre d'améliorations : quelles cases montrer, où, et ce qu'elles disent. Module pur.
local Arbre = {}

-- Cases visibles d'une branche de max rangs dont rank sont achetés : les achetées ("bought"),
-- la suivante ("next"), puis celle d'après ("later", plus sombre)
function Arbre.cells(rank: number, max: number): { string }
	local cells = {}
	for i = 1, math.min(rank + 2, max) do
		cells[i] = if i <= rank then "bought" elseif i == rank + 1 then "next" else "later"
	end
	return cells
end

-- Distance du centre à la première case : assez loin pour que les cases de deux branches voisines
-- ne se chevauchent pas. width : largeur d'une case.
function Arbre.firstRadius(branches: number, width: number, minimum: number): number
	if branches < 2 then
		return minimum
	end
	return math.max(minimum, width / (2 * math.sin(math.pi / branches)))
end

-- Direction de la branche i sur count, la première vers le haut. y vers le bas, comme à l'écran.
function Arbre.direction(i: number, count: number): (number, number)
	local angle = (i - 1) / count * 2 * math.pi - math.pi / 2
	return math.cos(angle), math.sin(angle)
end

-- 26, 8.7 : une décimale sous 10
local function seconds(value: number): string
	local rounded = if value < 10 then math.floor(value * 10 + 0.5) / 10 else math.floor(value + 0.5)
	return rounded .. " s"
end

-- Effet d'un rang, tel qu'écrit sur une case. branch : sa ligne de Config.Trees.
function Arbre.effect(config: any, building: string, branch: any, value: number): string
	local key = branch.key
	if key == "tools" then
		local side = config.Tools[value].hoe
		return side .. "×" .. side
	elseif key == "bucket" then
		return tostring(config.Buckets[value].can)
	elseif key == "speed" and building == "field" then
		return seconds(config.Field.growSeconds / value)
	elseif key == "speed" and config.Recipes[building] then
		return seconds(config.Recipes[building].seconds / value)
	elseif key == "speed" or key == "worker" then
		return "×" .. value
	elseif key == "pipes" then
		return ({ "—", "🌾", "🌾 🐔" })[value + 1]
	elseif key == "grinder" then
		return "+" .. math.floor(value * 100 + 0.5) .. "%"
	end
	return tostring(value)
end

return Arbre
