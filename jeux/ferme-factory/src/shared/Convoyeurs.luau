-- Les convoyeurs : ils portent un article de la sortie d'un bâtiment à l'entrée d'un autre, à leur débit, sans que
-- personne n'y pense. Module pur : config = Config, data = sauvegarde.
local Caisses = require("./Caisses")
local Progression = require("./Progression")

local Convoyeurs = {}

-- Fait avancer un convoyeur de seconds secondes. Renvoie le nombre d'objets portés.
function Convoyeurs.move(config: any, data: any, key: string, seconds: number): number
	local belt = config.Belts[key]
	if not data.owned[key] or not data.owned[belt.from] or not data.owned[belt.to] then
		return 0
	end
	local output = data.output[belt.from]
	if not output then
		return 0
	end
	local input = data.input[belt.to]
	if not input then
		input = {}
		data.input[belt.to] = input
	end
	local room = math.floor(Progression.value(config, data, belt.to, "input") - Caisses.count(input, belt.item))
	local waiting = math.floor(Caisses.count(output, belt.item))
	local budget = (data.progress[key] or 0) + belt.perSecond * seconds
	local moved = 0
	local wanted = math.min(math.floor(budget), room, waiting)
	while moved < wanted do
		local crate = Caisses.take(output, { belt.item }, wanted - moved)
		if not crate or crate.n <= 0 then
			break
		end
		Caisses.add(input, crate.item, crate.rarity, crate.n)
		moved += crate.n
	end
	-- À l'arrêt, rien ne s'accumule : seule la fraction d'objet en cours reste due
	data.progress[key] = if moved > 0 then budget % 1 else math.min(budget, 1)
	return moved
end

return Convoyeurs
