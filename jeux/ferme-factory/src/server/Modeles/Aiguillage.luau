-- L'aiguillage au départ d'une dérivation : une plateforme à plat où le longeron de droite s'ouvre d'équerre sur le deuxième tapis.
-- Un bras pousseur, entraîné par son moteur, se met en travers pour y envoyer un sac, ou se range le long du bord pour le laisser
-- filer. Les rambardes tournent d'un tapis à l'autre. Repère : au milieu de l'aiguillage, sur le tapis ; -Z dans le sens de la
-- marche, la dérivation part vers +X.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Convoyeurs = require(ReplicatedStorage.Shared.Convoyeurs)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Bloc = require(script.Parent.Bloc)
local Chassis = require(script.Parent.Chassis)
local Logos = require(script.Parent.Logos)
local Roues = require(script.Parent.Roues)

local Aiguillage = {}

local C = Palette.couleurs
local V, CF = Vector3.new, CFrame.new
local clair, sombre = Palette.clair, Palette.sombre
local tourne = Roues.tourne
local COUCHE, DEVANT = Roues.COUCHE, Roues.DEVANT

local LOOK = Config.BeltLook
local DEMI, BORD, RAMPE, TAPIS = Chassis.DEMI, Chassis.BORD, Chassis.RAMPE, Chassis.TAPIS
local AVANT = 2.3 -- la plateforme commence là, en amont du milieu
local APRES = LOOK.fork.joint -- et finit là, en aval
local RAIL = BORD + 0.07 -- du milieu d'un tapis à sa rambarde
local ROND = 0.5 -- rayon des rambardes qui tournent
local PIVOT = CF(-1.4, 0.38, 0.95) -- l'axe du bras, sur le longeron de gauche
local LONG = 3.3 -- du bras

-- La plateforme prend la place du tapis entre ces deux distances de son départ
function Aiguillage.fenetre(fourche: Convoyeurs.Fourche): (number, number)
	return fourche.milieu - AVANT, fourche.suite
end

