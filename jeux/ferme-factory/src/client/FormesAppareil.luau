-- Construit à blanc tout ce que chaque appareil taille lui-même : employés, villageois, cultures, prairie, flèche. Le serveur l'appelle
-- aussi, pour fabriquer ces formes à la place des appareils (voir server/Services/Chantier). Rien d'autre que des modèles
-- ici : ces modules tournent des deux côtés.
local Fleche = require(script.Parent.Fleche)
local Herbe = require(script.Parent.Herbe)
local ModeleFermier = require(script.Parent.ModeleFermier)
local Plants = require(script.Parent.Plants)
local Tenues = require(script.Parent.Tenues)

return function()
	for _, wardrobe in { Tenues.employes, Tenues.villageois } do
		for name in wardrobe do
			ModeleFermier.build(nil, name):Destroy()
		end
	end
	Plants.prechauffer()
	Herbe.prechauffer()
	Fleche.prechauffer()
end
