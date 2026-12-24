-- Formes taillées à facettes plates, fabriquées en code (voir direction-artistique.md) : pavés à
-- arête cassée, prismes, troncs de cône, cailloux et feuillages.
--
-- Chaque forme est fabriquée une fois, puis copiée. Le moteur n'en fait qu'une quarantaine par seconde : on les lui
-- demande d'avance, toutes ensemble, par des constructions à blanc (voir Formes.demander). Après Formes.fermer(), des
-- joueurs sont là : une forme pas encore prête est remplacée par une pièce simple de même taille, le temps de la
-- fabriquer, et les calculs s'étalent sur plusieurs images pour que le jeu reste fluide.
-- Même repli si l'appareil ou le réglage du jeu (« Mesh / Image APIs ») refuse la fabrication.
-- Le serveur fabrique aussi celles que dessinent les appareils : ils les reçoivent toutes faites (voir Formes.partager).
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Moule = require(script.Parent.Moule)

local Formes = {}

export type BoiteOptions = {
	arete: number?, -- largeur de l'arête cassée, en studs (0.08 par défaut)
	haut: { number }?, -- largeurs { x, z } du haut par rapport au bas, pour une forme évasée ou pointue
	uni: boolean?, -- sans l'ombre peinte vers le bas (visages, vitres, lumières)
}
-- color : couleur propre à la face, sous l'ombre peinte ; smooth : direction de la lumière en un point, pour une
-- surface lisse au lieu d'une facette. colors, normals : les mêmes, déjà calculées pour chaque point (voir Moule)
type Face = { points: { Vector3 }, out: Vector3?, color: Color3?, smooth: ((Vector3) -> Vector3)?, colors: { Color3 }?, normals: { Vector3 }? }
type Tint = (center: Vector3, normal: Vector3, height: number) -> Color3

local WHITE = Color3.new(1, 1, 1)
local SHADE = Color3.fromRGB(188, 158, 160) -- ombre peinte au pied de chaque objet
local LEAF_LOW = Color3.fromRGB(150, 176, 160)
local LEAF_HIGH = Color3.fromRGB(255, 255, 206)
local ROCK_LOW = Color3.fromRGB(176, 160, 168)
local EDGE = 0.08
local SEEDS = 5 -- variantes de chaque caillou ou feuillage

-- Une forme à fabriquer, ou toutes celles d'un objet moulé (objet : sa clé). calculer : renvoie leur géométrie ; formes :
-- leurs noms ; prise : un ouvrier s'en occupe ; reste : combien ne sont pas encore sorties ; finie, réussie ou non
type Geometrie = { name: string, faces: { Face }, simples: { any }?, tint: Tint?, collision: Enum.CollisionFidelity? }
type Demande = { key: string, objet: string?, calculer: () -> { Geometrie }, formes: { string }, prise: boolean, reste: number, finie: boolean }
export type Lot = { [string]: Demande } -- par nom de demande

local open = true
local cache: { [string]: MeshPart } = {}
local moules: { [string]: { Moule.Couche } } = {} -- les couches de chaque objet moulé
local demandes: { [string]: Demande } = {}
local failed: { [string]: boolean } = {}
local file: { Demande }, pressees: { Demande } = {}, {} -- à calculer, dans l'ordre ; les pressées passent devant
local calculees: { { demande: Demande, forme: Geometrie } } = {} -- à fabriquer, avant de calculer la suite
local lot: Lot? = nil -- construction à blanc en cours : les formes qu'elle emploie
local presse = false -- ce que demande cette construction est pressé
local provisoires = 0 -- pièces simples posées à la place d'une forme en route
local ouvriers: { [thread]: boolean } = {} -- autant de maillages modifiables en mémoire
local nombre = 0 -- d'ouvriers
-- La mémoire des maillages modifiables est comptée et petite sur l'appareil d'un joueur : on n'en
-- ouvre que quelques-uns à la fois. Le serveur n'a pas cette limite.
local LIMIT = if RunService:IsServer() then 40 else 3
local PARTAGE = "FormesPretes" -- dossier des formes données aux appareils
local TRANCHE = 0.006 -- secondes de calcul par image, au plus, pour tous les ouvriers ensemble, une fois les joueurs là

