-- L'ordre d'arrivée du décor : d'abord ce qui entoure les joueurs, puis de plus en plus loin. Qui construit quoi : voir
-- server/Services/Chantier. Sans API Roblox : testé hors de Studio.
local Arrivage = {}

-- Les rangs, du plus pressé au moins pressé : ce que le joueur attend devant son écran de chargement ; ce qu'il regarde dès qu'il
-- entre (ses cultures, le reste de l'horizon) ; le décor, du plus proche au plus loin ; ce qui l'anime ; ce qui peut s'acheter
Arrivage.ENTREE = 0
Arrivage.UTILE = 1
Arrivage.DECOR = 2
Arrivage.VIE = 3
Arrivage.ACHATS = 4

-- Un morceau du décor. x, z, rayon : le cercle qu'il occupe, depuis le centre du village ; sans fin s'il est partout
export type Place = { rang: number, x: number, z: number, rayon: number }
export type Point = { x: number, z: number }
-- Pareil, avec de quoi le construire. cle : son nom ; batir : le construit dans ce dossier. Si c'est long, il appelle souvent la
-- fonction qu'il reçoit : elle laisse passer une image quand il le faut
export type Zone = { cle: string, rang: number, x: number, z: number, rayon: number, batir: (dossier: Instance, souffler: () -> ()) -> () }

-- Du bord de ce cercle au joueur le plus proche ; 0 s'il y a quelqu'un dedans, l'infini s'il n'y a personne
function Arrivage.distance(x: number, z: number, rayon: number, joueurs: { Point }): number
	local best = math.huge
	for _, point in joueurs do
		best = math.min(best, math.max(0, math.sqrt((x - point.x) ^ 2 + (z - point.z) ^ 2) - rayon))
	end
	return best
end

-- Le numéro du morceau à poser ensuite, ou nil s'il n'en reste plus. À égalité, le premier de la liste
function Arrivage.suivante(places: { Place }, joueurs: { Point }): number?
	local best: number?, rang, distance = nil, math.huge, math.huge
	for i, place in places do
		local away = Arrivage.distance(place.x, place.z, place.rayon, joueurs)
		if place.rang < rang or (place.rang == rang and away < distance) then
			best, rang, distance = i, place.rang, away
		end
	end
	return best
end

return Arrivage
