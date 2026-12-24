-- La posture d'un conducteur, en géométrie pure : de combien plier un bras ou une jambe pour que son bout tombe juste à la
-- bonne distance. Les mesures viennent du personnage lui-même : toutes les tailles d'avatar tombent juste.
local Posture = {}

export type Point = { X: number, Y: number, Z: number } -- un Vector3 convient

local function square(point: Point): number
	return point.X * point.X + point.Y * point.Y + point.Z * point.Z
end

-- Angle de l'articulation du milieu, en radians, autour de son axe X. haut : de l'épaule au coude (de la hanche au genou) ;
-- bas : du coude à la main (du genou à la cheville), membre tendu vers le bas ; distance : de l'épaule à la cible ; sens : 1
-- pour un coude, -1 pour un genou, qui plie à l'envers. Cible hors de portée : le membre se tend vers elle.
function Posture.bend(haut: Point, bas: Point, distance: number, sens: number): number
	local a = haut.Y * bas.Y + haut.Z * bas.Z
	local b = haut.Z * bas.Y - haut.Y * bas.Z
	local most = math.sqrt(a * a + b * b)
	if most < 1e-6 then
		return 0
	end
	local wanted = (distance * distance - square(haut) - square(bas)) / 2 - haut.X * bas.X
	return math.atan2(b, a) + sens * math.acos(math.clamp(wanted / most, -1, 1))
end

-- Portée du membre bien tendu
function Posture.reach(haut: Point, bas: Point): number
	return math.sqrt(square(haut)) + math.sqrt(square(bas))
end

return Posture