-- Les ouvriers se partagent une tranche de calcul par image. Appelée souvent, aussi pendant la fonte (voir Moule) : elle
-- fait attendre l'image suivante quand la tranche est finie, et ne fait rien ailleurs que chez un ouvrier.
local image, servie, reprise = 0, -1, 0
local attentes = 0 -- joueurs qui attendent leurs formes pour entrer : on fabrique alors sans compter
RunService.Heartbeat:Connect(function()
	image += 1
end)
local function souffler()
	while not open and attentes == 0 and ouvriers[coroutine.running()] do
		if servie ~= image then
			servie, reprise = image, os.clock()
		end
		if os.clock() - reprise < TRANCHE then
			return
		end
		task.wait()
	end
end
Moule.souffler = souffler

-- Dans Studio : une forme à ajouter à celles que les constructions à blanc demandent d'avance
local function signaler(quand: string, key: string)
	if RunService:IsStudio() then
		warn(`Forme fabriquée {quand} : {key}`)
	end
end

-- Fabrique une forme et la range, si l'appareil ne la refuse pas ; sa géométrie ne sert alors plus
local function fabriquer(forme: Geometrie)
	if not cache[forme.name] then
		local ok, part = pcall(Formes._assemble, forme.faces, forme.tint, forme.collision)
		if ok then
			cache[forme.name] = part
			table.clear(forme.faces)
			table.clear(forme.simples or {})
		end
	end
end

local function finir(demande: Demande)
	for _, name in demande.formes do
		-- Un seul nouvel essai : la demande a pu être refusée parce qu'il y en avait trop à la fois
		if not cache[name] and not failed[demande.key] then
			failed[demande.key] = true
			demandes[demande.key] = nil
		end
	end
	demande.finie = true
end

-- Fabrique tout ce qui est demandé, dans l'ordre, jusqu'au dernier
local function ouvrier()
	local thread = coroutine.running()
	ouvriers[thread] = true
	nombre += 1
	while true do
		local calculee = table.remove(calculees, 1)
		if calculee then
			souffler()
			fabriquer(calculee.forme)
			local demande = calculee.demande
			demande.reste -= 1
			if demande.reste == 0 then
				finir(demande)
			end
			continue
		end
		local demande = table.remove(pressees, 1) or table.remove(file, 1)
		if not demande then
			break
		elseif demande.prise then
			continue -- pressée entre-temps, un autre ouvrier l'a prise
		end
		demande.prise = true
		souffler()
		local ok, result = pcall(demande.calculer)
		if not ok then
			task.spawn(error, `{demande.key} : {result}`, 0)
			demande.finie = true
			continue
		end
		demande.reste, demande.finie = #result, #result == 0
		for i, forme in result do
			demande.formes[i] = forme.name
			table.insert(calculees, { demande = demande, forme = forme })
			if i > 1 and nombre < LIMIT then
				task.spawn(ouvrier)
			end
		end
	end
	nombre -= 1
	ouvriers[thread] = nil
end

-- joueur : c'est un joueur qui les attend pour entrer
function Formes.attendre(demandees: Lot, joueur: boolean?)
	attentes += if joueur then 1 else 0
	for _, demande in demandees do
		while not demande.finie do
			task.wait()
		end
	end
	attentes -= if joueur then 1 else 0
end

local function rien(): { Geometrie }
	return {}
end

-- Sur le serveur : donne ces formes à tous les appareils, une fois prêtes. Celles d'un objet moulé disent d'où elles
-- viennent : l'appareil n'a rien à recalculer
function Formes.partager(demandees: Lot)
	Formes.attendre(demandees)
	local folder = Instance.new("Folder")
	folder.Name = PARTAGE
	local count = 0
	for _, demande in demandees do
		local entiere = true
		for _, name in demande.formes do
			entiere = entiere and cache[name] ~= nil
		end
		if not entiere then
			continue
		end
		for i, name in demande.formes do
			count += 1
			local part = cache[name]:Clone()
			part.Name = name
			if demande.objet then
				local couche = moules[demande.objet][i]
				part:SetAttribute("Objet", demande.objet)
				part:SetAttribute("Matiere", couche.matiere)
				part:SetAttribute("Centre", couche.centre)
			end
			part.Parent = folder
		end
	end
	folder:SetAttribute("Nombre", count)
	folder.Parent = ReplicatedStorage
