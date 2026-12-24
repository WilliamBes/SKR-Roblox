local Comptes = require("../src/shared/Comptes")
local Config = require("../src/shared/Config")

-- Plusieurs ventes de suite ne font qu'une ligne, avec le dernier solde
local livre: Comptes.Livre = {}
Comptes.noter(livre, "Gameplay", "Sale", 12, 112)
Comptes.noter(livre, "Gameplay", "Sale", 8, 120)
Comptes.noter(livre, "Shop", "Seeds", -20, 100)
local function lines(): { [string]: string }
	local found = {}
	for _, line in livre do
		found[`{line.kind}/{line.sku}/{line.amount > 0}`] = `{line.amount} {line.balance}`
	end
	return found
end
local found = lines()
assert(found["Gameplay/Sale/true"] == "20 120", "ventes réunies")
assert(found["Shop/Seeds/false"] == "-20 100", "dépense à part")

-- Un article qui rapporte puis qui coûte garde deux lignes
Comptes.noter(livre, "Gameplay", "Farm", 5, 105)
Comptes.noter(livre, "Gameplay", "Farm", -3, 102)
found = lines()
assert(found["Gameplay/Farm/true"] == "5 105" and found["Gameplay/Farm/false"] == "-3 102", "gain et dépense séparés")

-- Rien à noter : aucun mouvement, ou l'argent sans limite
livre = {}
Comptes.noter(livre, "Shop", "coop", 0, 10)
Comptes.noter(livre, "Shop", "coop", math.huge, math.huge)
Comptes.noter(livre, "Shop", "coop", 0 / 0, 10)
assert(next(livre) == nil, "mouvements ignorés")

-- Des noms tous différents, et assez peu nombreux pour Roblox
local seen, count = {}, 0
for _, sku in Comptes.articles(Config) do
	assert(not seen[sku], "deux articles du même nom : " .. sku)
	seen[sku] = true
	count += 1
end
assert(count <= 100, `{count} articles, Roblox en suit 100`)
