-- Livre de comptes d'un joueur : chaque mouvement d'argent du jeu, regroupé par article avant de partir aux
-- statistiques (voir server/Services/StatsService). Ventes, eau et graines reviennent trop souvent pour être envoyées
-- une par une.
-- Module pur.
local Comptes = {}

export type Ligne = { kind: string, sku: string, amount: number, balance: number }
export type Livre = { [string]: Ligne }

-- Note un gain (change > 0) ou une dépense (change < 0) ; balance = argent du joueur juste après
function Comptes.noter(livre: Livre, kind: string, sku: string, change: number, balance: number)
	if change == 0 or change ~= change or math.abs(change) == math.huge then
		return
	end
	-- Gains et dépenses d'un même article restent séparés : ils partent dans deux sens différents
	local key = `{if change > 0 then "+" else "-"} {kind} {sku}`
	local line = livre[key]
	if line then
		line.amount += change
		line.balance = balance
	else
		livre[key] = { kind = kind, sku = sku, amount = change, balance = balance }
	end
end

-- Nom d'une amélioration dans les statistiques
function Comptes.amelioration(building: string, branch: string): string
	return building .. "_" .. branch
end

-- Tous les noms d'articles possibles : Roblox n'en suit que 100 par jeu
function Comptes.articles(config: any): { string }
	local list = table.clone(config.Analytics.skus)
	for _, button in config.Buttons do
		table.insert(list, button.key)
	end
	for building, branches in config.Trees do
		for _, branch in branches do
			table.insert(list, Comptes.amelioration(building, branch.key))
		end
	end
	for _, kind in config.VehicleOrder do
		table.insert(list, kind)
	end
	return list
end

return Comptes