end

-- Sur un appareil : les prend, dès qu'elles arrivent. limit : secondes d'attente, au plus ; il fabrique ensuite les autres
function Formes.recevoir(limit: number)
	local start = os.clock()
	local folder = ReplicatedStorage:WaitForChild(PARTAGE, limit)
	if not folder then
		return
	end
	local count = folder:GetAttribute("Nombre") :: number
	while #folder:GetChildren() < count and os.clock() - start < limit do
		task.wait()
	end
	if #folder:GetChildren() < count then
		return
	end
	for _, part in folder:GetChildren() do
		local key, objet = part.Name, part:GetAttribute("Objet") :: string?
		cache[key] = part :: MeshPart
		if objet then
			moules[objet] = moules[objet] or {}
			table.insert(moules[objet], { matiere = part:GetAttribute("Matiere"), centre = part:GetAttribute("Centre"), faces = {}, simples = {} } :: any)
			key = "moule:" .. objet
			for _, name in { "Objet", "Matiere", "Centre" } do
				part:SetAttribute(name, nil)
			end
		end
		demandes[key] = { key = key, objet = objet, calculer = rien, formes = {}, prise = true, reste = 0, finie = true }
		part.Name = "Forme"
	end
end

-- La demande de ce nom, mise dans la file si elle est nouvelle. Hors d'une construction à blanc, on l'attend tant que le
-- jeu démarre ; ensuite, une pièce simple la remplacera
local function demander(key: string, calculer: () -> { Geometrie }, objet: string?)
	local devant = presse or not lot -- ce qui se construit pour de bon n'attend pas ce qu'on prépare d'avance
	local demande = demandes[key]
	if not demande then
		demande = { key = key, objet = objet, calculer = calculer, formes = {}, prise = false, reste = 0, finie = false } :: Demande
		demandes[key] = demande
		table.insert(if devant then pressees else file, demande)
		if not lot then
			signaler(if open then "seule au démarrage" else "en cours de partie", key)
		end
		if nombre < LIMIT then
			task.spawn(ouvrier)
		end
	elseif devant and not demande.prise then
		table.insert(pressees, demande)
	end
	if lot then
		lot[key] = demande
	elseif not demande.finie then
		if open then
			Formes.attendre({ [key] = demande })
		else
			provisoires += 1
		end
	end
end

-- Copie de la forme demandée, ou nil s'il faut se contenter d'une pièce simple
local function obtain(key: string, make: () -> ({ Face }, Tint?)): MeshPart?
	demander(key, function()
		local faces, tint = make()
		return { { name = key, faces = faces, tint = tint } }
	end)
	local found = cache[key]
	return if found then found:Clone() else nil
end

