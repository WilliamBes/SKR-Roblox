-- Reçus des achats en Robux. Module pur. Un achat est donné une seule fois, puis confirmé seulement s'il est sauvegardé.
local Achats = {}

local KEPT = 60 -- reçus gardés en mémoire

-- give() donne l'achat ; save() renvoie true s'il est écrit. Renvoie true quand Roblox peut clore l'achat.
function Achats.receipt(data: any, id: string, give: () -> (), save: () -> boolean): boolean
	if not data.purchases[id] then
		give()
		data.purchases[id] = true
		table.insert(data.purchaseOrder, id)
		while #data.purchaseOrder > KEPT do
			data.purchases[table.remove(data.purchaseOrder, 1)] = nil
		end
	end
	return save()
end

return Achats
