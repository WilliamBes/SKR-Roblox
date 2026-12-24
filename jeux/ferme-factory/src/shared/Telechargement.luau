-- Les formes enregistrées sur Roblox (voir server/Registre) arrivent à part du reste : l'objet est déjà là, et sa forme se
-- télécharge ensuite, une seule fois par appareil. Ici, un appareil les attend, pour qu'aucun objet n'apparaisse après coup.
-- Celles que le serveur fabrique viennent avec leur objet : il n'y a rien à attendre.
local ContentProvider = game:GetService("ContentProvider")

local Telechargement = {}

-- Les formes à télécharger parmi ces objets et ce qu'ils contiennent, une fois chacune. vues : celles qu'on a déjà demandées
function Telechargement.formes(objets: { Instance }, vues: { [string]: boolean }): { MeshPart }
	local parts: { MeshPart } = {}
	local function voir(instance: Instance)
		if instance:IsA("MeshPart") then
			local uri = instance.MeshId
			if string.match(uri, "^rbxassetid") and not vues[uri] then
				vues[uri] = true
				table.insert(parts, instance)
			end
		end
	end
	for _, objet in objets do
		voir(objet)
		for _, instance in objet:GetDescendants() do
			voir(instance)
		end
	end
	return parts
end

-- Attend que ces formes soient là, limit secondes au plus. avance(part) : la part déjà arrivée, de 0 à 1. Renvoie vrai si elles y
-- sont toutes
function Telechargement.attendre(parts: { MeshPart }, limit: number, avance: ((number) -> ())?): boolean
	local arrivees, manquees, finie = 0, 0, #parts == 0
	if not finie then
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(parts, function(_, statut: Enum.AssetFetchStatus)
					arrivees += 1
					if statut ~= Enum.AssetFetchStatus.Success then
						manquees += 1
					end
					if avance then
						avance(math.min(1, arrivees / #parts))
					end
				end)
			end)
			finie = true
		end)
	end
	local limite = os.clock() + limit
	while not finie and os.clock() < limite do
		task.wait()
	end
	return finie and manquees == 0
end

return Telechargement