-- Maillage à facettes plates. Une fois figé, il projette des ombres et se copie du serveur aux joueurs.
function Formes._assemble(faces: { Face }, tint: Tint?, collision: Enum.CollisionFidelity?): MeshPart
	local low, high = math.huge, -math.huge
	for _, face in faces do
		for _, point in face.points do
			low = math.min(low, point.Y)
			high = math.max(high, point.Y)
		end
	end
	local span = math.max(high - low, 1e-3)
	local mesh = AssetService:CreateEditableMesh()
	-- Couleurs et directions déjà données au maillage : la plupart servent à beaucoup de facettes
	local colorIds: { [string]: number }, normalIds: { [string]: number } = {}, {}
	local function colorId(tone: Color3): number
		-- Une nuance éclaircie peut dépasser le blanc
		local color = Color3.new(math.min(tone.R, 1), math.min(tone.G, 1), math.min(tone.B, 1))
		local key = color:ToHex()
		local id = colorIds[key]
		if not id then
			id = mesh:AddColor(color, 1)
			colorIds[key] = id
		end
		return id
	end
	local function normalId(normal: Vector3): number
		local key = string.format("%d,%d,%d", math.round(normal.X * 500), math.round(normal.Y * 500), math.round(normal.Z * 500))
		local id = normalIds[key]
		if not id then
			id = mesh:AddNormal(normal)
			normalIds[key] = id
		end
		return id
	end
	for f, face in faces do
		if f % 40 == 0 then
			souffler()
		end
		local points = face.points
		local normal: Vector3? = nil
		local center = Vector3.zero
		for i = 2, #points - 1 do
			local cross = (points[i] - points[1]):Cross(points[i + 1] - points[1])
			if cross.Magnitude > 1e-7 and not normal then
				normal = cross.Unit
			end
		end
		for _, point in points do
			center += point / #points
		end
		if normal then
			local flip = normal:Dot(face.out or center) < 0
			local out = if flip then -normal else normal
			local vertices, colors, normals = {}, {}, {}
			local own = face.color or WHITE
			for i, point in points do
				vertices[i] = mesh:AddVertex(point)
				if face.colors then
					colors[i] = colorId(face.colors[i])
				else
					local shade = if tint then tint(center, out, (point.Y - low) / span) else WHITE
					colors[i] = colorId(Color3.new(shade.R * own.R, shade.G * own.G, shade.B * own.B))
				end
				normals[i] = normalId(if face.normals then face.normals[i] elseif face.smooth then face.smooth(point) else out)
			end
			for i = 2, #points - 1 do
				if (points[i] - points[1]):Cross(points[i + 1] - points[1]).Magnitude > 1e-7 then
					local b, c = i, i + 1
					if flip then
						b, c = c, b
					end
					local triangle = mesh:AddTriangle(vertices[1], vertices[b], vertices[c])
					mesh:SetFaceNormals(triangle, { normals[1], normals[b], normals[c] })
					mesh:SetFaceColors(triangle, { colors[1], colors[b], colors[c] })
				end
			end
		end
	end
	local _, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = collision or Enum.CollisionFidelity.Hull })
	mesh:Destroy()
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	return part
end

-- Ombre peinte : plus sombre vers le pied
local function painted(_: Vector3, _: Vector3, height: number): Color3
	local t = math.clamp(height * 1.5, 0, 1)
	return SHADE:Lerp(WHITE, t * t * (3 - 2 * t))
end

-- Pièce simple qui remplace une forme impossible à fabriquer
local function plain(shape: Enum.PartType): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function round(value: number, step: number): number
	return math.max(step, math.round(value / step) * step)
end

----------------------------------------------------------------------------------------------------

-- Faces d'un pavé à arête cassée, centré
local function chamfered(x: number, y: number, z: number, edge: number, top: { number }): { Face }
	-- Sommet du coin (sx, sy, sz) posé sur la face d'axe donné
	local function corner(sx: number, sy: number, sz: number, axis: number): Vector3
		local px = sx * (x / 2 - (if axis == 1 then 0 else edge))
		local py = sy * (y / 2 - (if axis == 2 then 0 else edge))
		local pz = sz * (z / 2 - (if axis == 3 then 0 else edge))
		local t = py / y + 0.5
		return Vector3.new(px * (1 + (top[1] - 1) * t), py, pz * (1 + (top[2] - 1) * t))
	end
	local faces: { Face } = {}
	local function add(...: Vector3)
		table.insert(faces, { points = { ... } })
	end
	for _, s in { -1, 1 } do
		add(corner(s, -1, -1, 1), corner(s, 1, -1, 1), corner(s, 1, 1, 1), corner(s, -1, 1, 1))
		add(corner(-1, s, -1, 2), corner(1, s, -1, 2), corner(1, s, 1, 2), corner(-1, s, 1, 2))
		add(corner(-1, -1, s, 3), corner(1, -1, s, 3), corner(1, 1, s, 3), corner(-1, 1, s, 3))
		for _, t in { -1, 1 } do
			add(corner(s, t, -1, 1), corner(s, t, 1, 1), corner(s, t, 1, 2), corner(s, t, -1, 2))
			add(corner(s, -1, t, 1), corner(s, 1, t, 1), corner(s, 1, t, 3), corner(s, -1, t, 3))
			add(corner(-1, s, t, 2), corner(1, s, t, 2), corner(1, s, t, 3), corner(-1, s, t, 3))
			for _, u in { -1, 1 } do
				add(corner(s, t, u, 1), corner(s, t, u, 2), corner(s, t, u, 3))
			end
		end
	end
	return faces
end

