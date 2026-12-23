-- Les achats en Robux : passes permanents et boosts. Module pur : config = Config, data = sauvegarde.
-- Aucun ne donne d'argent ni de graines, ni ne change les chances.
local Recompenses = require("./Recompenses")

local Achats = {}

-- Passes de chaque sauvegarde chargée, relus auprès de Roblox à chaque arrivée : jamais écrits dans la sauvegarde.
-- Sur l'écran du joueur, ils arrivent dans l'état (state.passes).
local owned: { [any]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

function Achats.setPasses(data: any, passes: { [string]: boolean })
	owned[data] = passes
end

function Achats.has(data: any, key: string): boolean
	local passes = owned[data] or data.passes
	return passes ~= nil and passes[key] == true
end

-- Multiplicateur que donne un pass : 1 si le joueur ne l'a pas
function Achats.factor(config: any, data: any, key: string): number
	return if Achats.has(data, key) then config.Passes[key].factor else 1
end

-- Donne un boost acheté et note son reçu. give et save séparés : si la sauvegarde échoue, Roblox redemandera, et le
-- boost ne sera pas donné une deuxième fois. Renvoie true seulement quand il est donné ET sauvegardé.
function Achats.receipt(config: any, data: any, key: string, id: string, time: number, save: () -> boolean): boolean
	local product = config.Products[key]
	if not product then
		return false
	end
	if data.purchases[id] == nil then
		Recompenses.boost(data, product.boost, product.seconds)
		data.purchases[id] = time
	end
	return save()
end

return Achats
