-- Reconnaît une forme parmi celles que Roblox garde déjà (voir server/Registre), avant de la fabriquer. Logique pure.
-- Une forme se reconnaît à ses mesures, pas à son nom : si un modèle a changé depuis l'enregistrement, on ne l'y trouve plus, et elle
-- se fabrique. Deux machines n'arrondissent pas tout à fait pareil : les mesures se comparent donc à très peu près.
local Connues = {}

-- Par nombre de points et de coins : le numéro de chaque forme sur Roblox, puis ses trois mesures
export type Registre = { [string]: { { number } } }

local ECART = 3e-4 -- toléré entre deux mesures, pour un point à un stud du centre : cent fois l'arrondi d'une place

-- trace : voir Formes.Trace. Renvoie deux mesures de ses places, une de ses nuances et directions, puis l'écart toléré pour les
-- unes et pour l'autre. Le poids d'un point dépend de son rang, et chaque axe a le sien : les arrondis se compensent, alors qu'un détail
-- déplacé, repeint ou retourné se voit. Seul un même décalage de tous les points ne compte pas
local function mesurer(trace: any): ({ number }, number, number)
	local count = math.max(1, #trace.points)
	local x, y, z, taille = 0, 0, 0, 0
	for _, point in trace.points do
		x += point.X / count
		y += point.Y / count
		z += point.Z / count
		taille += (math.abs(point.X) + math.abs(point.Y) + math.abs(point.Z)) / count / 3
	end
	local a, b, c = 0, 0, 0
	for i, point in trace.points do
		local dx, dy, dz = point.X - x, point.Y - y, point.Z - z
		local tone, normal = trace.tones[trace.toneOf[i]], trace.normals[trace.normalOf[i]]
		a += (i * 41 % 101 - 50) * (dx + 1.618 * dy + 2.718 * dz)
		b += (i * 37 % 89 - 44) * (2.718 * dx + dy + 1.618 * dz)
		c += (1 + i % 7) * (tone.R + 1.618 * tone.G + 2.718 * tone.B + 1.414 * normal.X + 2.236 * normal.Y + 3.142 * normal.Z)
	end
	local ecart = ECART * math.sqrt(count)
	return { a, b, c }, ecart * (1 + taille), ecart
end

local function cle(trace: any): string
	return `{#trace.points}:{#trace.corners}`
end

-- Le numéro de cette forme sur Roblox, ou nil si elle n'y est pas
function Connues.trouver(registre: Registre, trace: any): number?
	local semblables = registre[cle(trace)]
	if not semblables then
		return nil
	end
	local mesures, places, aspect = mesurer(trace)
	for _, forme in semblables do
		if math.abs(forme[2] - mesures[1]) < places and math.abs(forme[3] - mesures[2]) < places and math.abs(forme[4] - mesures[3]) < aspect then
			return forme[1]
		end
	end
	return nil
end

function Connues.ajouter(registre: Registre, numero: number, trace: any)
	local key = cle(trace)
	local forme = { numero }
	for i, mesure in (mesurer(trace)) do
		forme[i + 1] = math.round(mesure * 1e5) / 1e5
	end
	registre[key] = registre[key] or {}
	table.insert(registre[key], forme)
end

return Connues