-- Pavé à arête cassée, à sa taille. À réserver aux objets de taille fixe : une forme par taille.
function Formes.boite(size: Vector3, options: BoiteOptions?): BasePart
	local o: BoiteOptions = options or {}
	local x, y, z = round(size.X, 0.02), round(size.Y, 0.02), round(size.Z, 0.02)
	local edge = math.min(o.arete or EDGE, x * 0.4, y * 0.4, z * 0.4)
	local top = o.haut or { 1, 1 }
	local key = string.format("boite:%.2f,%.2f,%.2f,%.3f,%.2f,%.2f,%s", x, y, z, edge, top[1], top[2], tostring(o.uni))
	local part: BasePart = obtain(key, function()
		return chamfered(x, y, z, edge, top), if o.uni then nil else painted
	end) or plain(Enum.PartType.Block)
	if part:IsA("Part") then
		part.Size = size
	end
	return part
end

-- Tronc de cône à pans plats, debout (axe Y), de taille 1 : à étirer avec Size.
-- top : diamètre du haut par rapport au bas (1 : prisme, 0 : pointe, plus de 1 : évasé)
function Formes.tronc(sides: number, top: number): BasePart
	local ratio = math.round(top * 20) / 20
	local widest = math.max(1, ratio)
	return obtain(`tronc:{sides}:{ratio}`, function()
		local low, high = 0.5 / widest, 0.5 * ratio / widest
		local faces: { Face } = {}
		local bottomRing, topRing = {}, {}
		for i = 1, sides do
			local a, b = (i - 0.5) / sides * math.pi * 2, (i + 0.5) / sides * math.pi * 2
			local from, to = Vector3.new(math.cos(a), 0, math.sin(a)), Vector3.new(math.cos(b), 0, math.sin(b))
			local down, up = Vector3.new(0, -0.5, 0), Vector3.new(0, 0.5, 0)
			local points = { from * low + down, from * high + up, to * high + up, to * low + down }
			if high < 1e-3 then
				points = { from * low + down, up, to * low + down }
			end
			table.insert(faces, { points = points, out = (from + to).Unit + Vector3.new(0, low - high, 0) })
			table.insert(bottomRing, from * low + down)
			table.insert(topRing, from * high + up)
		end
		table.insert(faces, { points = bottomRing, out = Vector3.new(0, -1, 0) })
		if high >= 1e-3 then
			table.insert(faces, { points = topRing, out = Vector3.new(0, 1, 0) })
		end
		return faces, painted
	end) or plain(Enum.PartType.Block)
end

-- Épi de blé d'un seul tenant, debout et centré : trois rangs de grains évasés, de plus en plus clairs, et sa
-- pointe. Le même au champ et dans les caisses. Couleurs comprises : laisser la pièce blanche.
local GRAINS = { Vector3.new(0.34, 0.34, 0.28), Vector3.new(0.3, 0.34, 0.24), Vector3.new(0.24, 0.34, 0.22) }
Formes.EPI = Vector3.new(0.44, 1.24, 0.4)
function Formes.epi(dark: Color3, light: Color3, tip: Color3): BasePart
	local part: BasePart = obtain(`epi:{dark:ToHex()}:{light:ToHex()}:{tip:ToHex()}`, function()
		local faces: { Face } = {}
		local function add(size: Vector3, y: number, turn: number, edge: number, top: { number }, color: Color3)
			local at = CFrame.new(0, y - Formes.EPI.Y / 2, 0) * CFrame.Angles(0, turn, 0)
			for _, face in chamfered(size.X, size.Y, size.Z, edge, top) do
				local points, center = {}, Vector3.zero
				for i, point in face.points do
					points[i] = at * point
					center += point
				end
				table.insert(faces, { points = points, out = at:VectorToWorldSpace(center), color = color })
			end
		end
		for i, size in GRAINS do
			add(size, 0.17 + (i - 1) * 0.3, (i - 1) * 0.4, 0.04, { 1.3, 1.3 }, dark:Lerp(light, (i - 1) / 2))
		end
		add(Vector3.new(0.22, 0.32, 0.18), 1.08, 0, 0.02, { 0.2, 0.2 }, tip)
		return faces, painted
	end) or plain(Enum.PartType.Block)
	if part:IsA("Part") then
		part.Size = Formes.EPI * Vector3.new(0.7, 0.95, 0.7)
		part.Color = dark
	else
		part.Color = WHITE
	end
	return part
end

