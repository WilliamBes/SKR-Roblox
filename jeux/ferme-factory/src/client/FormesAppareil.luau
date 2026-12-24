-- Construit à blanc tout ce que chaque appareil taille lui-même : employés, villageois, petites bêtes, cultures, prairie, flèche,
-- arc-en-ciel.
-- Le serveur l'appelle aussi, pour fabriquer ces formes à la place des appareils (voir server/Services/Chantier). Rien d'autre que des modèles
-- ici : ces modules tournent des deux côtés.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arc = require(ReplicatedStorage.Shared.Arc)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Accessoires = require(script.Parent.Accessoires)
local Bestiaire = require(script.Parent.Bestiaire)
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
	Bestiaire.prechauffer()
	Plants.prechauffer()
	Herbe.prechauffer()
	Fleche.prechauffer()
	Formes.moule(Arc.CLE, Arc.dessiner)
end
