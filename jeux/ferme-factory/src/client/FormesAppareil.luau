-- Construit à blanc tout ce que chaque appareil taille lui-même : employés, villageois, cultures, prairie, flèche. Le serveur l'appelle
-- aussi, pour fabriquer ces formes à la place des appareils (voir server/Services/Chantier). Rien d'autre que des modèles
-- ici : ces modules tournent des deux côtés.
local Accessoires = require(script.Parent.Accessoires)
local Chien = require(script.Parent.Chien)
local Fleche = require(script.Parent.Fleche)
local Herbe = require(script.Parent.Herbe)
local ModeleFermier = require(script.Parent.ModeleFermier)
local Plants = require(script.Parent.Plants)
local Tenues = require(script.Parent.Tenues)

return function()
	for name in Tenues.employes do
		ModeleFermier.build(nil, name):Destroy()
	end
	for name, tenue in Tenues.villageois do
		ModeleFermier.build(nil, name):Destroy()
		Accessoires.build(nil, tenue.holds, nil, 1)
		if tenue.umbrella then
			Accessoires.build(nil, "umbrella", tenue.umbrella, 1)
		end
	end
	Chien.build(nil):Destroy()
	Plants.prechauffer()
	Herbe.prechauffer()
	Fleche.prechauffer()
end