-- Un tracé qui passe par ces points, pour y tirer un longeron ou une rambarde
local function suivre(points: { Vector3 }): Convoyeurs.Trace
	local trace = { points = {}, sens = {}, starts = {}, length = 0 }
	for i, point in points do
		local along = (points[math.min(i + 1, #points)] - points[math.max(i - 1, 1)]).Unit
		trace.length += if i > 1 then (point - points[i - 1]).Magnitude else 0
		trace.points[i], trace.sens[i], trace.starts[i] = { point.X, point.Y, point.Z }, { along.X, along.Y, along.Z }, trace.length
	end
	return trace
end

-- Cornière de fer à l'angle de deux longerons, ses boulons. s : 1 en amont, -1 en aval
local function corniere(m: any, s: number)
	local long, thick = 0.72, 0.09
	m.metal:pave(V(thick, 0.62, long), CF(BORD + thick / 2, -0.2, s * (BORD + long / 2)), C.fer, { uni = true })
	m.metal:pave(V(long, 0.62, thick), CF(BORD + long / 2, -0.2, s * (BORD + thick / 2)), C.fer, { uni = true })
	-- Gousset à plat sur les deux longerons
	m.metal:contour({ Vector2.new(DEMI, DEMI), Vector2.new(DEMI + 0.95, DEMI), Vector2.new(DEMI + 0.95, BORD), Vector2.new(BORD, DEMI + 0.95), Vector2.new(DEMI, DEMI + 0.95) }, 0.06, CF(0, 0.17, 0) * tourne(90 * s, 0, 0), C.acier, { uni = true })
	for _, k in { 0.22, 0.52 } do
		m.lisse:losange(V(0.1, 0.18, 0.18), CF(BORD + thick + 0.02, -0.2, s * (BORD + k)), C.acier, { uni = true })
		m.lisse:losange(V(0.18, 0.18, 0.1), CF(BORD + k, -0.2, s * (BORD + thick + 0.02)), C.acier, { uni = true })
	end
end

-- Moteur du bras, dehors, sur sa console ; un feu dessus, vert quand il tourne
local MOTEUR = CF(-2.28, 0, 0.95)
local function commande(m: any)
	-- Console et sa jambe
	m.metal:pave(V(1.4, 0.12, 1.1), CF(-2.15, -0.42, 0.95), C.fer, { uni = true })
	for _, z in { 0.5, 1.4 } do
		m.metal:pave(V(0.1, 1.1, 0.12), CF(-2.1, -0.86, z) * tourne(0, 0, 52), C.fer, { uni = true })
	end
	-- Réducteur, puis le moteur à ailettes vers l'amont
	m.lisse:pave(V(0.95, 0.78, 0.95), MOTEUR * CF(0, 0.04, 0), C.turquoise, { arete = 0.12, force = 0.5 })
	m.lisse:pave(V(1.05, 0.12, 1.05), MOTEUR * CF(0, 0.12, 0), sombre(C.turquoise, 0.2), { arete = 0.03, uni = true })
	local fins: { { any } } = { { 0.26, 0 }, { 0.36, 0.05 } }
	for i = 0, 3 do
		table.insert(fins, { 0.4, 0.1 + i * 0.17, clair(C.turquoise, 0.08) })
		table.insert(fins, { 0.4, 0.18 + i * 0.17, sombre(C.turquoise, 0.3) })
		table.insert(fins, { 0.33, 0.18 + i * 0.17, sombre(C.turquoise, 0.3) })
		table.insert(fins, { 0.33, 0.27 + i * 0.17 })
	end
	table.insert(fins, { 0.38, 0.84, C.fer })
	table.insert(fins, { 0.28, 0.98, C.fer })
	m.lisse:tour(fins, MOTEUR * CF(0, 0.04, 0.46) * tourne(90, 0, 0), C.turquoise, { pans = 8, uni = true })
	-- Le bras de transmission passe sous la lisse et porte l'axe du bras
	m.metal:pave(V(1.1, 0.16, 0.42), CF(-1.8, 0.24, 0.95), C.acier, { arete = 0.03, uni = true })
	m.metal:tour({ { 0.27, 0 }, { 0.27, 0.1 }, { 0.2, 0.14 } }, CF(-1.4, 0.24, 0.95), C.fer, { pans = 8, uni = true })
	-- Mât du feu
	m.metal:tour({ { 0.12, 0 }, { 0.06, 0.08 }, { 0.06, 0.95 }, { 0.2, 1 }, { 0.2, 1.1 } }, MOTEUR * CF(0, 0.42, 0), C.fer, { pans = 6, uni = true })
	m.lisse:tube({ V(-2.6, -0.1, 0.6), V(-2.85, -0.4, 0.4), V(-2.3, -0.75, -0.4), V(-1.62, -0.62, -0.9) }, 0.1, C.encre, { pans = 5, uni = true, rayon = 0.2, segments = 2 })
end

-- Cellule qui voit arriver les sacs : deux boîtiers face à face sur leurs pattes, un œil rouge
local function cellule(m: any)
	for _, s in { -1, 1 } do
		local cf = CF(s * (BORD - 0.12), 0, AVANT - 0.32)
		m.metal:pave(V(0.08, 0.66, 0.16), cf * CF(0, 0.42, 0), C.fer, { uni = true })
		m.lisse:pave(V(0.24, 0.32, 0.3), cf * CF(-s * 0.06, 0.74, 0), C.turquoise, { arete = 0.05, uni = true })
		m.lisse:cylindre(0.05, 0.16, cf * CF(-s * 0.2, 0.74, 0) * COUCHE, C.rouge, 8, { uni = true })
	end
end

-- Poteau d'angle et ses deux flèches de bois : ce que chaque côté fait de la farine
local function fleche(m: any, item: string, cf: CFrame, color: Color3)
	local long, half = 1.75, 0.46
	-- La planche, sa pointe vers +X du repère, lue des deux faces
	m.bois:contour({ Vector2.new(-0.2, -half), Vector2.new(long - 0.5, -half), Vector2.new(long, 0), Vector2.new(long - 0.5, half), Vector2.new(-0.2, half) }, 0.16, cf, color, { uni = true, arete = 0.04 })
	for _, s in { -1, 1 } do
		Logos.pastille(m, item, cf * CF(0.55, 0, s * 0.09) * tourne(0, if s > 0 then 180 else 0, 0), 0.82)
	end
end

local function poteau(m: any, tout: string, cote: string)
	local at = CF(RAIL + 0.3, 0, -RAIL - 0.3)
	m.bois:pave(V(0.26, 4.1, 0.26), at * CF(0, 1.45, 0), C.bois, { axe = 2, arete = 0.05, uni = true })
	m.metal:pave(V(0.62, 0.3, 0.62), at * CF(-0.14, -0.3, 0.14), C.fer, { uni = true })
	m.metal:tour({ { 0.24, 0 }, { 0.2, 0.1 }, { 0, 0.24 } }, at * CF(0, 3.5, 0), C.fer, { pans = 6, uni = true })
	-- Tout droit vers -Z, et de côté vers +X
	fleche(m, tout, at * CF(0, 2.95, 0) * tourne(0, 90, 0), C.boisClair)
	fleche(m, cote, at * CF(0, 1.95, 0), C.boisClair)
end

-- La plateforme. bout : de son milieu au tapis de la dérivation ; tout, cote : ce qu'on fait de chaque côté
local function plateforme(bout: number, tout: string, cote: string): (any) -> ()
	return function(m: any)
		local tronc = suivre({ V(0, 0, AVANT), V(0, 0, -APRES) })
		local branche = suivre({ V(0, 0, 0), V(bout, 0, 0) })
		-- Le tronc : son tapis, le longeron de gauche d'un seul tenant, celui de droite ouvert à la largeur de la dérivation
		Chassis.tirer(m.lisse, tronc, 0, tronc.length, Chassis.barre(0, -0.07, LOOK.width, 0.14), TAPIS)
		Chassis.tirer(m.lisse, tronc, 0, tronc.length, Chassis.barre(0, -0.46, LOOK.width - 0.3, 0.08), sombre(TAPIS, 0.2))
		Chassis.longeron(m, tronc, 0, tronc.length, -1, 1, true, true)
		Chassis.longeron(m, tronc, 0, AVANT - DEMI, 1, 2, true, true)
		Chassis.longeron(m, tronc, AVANT + DEMI, tronc.length, 1, 0, true, true)
		-- Ceux de la dérivation partent de là, d'équerre
		for _, s in { -1, 1 } do
			Chassis.longeron(m, branche, BORD, bout, s, 1 + s, true, true)
			corniere(m, s)
		end
		-- Traverses dessous, et les ferrures du côté fermé
		for i, z in { AVANT - 0.3, 0.75, -0.75, -APRES + 0.5 } do
			m.bois:pave(V(LOOK.width + 0.1, 0.2, 0.32), CF(0, -0.7, z), C.boisSombre, { uni = true })
			m.metal:pave(V(0.44, 0.8, 0.46), CF(-DEMI - 0.18, -0.17, z), C.fer, { uni = true })
			m.lisse:losange(V(0.14, 0.2, 0.2), CF(-BORD - 0.05, -0.2, z), C.acier, { uni = true })
			if i % 3 == 1 then
				m.metal:pave(V(0.44, 0.8, 0.46), CF(DEMI + 0.18, -0.17, z), C.fer, { uni = true })
				m.lisse:losange(V(0.14, 0.2, 0.2), CF(BORD + 0.05, -0.2, z), C.acier, { uni = true })
			end
		end
		-- Le passage d'un tapis à l'autre : une tôle, deux rouleaux fous, et le tambour où le deuxième tapis fait demi-tour
		m.metal:pave(V(0.62, 0.05, DEMI * 2), CF(DEMI + 0.3, -0.1, 0), sombre(C.acier, 0.25), { uni = true })
		m.lisse:pave(V(0.62, 0.5, DEMI * 2 - 0.02), CF(DEMI + 0.3, -0.4, 0), sombre(TAPIS, 0.2), { uni = true })
		for _, x in { DEMI + 0.13, DEMI + 0.36 } do
			m.lisse:cylindre(DEMI * 2 - 0.04, 0.2, CF(x, -0.08, 0) * DEVANT, C.acier, 8, { uni = true })
		end
		local start = DEMI + 0.62
		m.lisse:cylindre(DEMI * 2 - 0.02, 0.3, CF(start, -0.15, 0) * DEVANT, TAPIS, 10, { uni = true })
		Chassis.tirer(m.lisse, branche, start, bout, Chassis.barre(0, -0.07, LOOK.width, 0.14), TAPIS)
		Chassis.tirer(m.lisse, branche, start, bout, Chassis.barre(0, -0.46, LOOK.width - 0.3, 0.08), sombre(TAPIS, 0.2))
		-- Même joint en aval, où le tapis suivant prend le relais
		m.lisse:cylindre(LOOK.width - 0.04, 0.14, CF(0, -0.03, -APRES + 0.12) * COUCHE, C.acier, 8, { uni = true })
		-- Rambardes : d'un seul tenant à gauche ; à droite, elles tournent vers la dérivation
		Chassis.rampe(m, tronc, 0, tronc.length, -RAIL, { 0.9, 2.5, 4.1 })
		for _, s in { -1, 1 } do
			local points = { V(RAIL, 0, if s > 0 then AVANT else -APRES) }
			for i = 0, 4 do
				local angle = math.rad(90 * i / 4)
				table.insert(points, V(RAIL + ROND * (1 - math.cos(angle)), 0, s * (RAIL + ROND * (1 - math.sin(angle)))))
			end
			table.insert(points, V(bout, 0, s * RAIL))
			local rail = suivre(points)
			Chassis.rampe(m, rail, 0, rail.length, 0, { rail.starts[2], rail.starts[6] })
		end
		cellule(m)
		commande(m)
		poteau(m, tout, cote)
	end
end

-- Le bras, rangé vers -Z depuis son axe : une poutrelle jaune rayée de noir, des rouleaux debout sur la face qui pousse, un bout
-- de caoutchouc
local function bras(m: any)
	local high, z0, z1 = 0.62, -0.2, -LONG + 0.12
	m.metal:tour({ { 0.24, 0 }, { 0.24, high }, { 0.16, high + 0.08 }, { 0.16, high + 0.16 }, { 0, high + 0.2 } }, CFrame.identity, C.acier, { pans = 10, uni = true })
	m.lisse:pave(V(0.12, high - 0.1, z0 - z1), CF(-0.02, high / 2, (z0 + z1) / 2), C.jaune, { arete = 0.03, uni = true })
	local n = 5
	local step = (z0 - z1) / n
	for i = 0, n - 1 do
		local a = z0 - i * step - 0.06
		m.lisse:face({ V(-0.085, 0.07, a), V(-0.085, 0.07, a - step * 0.45), V(-0.085, high - 0.07, a - step * 0.85), V(-0.085, high - 0.07, a - step * 0.4) }, V(-1, 0, 0), C.encre)
	end
	-- Les deux semelles qui tiennent les rouleaux ; celle du dessus est jaune, on suit le bras de loin
	for i, y in { 0.06, high - 0.06 } do
		m.lisse:pave(V(0.26, 0.06, z0 - z1), CF(0.05, y, (z0 + z1) / 2), if i == 1 then C.fer else C.jaune, { uni = true })
	end
	local rollers = 8
	for i = 0, rollers - 1 do
		m.lisse:cylindre(high - 0.16, 0.18, CF(0.12, high / 2, z0 - 0.14 - i * (z0 - z1 - 0.28) / (rollers - 1)), if i % 2 == 0 then C.creme else clair(C.acier, 0.2), 6, { uni = true })
	end
	m.lisse:cylindre(high, 0.26, CF(0.02, high / 2, z1), C.encre, 8, { uni = true })
end

-- Le feu du moteur, comme sur un carter
local function feu(m: any)
	m.lumiere:tour({ { 0.17, 0 }, { 0.17, 0.18 }, { 0.1, 0.3 }, { 0, 0.34 } }, CFrame.identity, Color3.new(1, 1, 1), { pans = 8, uni = true })
end

-- Ce qu'on fait de l'objet porté, à l'arrivée d'un convoyeur
local function produit(key: string): string
	return Config.Recipes[Config.Belts[key].to].output
end

-- Pose l'aiguillage d'une dérivation. base : repère de la ferme ; eteint : la couleur de son feu à l'arrêt
function Aiguillage.build(parent: Instance, base: CFrame, key: string, eteint: Color3): Model
	local fourche = Convoyeurs.fourche(Config, key) :: Convoyeurs.Fourche
	local model = Bloc.model(parent, "Aiguillage")
	local axe = Chassis.cadre(Convoyeurs.trace(Config, fourche.on), fourche.milieu)
	local bout = axe:PointToObjectSpace(Chassis.cadre(Convoyeurs.trace(Config, key), fourche.bord).Position).X
	local cf = base * axe
	Bloc.moule(model, "convoyeur:aiguillage:" .. key, cf, plateforme(bout, produit(fourche.on), produit(key)), { fondre = { "metal" } })
	for _, part in Bloc.moule(model, "convoyeur:temoin:aiguillage", cf * MOTEUR * CF(0, 1.52, 0), feu, { teinte = { lumiere = eteint } }) do
		part.Name = "Temoin"
		part:SetAttribute("Tronc", true)
	end
	for _, part in Bloc.moule(model, "convoyeur:bras", cf * PIVOT, bras, { fondre = { "metal" }, mobile = true }) do
		part.Name = "Bras"
	end
	-- On y marche, et on se laisse porter tout droit ou de côté
	local function sol(size: Vector3, at: CFrame): Part
		local floor = Bloc.mur(model, size, cf * at * CF(0, -0.65, 0), Enum.Material.Wood)
		floor.Name = "Tapis"
		return floor
	end
	sol(V(BORD * 2, 1.2, AVANT + APRES + 0.3), CF(0, 0, (AVANT - APRES) / 2)):SetAttribute("Tronc", true)
	sol(V(BORD * 2, 1.2, bout - BORD + 0.15), CF((bout + BORD) / 2, 0, 0) * tourne(0, -90, 0))
	local high = RAMPE + 0.6
	Bloc.mur(model, V(0.3, high, AVANT + APRES), cf * CF(-RAIL, RAMPE / 2 - 0.2, (AVANT - APRES) / 2), Enum.Material.Wood)
	for _, side in { { AVANT, 1 }, { APRES, -1 } } do
		local long = side[1] - RAIL + 0.15
		Bloc.mur(model, V(0.3, high, long), cf * CF(RAIL, RAMPE / 2 - 0.2, side[2] * (side[1] - long / 2)), Enum.Material.Wood)
		Bloc.mur(model, V(bout - RAIL + 0.15, high, 0.3), cf * CF((bout + RAIL - 0.15) / 2, RAMPE / 2 - 0.2, side[2] * RAIL), Enum.Material.Wood)
	end
	return model
end

return Aiguillage
