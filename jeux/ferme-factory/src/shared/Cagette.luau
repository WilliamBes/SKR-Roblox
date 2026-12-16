-- Ce que montre une caisse : le nombre sur ses étiquettes et la récolte visible selon son remplissage.
-- Le serveur s'en sert pour ses caisses, chaque appareil pour celles des transporteurs.
local Cagette = {}

-- Pièces de récolte visibles sur total, pour n objets dans une caisse de cap : au moins une s'il y a quelque chose
function Cagette.visible(n: number, cap: number, total: number): number
	if n <= 0 then
		return 0
	end
	return math.clamp(math.ceil(n / cap * total - 1e-6), 1, total)
end

-- Attributs posés par Modeles/Caisse : « Pieces » sur le modèle, et « Rang » sur chaque pièce de récolte,
-- dans l'ordre où elles apparaissent
function Cagette.fill(model: Model, n: number, cap: number)
	local visible = Cagette.visible(n, cap, model:GetAttribute("Pieces") :: number)
	for _, item in model:GetDescendants() do
		if item:IsA("TextLabel") and item.Name == "Compte" then
			item.Text = tostring(math.floor(n))
		elseif item:IsA("BasePart") then
			local rank = item:GetAttribute("Rang") :: number?
			if rank then
				item.Transparency = if rank <= visible then 0 else 1
			end
		end
	end
end

return Cagette
