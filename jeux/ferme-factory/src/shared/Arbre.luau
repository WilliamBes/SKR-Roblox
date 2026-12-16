-- Disposition d'un arbre d'améliorations : quelles cases montrer, où, et ce qu'elles disent. Module pur.
local Arbre = {}

-- Cases visibles d'une branche de max rangs dont rank sont achetés : les achetées ("bought"),
-- la suivante ("next"), puis une inconnue ("hidden", affichée « ? »)
function Arbre.cells(rank: number, max: number): { string }
	local cells = {}
	for i = 1, math.min(rank + 2, max) do
		cells[i] = if i <= rank then "bought" elseif i == rank + 1 then "next" else "hidden"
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

-- Branches dont l'effet est un nombre de caisses
function Arbre.inCrates(building: string, key: string): boolean
	return key == "output" or (building == "barn" and key == "capacity")
end

-- Effet d'un rang, tel qu'écrit sur une case
function Arbre.effect(config: any, key: string, value: number): string
	if key == "tools" then
		local side = config.Tools[value].hoe
		return side .. "×" .. side
	elseif string.sub(key, 1, 6) == "farmer" then
		return value .. "×" .. value
	elseif key == "bucket" then
		return tostring(config.Buckets[value].can)
	elseif key == "speed" or key == "worker" then
		return "×" .. value
	elseif key == "drill" then
		return value .. "/s"
	elseif key == "pipes" then
		return ({ "—", "🌾", "🌾 🐔" })[value + 1]
	elseif key == "grinder" then
		return "+" .. math.floor(value * 100 + 0.5) .. "%"
	end
	return tostring(value)
end

return Arbre
