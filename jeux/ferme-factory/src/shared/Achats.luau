-- Les achats en Robux : bonus permanents, boosts, boosts de serveur et packs. Module pur : config = Config, data = sauvegarde.
-- Aucun ne donne d'argent ni de graines, ni ne change les chances.
local Bienfaits = require("./Bienfaits")
local Recompenses = require("./Recompenses")

local Achats = {}

-- Passes de chaque sauvegarde chargée, relus auprès de Roblox à chaque arrivée : jamais écrits dans la sauvegarde.
-- Sur l'écran du joueur, ils arrivent dans l'état (state.passes).
local owned: { [any]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

function Achats.setPasses(data: any, passes: { [string]: boolean })
	owned[data] = passes
end

-- Le joueur a-t-il ce bonus permanent ? Acheté seul (un pass, connu de Roblox) ou dans un pack (noté dans sa sauvegarde).
function Achats.has(data: any, key: string): boolean
	local passes = owned[data] or data.passes
	return (passes ~= nil and passes[key] == true) or (data.granted ~= nil and data.granted[key] == true)
end

-- Multiplicateur que donne un pass : 1 si le joueur ne l'a pas
function Achats.factor(config: any, data: any, key: string): number
	return if Achats.has(data, key) then config.Passes[key].factor else 1
end

-- Donne un produit acheté et note son reçu. Donner et sauvegarder sont séparés : si la sauvegarde échoue, Roblox redemandera, et
-- le produit ne sera pas donné une deuxième fois. Renvoie true seulement quand il est donné ET sauvegardé.
function Achats.receipt(config: any, data: any, key: string, id: string, time: number, save: () -> boolean): boolean
	local product = config.Products[key]
	if not product then
		return false
	end
	if data.purchases[id] == nil then
		for _, pass in product.passes or {} do
			data.granted[pass] = true
		end
		for kind, seconds in product.boosts or {} do
			Recompenses.boost(data, kind, seconds)
		end
		if product.server then
			Bienfaits.buy(config, data, product.server)
		end
		data.purchases[id] = time
	end
	return save()
end

-- Ce que coûterait le contenu d'un pack, acheté article par article, sans les bonus permanents que le joueur a déjà.
-- price(sorte, clé) : prix d'un article, nil s'il n'est pas en vente, et la comparaison ne vaut alors plus rien (nil).
function Achats.value(config: any, data: any, product: any, price: (string, string) -> number?): number?
	local total = 0
	local function add(kind: string, key: string, times: number): boolean
		local one = price(kind, key)
		total += (one or 0) * times
		return one ~= nil
	end
	for _, pass in product.passes or {} do
		if not Achats.has(data, pass) and not add("pass", pass, 1) then
			return nil
		end
	end
	for kind, seconds in product.boosts or {} do
		if not add("product", kind, seconds / config.Products[kind].boosts[kind]) then
			return nil
		end
	end
	if product.server and not add("product", "server_" .. product.server, 1) then
		return nil
	end
	return total
end

-- Combien de bonus permanents de ce pack le joueur a déjà, et combien il y en a
function Achats.owned(data: any, product: any): (number, number)
	local count = 0
	for _, pass in product.passes do
		count += if Achats.has(data, pass) then 1 else 0
	end
	return count, #product.passes
end

return Achats