-- Œuf lisse, debout, de taille 1 : le gros bout en bas. À étirer avec Size.
function Formes.oeuf(): BasePart
	return obtain("oeuf", function()
		local sides, rings = 14, 10
		-- Rayon à la hauteur du parallèle j, puis direction de la surface à cet endroit
		local function ring(j: number): (number, number)
			local angle = j / rings * math.pi
			local y = -math.cos(angle) / 2
			return y, math.sin(angle) / 2 * (1 - 0.34 * y - 0.3 * y * y) / 1.013
		end
		local function at(i: number, j: number): Vector3
			local y, radius = ring(j)
			local turn = i / sides * math.pi * 2
			return Vector3.new(math.cos(turn) * radius, y, math.sin(turn) * radius)
		end
		local function smooth(point: Vector3): Vector3
			local flat = Vector3.new(point.X, 0, point.Z)
			if flat.Magnitude < 1e-3 then
				return Vector3.new(0, math.sign(point.Y), 0)
			end
			-- Pente du profil, mesurée autour du point
			local j = math.acos(math.clamp(-point.Y * 2, -1, 1)) / math.pi * rings
			local lowY, lowR = ring(j - 0.1)
			local highY, highR = ring(j + 0.1)
			return (flat.Unit * (highY - lowY) - Vector3.new(0, highR - lowR, 0)).Unit
		end
		local faces: { Face } = {}
		for j = 0, rings - 1 do
			for i = 1, sides do
				local points = if j == 0
					then { at(0, 0), at(i, 1), at(i + 1, 1) }
					elseif j == rings - 1 then { at(i, j), at(0, rings), at(i + 1, j) }
					else { at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j) }
				table.insert(faces, { points = points, smooth = smooth })
			end
		end
		return faces, function(_: Vector3, _: Vector3, height: number): Color3
			return SHADE:Lerp(WHITE, 0.55 + 0.45 * math.clamp(height * 1.4, 0, 1))
		end
	end) or plain(Enum.PartType.Ball)
end

-- Objet moulé (voir Moule) : une pièce par matière, avec son centre dans le repère de l'objet. make remplit le moule ; il
-- n'est appelé qu'une fois par key, qui doit donc dire tout ce qui change la forme ou les couleurs. Une matière refusée par
-- l'appareil revient en pièces simples. fondre : matières rangées avec « lisse » (voir Moule.confondre)
type Morceau = { part: BasePart, centre: CFrame, matiere: string }
local BOITE = Enum.CollisionFidelity.Box

local function couler(make: (Moule.Moule) -> (), fondre: { string }?): { Moule.Couche }
	local moule = Moule.new()
	Moule.confondre(moule, fondre or {})
	make(moule)
	return Moule.couches(moule)
end

function Formes.moule(key: string, make: (Moule.Moule) -> (), collisions: { [string]: Enum.CollisionFidelity }?, fondre: { string }?): { Morceau }
	local objet = "moule:" .. key
	demander(objet, function()
		local couches = moules[key] or couler(make, fondre)
		moules[key] = couches
		local formes: { Geometrie } = {}
		for i, couche in couches do
			local collision = collisions and collisions[couche.matiere] or BOITE
			formes[i] = { name = `{objet}:{couche.matiere}`, faces = couche.faces, simples = couche.simples, collision = collision }
		end
		return formes
	end, key)
	local couches = moules[key]
	if not couches then
		if lot then
			return {} -- à blanc : un ouvrier s'en charge
		end
		couches = couler(make, fondre)
		moules[key] = couches
	end
	local result: { Morceau } = {}
	for _, couche in couches do
		local found = cache[`{objet}:{couche.matiere}`]
		if found then
			table.insert(result, { part = found:Clone(), centre = CFrame.new(couche.centre), matiere = couche.matiere })
		elseif not lot then
			for _, simple in couche.simples do
				local spare = plain((Enum.PartType :: any)[simple.forme])
				spare.Size = simple.size
				spare.Color = simple.color
				table.insert(result, { part = spare, centre = simple.cf, matiere = couche.matiere })
			end
		end
	end
	return result
end

