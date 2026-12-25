-- Construit à blanc tout ce que chaque appareil taille lui-même. Le serveur s'en sert aussi, pour fabriquer ces formes à la place des
-- appareils (voir server/Services/Chantier). Rien d'autre que des modèles ici : ces modules tournent des deux côtés.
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

local FormesAppareil = {}

-- Une livraison par fonction, dans l'ordre où elles arrivent. Le joueur attend les deux premières pour entrer : la prairie et la
-- flèche qui le guide, puis les cultures, puisqu'il arrive devant son champ
function FormesAppareil.depart()
	Formes.prechauffer()
	Herbe.prechauffer()
	Fleche.prechauffer()
end

function FormesAppareil.champs()
	Plants.prechauffer()
end

function FormesAppareil.employes()
	for name in Tenues.employes do
		ModeleFermier.build(nil, name):Destroy()
	end
end

-- Petites bêtes, villageois et leurs affaires, arc-en-ciel
function FormesAppareil.suite()
	Bestiaire.prechauffer()
	for name, tenue in Tenues.villageois do
		ModeleFermier.build(nil, name):Destroy()
		Accessoires.build(nil, tenue.holds, nil, 1)
		if tenue.umbrella then
			Accessoires.build(nil, "umbrella", tenue.umbrella, 1)
		end
	end
	Chien.build(nil):Destroy()
	Formes.moule(Arc.CLE, Arc.dessiner)
end

return FormesAppareil
