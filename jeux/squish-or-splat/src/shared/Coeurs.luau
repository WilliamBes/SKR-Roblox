-- Les cœurs mis sur les stands. Module pur.
local Coeurs = {}

-- Un cœur par jour et par stand. given : { [celui qui reçoit] : jour du dernier cœur }
function Coeurs.give(given: { [any]: number }, to: any, day: number): boolean
	if given[to] == day then
		return false
	end
	given[to] = day
	return true
end

-- Stand qui porte la couronne : le plus de cœurs. À égalité, celui qui la porte déjà la garde. nil : aucun cœur.
function Coeurs.leader(hearts: { [number]: number }, current: number?): number?
	local best: number? = if current and (hearts[current] or 0) > 0 then current else nil
	for slot, count in hearts do
		if count > 0 and (not best or count > hearts[best] or (count == hearts[best] and best ~= current and slot < best)) then
			best = slot
		end
	end
	return best
end

return Coeurs
