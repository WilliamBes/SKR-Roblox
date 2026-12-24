-- L'arrosage des champs par les tuyaux, en calcul pur : la place des asperseurs autour d'une parcelle, ce que chacun balaie
-- et le jet qu'il lance. Le serveur pose le matériel (server/Modeles/Irrigation), chaque appareil fait tourner les têtes et
-- voler l'eau (client/Arrosage). Réglages : Config.Irrigation.
local Irrigation = {}

-- x, z : depuis le centre de la parcelle ; turn : vers où il regarde, en degrés autour de Y (0 : vers -Z) ; sweep : de
-- combien il balaie de chaque côté
export type Asperseur = { x: number, z: number, turn: number, sweep: number }

-- Huit par parcelle, un au milieu de chaque côté et un à chaque coin, tous tournés vers les cases. Dans l'ordre des côtés :
-- +Z, +X, -Z, -X ; pour chacun, le milieu puis le coin de droite
function Irrigation.asperseurs(config: any): { Asperseur }
	local r, spray = config.Irrigation.ring, config.Irrigation.spray
	local list = {}
	for _, spot in { { 0, r }, { r, r }, { r, 0 }, { r, -r }, { 0, -r }, { -r, -r }, { -r, 0 }, { -r, r } } do
		local x, z = spot[1], spot[2]
		local open = if x ~= 0 and z ~= 0 then 45 else 90
		-- Le bord du jet, qui s'ouvre un peu, reste du côté des cases
		table.insert(list, { x = x, z = z, turn = math.deg(math.atan2(x, z)), sweep = open - spray })
	end
	return list
end

-- Vers où pointe un asperseur, en degrés autour de Y, après seconds secondes d'arrosage : il va et vient. phase : pour que
-- deux voisins ne tournent pas ensemble
function Irrigation.angle(config: any, head: Asperseur, seconds: number, phase: number): number
	return head.turn + head.sweep * math.sin((seconds / config.Irrigation.period + phase) * math.pi * 2)
end

-- Le jet qui retombe à reach studs après flight secondes de vol : vitesse de l'eau et pente à la sortie de la buse, en degrés
function Irrigation.jet(config: any): (number, number)
	local o = config.Irrigation
	local across, up = o.reach / o.flight, o.gravity * o.flight / 2 - o.head / o.flight
	return math.sqrt(across * across + up * up), math.deg(math.atan2(up, across))
end

return Irrigation