-- Prisme couché (axe X), de taille 1 : mêmes conventions qu'une pièce en cylindre
function Formes.prisme(sides: number): BasePart
	return obtain(`prisme:{sides}`, function()
		local faces: { Face } = {}
		local left, right = {}, {}
		for i = 1, sides do
			local a, b = (i - 0.5) / sides * math.pi * 2, (i + 0.5) / sides * math.pi * 2
			local from, to = Vector3.new(0, math.cos(a), math.sin(a)) / 2, Vector3.new(0, math.cos(b), math.sin(b)) / 2
			local l, r = Vector3.new(-0.5, 0, 0), Vector3.new(0.5, 0, 0)
			table.insert(faces, { points = { from + l, from + r, to + r, to + l }, out = from + to })
			table.insert(left, from + l)
			table.insert(right, from + r)
		end
		table.insert(faces, { points = left, out = Vector3.new(-1, 0, 0) })
		table.insert(faces, { points = right, out = Vector3.new(1, 0, 0) })
		-- Debout, l'axe X devient la hauteur : chaque face prend une seule teinte, sans dégradé
		return faces, function(_: Vector3, normal: Vector3): Color3
			return SHADE:Lerp(WHITE, 0.82 + 0.18 * math.abs(normal.Y))
		end
	end) or plain(Enum.PartType.Cylinder)
end

-- Touffe d'herbe : trois brins pointus en éventail, environ 1 de haut, à étirer avec Size.
-- variant : sa disposition
function Formes.touffe(variant: number): BasePart
	return obtain(`touffe:{variant}`, function()
		local random = Random.new(variant)
		local faces: { Face } = {}
		for i = 1, 3 do
			local yaw = i / 3 * math.pi * 2 + random:NextNumber(-0.4, 0.4)
			local out = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
			local side = Vector3.new(-out.Z, 0, out.X)
			local foot = out * 0.1
			local tip = out * random:NextNumber(0.3, 0.55) + Vector3.new(0, random:NextNumber(0.65, 1), 0)
			local a, b, c = foot - side * 0.16, foot + side * 0.16, foot + out * 0.14
			table.insert(faces, { points = { a, b, tip }, out = -out })
			table.insert(faces, { points = { b, c, tip }, out = out + side })
			table.insert(faces, { points = { c, a, tip }, out = out - side })
		end
		return faces, painted
	end) or plain(Enum.PartType.Block)
end

-- Disque plat de taille 1, face vers -Z, sans ombre peinte : yeux, joues, bouches (voir Visage).
-- Size : largeur, hauteur, épaisseur.
function Formes.pastille(): BasePart
	return obtain("pastille", function()
		local faces: { Face } = {}
		local front, back = {}, {}
		local f, b = Vector3.new(0, 0, -0.5), Vector3.new(0, 0, 0.5)
		for i = 1, 24 do
			local a, c = i / 24 * math.pi * 2, (i + 1) / 24 * math.pi * 2
			local from, to = Vector3.new(math.cos(a), math.sin(a), 0) / 2, Vector3.new(math.cos(c), math.sin(c), 0) / 2
			table.insert(faces, { points = { from + f, from + b, to + b, to + f }, out = from + to })
			table.insert(front, from + f)
			table.insert(back, from + b)
		end
		table.insert(faces, { points = front, out = Vector3.new(0, 0, -1) })
		table.insert(faces, { points = back, out = Vector3.new(0, 0, 1) })
		return faces, nil
	end) or plain(Enum.PartType.Block)
end

