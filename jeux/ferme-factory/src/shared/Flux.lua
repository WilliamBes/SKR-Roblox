-- Répartition des produits d'un bâtiment entre ses destinations. Module pur.
-- shares : { [destination] = pourcentage } ; order : liste des destinations, dans un ordre fixe.
local Flux = {}

-- Destination la plus en retard sur sa part, parmi celles qui ont de la place. La part d'une
-- destination pleine se reporte ainsi sur les autres. nil si tout est plein.
function Flux.pick(order: { string }, shares: any, sent: any, open: (string) -> boolean): string?
	local best: string? = nil
	local bestScore = math.huge
	local fallback: string? = nil
	for _, key in order do
		if open(key) then
			local share = shares[key] or 0
			if share > 0 then
				local score = (sent[key] or 0) / share
				if score < bestScore then
					best, bestScore = key, score
				end
			elseif not fallback then
				fallback = key
			end
		end
	end
	if best then
		return best
	end
	-- Toutes les destinations choisies sont pleines : leur part va aux autres. Sans aucune part
	-- réglée, rien ne bouge.
	for _, key in order do
		if (shares[key] or 0) > 0 then
			return fallback
		end
	end
	return nil
end

-- Met une destination à value % et ajuste les autres pour garder un total de 100
function Flux.set(order: { string }, shares: any, key: string, value: number): any
	local result = {}
	local target = math.clamp(math.floor(value + 0.5), 0, 100)
	if #order == 1 then
		result[key] = 100
		return result
	end
	result[key] = target
	local others = 0
	for _, other in order do
		if other ~= key then
			others += shares[other] or 0
		end
	end
	local left = 100 - target
	local given = 0
	local last: string? = nil
	for _, other in order do
		if other ~= key then
			local part = if others > 0 then (shares[other] or 0) / others else 1 / (#order - 1)
			result[other] = math.floor(left * part)
			given += result[other]
			if not last or part > 0 then
				last = other
			end
		end
	end
	if last then
		result[last] += left - given
	end
	return result
end

return Flux