-- Icosaèdre de départ des formes à facettes
local G = (1 + math.sqrt(5)) / 2
local CORNERS = {
	Vector3.new(-1, G, 0), Vector3.new(1, G, 0), Vector3.new(-1, -G, 0), Vector3.new(1, -G, 0),
	Vector3.new(0, -1, G), Vector3.new(0, 1, G), Vector3.new(0, -1, -G), Vector3.new(0, 1, -G),
	Vector3.new(G, 0, -1), Vector3.new(G, 0, 1), Vector3.new(-G, 0, -1), Vector3.new(-G, 0, 1),
}
local TRIANGLES = {
	{ 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 },
	{ 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
	{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 },
	{ 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 },
}

-- Finesse (20, 80 ou 320 faces) et irrégularité de chaque genre
local KINDS = {
	boule = { level = 1, jitter = 0 },
	caillou = { level = 0, jitter = 0.14 },
	rocher = { level = 1, jitter = 0.14 },
	feuillage = { level = 1, jitter = 0.14 },
	colline = { level = 2, jitter = 0.05 },
}

-- Forme ronde à facettes, de taille 1 : à étirer avec Size.
-- kind : "boule", "caillou", "rocher", "feuillage" ou "colline". seed : variante, n'importe quel entier.
function Formes.facettes(kind: string, seed: number?): BasePart
	local settings = KINDS[kind]
	local variant = if settings.jitter > 0 then (seed or 0) % SEEDS else 0
	return obtain(`{kind}:{variant}`, function()
		local random = Random.new(variant * 17 + 3)
		local moved: { [string]: Vector3 } = {}
		local function at(direction: Vector3): Vector3
			local d = direction.Unit
			local key = string.format("%d,%d,%d", math.round(d.X * 500), math.round(d.Y * 500), math.round(d.Z * 500))
			if not moved[key] then
				moved[key] = d * 0.5 * random:NextNumber(1 - settings.jitter, 1)
			end
			return moved[key]
		end
		local faces: { Face } = {}
		local function split(a: Vector3, b: Vector3, c: Vector3, level: number)
			if level == 0 then
				table.insert(faces, { points = { at(a), at(b), at(c) } })
				return
			end
			local ab, bc, ca = (a + b).Unit, (b + c).Unit, (c + a).Unit
			split(a, ab, ca, level - 1)
			split(ab, b, bc, level - 1)
			split(ca, bc, c, level - 1)
			split(ab, bc, ca, level - 1)
		end
		for _, t in TRIANGLES do
			split(CORNERS[t[1]].Unit, CORNERS[t[2]].Unit, CORNERS[t[3]].Unit, settings.level)
		end
		if kind == "boule" then
			return faces, painted
		end
		-- Chaque facette a sa propre nuance, plus claire vers le ciel
		local shades = Random.new(variant + 5)
		local leafy = kind == "feuillage" or kind == "colline"
		local last, nuance = Vector3.zero, 0
		return faces, function(center: Vector3, normal: Vector3): Color3
			if center ~= last then
				last = center
				nuance = shades:NextNumber(-0.1, 0.12)
			end
			if leafy then
				return LEAF_LOW:Lerp(LEAF_HIGH, math.clamp(0.37 + center.Y * 0.5 + normal.Y * 0.28 + nuance, 0, 1))
			end
			return ROCK_LOW:Lerp(WHITE, math.clamp(0.55 + center.Y * 0.5 + nuance, 0, 1))
		end
	end) or plain(Enum.PartType.Ball)
end

----------------------------------------------------------------------------------------------------

-- Fabrique en même temps toutes les formes que demande essai, bien plus vite qu'une par une. essai est exécuté à blanc,
-- sans jamais attendre : les formes pas encore prêtes y manquent, et ce qu'il construit est à jeter. passeDevant : avant les
-- formes déjà demandées. Renvoie toutes celles qu'il emploie, à donner à Formes.attendre avant de construire pour de bon.
function Formes.demander(essai: () -> (), passeDevant: boolean?): Lot
	local demandees: Lot = {}
	lot, presse = demandees, passeDevant == true
	local ok, problem = pcall(essai)
	lot, presse = nil, false
	if not ok then
		error(problem, 0)
	end
	return demandees
end

-- Pareil, et attend qu'elles soient prêtes
function Formes.preparer(essai: () -> (), passeDevant: boolean?)
	Formes.attendre(Formes.demander(essai, passeDevant))
end

-- Combien de fois une pièce simple a pris, depuis le début, la place d'une forme en route : ce qui a été construit
-- pendant que ce nombre montait est à refaire une fois les formes prêtes
function Formes.provisoires(): number
	return provisoires
end

-- Fabrique d'avance toutes les formes étirables. À appeler au tout début du démarrage.
function Formes.prechauffer()
	Formes.pastille()
	Formes.oeuf()
	for _, sides in { 6, 8, 12 } do
		Formes.prisme(sides)
	end
	for kind, settings in KINDS do
		for seed = 0, if settings.jitter > 0 then SEEDS - 1 else 0 do
			Formes.facettes(kind, seed)
		end
	end
end

-- Fin du démarrage : plus aucune fabrication ne fait attendre l'appelant
function Formes.fermer()
	open = false
end

return Formes
