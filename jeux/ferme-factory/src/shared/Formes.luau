-- Formes taillées à facettes plates, fabriquées en code (voir direction-artistique.md) : pavés à
-- arête cassée, prismes, troncs de cône et cailloux.
--
-- Chaque forme est fabriquée une fois, puis copiée. Le moteur n'en fait qu'une quarantaine par seconde : on les lui
-- demande d'avance, toutes ensemble, par des constructions à blanc (voir Formes.demander), et rien ne se construit pour de
-- bon avant d'avoir les siennes (voir Formes.prete). Tant qu'un joueur attend devant son écran de chargement (voir
-- Formes.hater), on fabrique à plein régime. Sinon, des joueurs jouent : les calculs s'étalent sur plusieurs images, et le
-- moteur reçoit les formes une à une, avec une pause entre deux.
-- Après Formes.fermer(), une forme qu'il faudrait quand même attendre est remplacée par une pièce simple de même taille.
-- Même repli si l'appareil ou le réglage du jeu (« Mesh / Image APIs ») refuse la fabrication.
-- Le serveur fabrique aussi celles que dessinent les appareils : ils les reçoivent toutes faites (voir Formes.partager). En
-- dernier et sans se presser, il donne aux objets détaillés une version allégée, que les appareils montrent de loin (voir
-- Formes.leger).
-- Celles que Roblox garde déjà se reprennent toutes faites (voir server/Registre) : le moteur n'a rien à fabriquer, et chaque
-- appareil ne les télécharge qu'une fois. Un modèle qui vient de changer n'y est plus : il se fabrique.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(script.Parent.Config)
local Connues = require(script.Parent.Connues)
local Moule = require(script.Parent.Moule)
local Telechargement = require(script.Parent.Telechargement)

local Formes = {}

export type BoiteOptions = {
	arete: number?, -- largeur de l'arête cassée, en studs (0.08 par défaut)
	haut: { number }?, -- largeurs { x, z } du haut par rapport au bas, pour une forme évasée ou pointue
	uni: boolean?, -- sans l'ombre peinte vers le bas (visages, vitres, lumières)
}
-- color : couleur propre à la face, sous l'ombre peinte. colors, normals : couleur et direction de la lumière déjà calculées
-- pour chaque point (voir Moule)
type Face = { points: { Vector3 }, out: Vector3?, color: Color3?, colors: { Color3 }?, normals: { Vector3 }? }
type Tint = (center: Vector3, normal: Vector3, height: number) -> Color3

local WHITE = Color3.new(1, 1, 1)
local SHADE = Color3.fromRGB(188, 158, 160) -- ombre peinte au pied de chaque objet
local ROCK_LOW = Color3.fromRGB(176, 160, 168)
local EDGE = 0.08
local SEEDS = 5 -- variantes de caillou

-- Une forme à fabriquer, ou toutes celles d'un objet moulé (objet : sa clé). calculer : renvoie leur géométrie ; formes :
-- leurs noms ; prise : un ouvrier s'en occupe ; reste : combien ne sont pas encore sorties ; finie, réussie ou non
type Geometrie = { name: string, faces: { Face }, simples: { any }?, tint: Tint?, collision: Enum.CollisionFidelity? }
type Demande = { key: string, objet: string?, calculer: () -> { Geometrie }, formes: { string }, prise: boolean, reste: number, finie: boolean }
export type Lot = { [string]: Demande } -- par nom de demande
-- Une forme prête à remettre au moteur. tones et normals : chaque nuance et chaque direction une seule fois ; toneOf, normalOf :
-- leur rang pour chaque point ; corners : les trois points de chaque triangle, à la suite
type Trace = {
	points: { Vector3 },
	tones: { Color3 },
	normals: { Vector3 },
	toneOf: { number },
	normalOf: { number },
	corners: { number },
}
-- Un objet posé, à alléger. numeros : celui de la version allégée de chaque matière ; poids : ses triangles ; poses : combien de
-- fois il est posé
type Objet = {
	key: string,
	make: (Moule.Moule) -> (),
	fondre: { string }?,
	numeros: { [string]: number },
	poids: number,
	poses: number,
}

local open = true
-- Les formes enregistrées sur Roblox, écrites par outils/enregistrer.luau
local registre: Connues.Registre = if RunService:IsServer() then (require :: any)(ServerScriptService:WaitForChild("Jeu").Registre) else {}
local refus = 0 -- formes que Roblox n'a pas rendues
local cache: { [string]: MeshPart } = {}
-- Les formes faites, par empreinte : le bois de deux caisses, la jambe de deux tenues ne se fabriquent qu'une fois. false : elle
-- est en train de se faire
local jumelles: { [string]: MeshPart | false } = {}
local moules: { [string]: { Moule.Couche } } = {} -- les couches de chaque objet moulé
local demandes: { [string]: Demande } = {}
local failed: { [string]: boolean } = {}
local file: { Demande }, pressees: { Demande } = {}, {} -- à calculer, dans l'ordre ; les pressées passent devant
local legers: { [string]: Objet } = {} -- par objet moulé
local alleges: { Objet } = {} -- ceux qui l'attendent encore
local allegement: Folder? = nil -- où elles arrivent, une fois permises
local allegeurs = 0 -- combien s'en occupent
local compte = 0 -- de numéros donnés
local calculees: { { demande: Demande, forme: Geometrie } } = {} -- à fabriquer, avant de calculer la suite
local lot: Lot? = nil -- construction à blanc en cours : les formes qu'elle emploie
local presse = false -- ce que demande cette construction est pressé
local prets: { [string]: { lot: Lot, presse: boolean } | true } = {} -- par aspect (voir Formes.prete) ; true : tout est là
local manquent: { [string]: Lot } = {} -- les aspects demandés dont les formes sont en route
local ouvriers: { [thread]: boolean } = {} -- autant de maillages modifiables en mémoire
local nombre = 0 -- d'ouvriers
-- La mémoire des maillages modifiables est comptée et petite sur l'appareil d'un joueur : on n'en
-- ouvre que quelques-uns à la fois. Le serveur n'a pas cette limite.
local LIMIT = if RunService:IsServer() then 40 else 3
local PARTAGE = "FormesPretes" -- dossiers des formes données aux appareils : ce nom, puis celui de la livraison
local LOIN = "FormesLoin" -- dossier des versions allégées
local TRANCHE = 0.006 -- secondes de calcul par image, au plus, pour tous les ouvriers ensemble, une fois les joueurs là

-- Les ouvriers se partagent une tranche de calcul par image. Appelée souvent, aussi pendant la fonte (voir Moule) : elle
-- fait attendre l'image suivante quand la tranche est finie, et ne fait rien ailleurs que chez un ouvrier.
local image, servie, reprise = 0, -1, 0
local attentes = 0 -- joueurs devant leur écran de chargement : on fabrique alors sans compter
RunService.Heartbeat:Connect(function()
	image += 1
end)
local function tranquille(): boolean
	return not open and attentes == 0
end
local function souffler()
	while tranquille() and ouvriers[coroutine.running()] do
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

-- Ce que rend le moteur, ou la raison de son refus. Il peut aussi ne jamais répondre (voir garer) : on ne l'attend pas toujours
local enCours = 0 -- demandes auxquelles il n'a pas encore répondu
local fermeture = false
local function interroger(demande: () -> any): (boolean, any)
	local thread = coroutine.running()
	if fermeture then
		coroutine.yield() -- pour toujours : la partie se ferme, plus rien ne servira
	end
	enCours += 1
	local ok, rendu, finie, attend = false, "sans réponse" :: any, false, false
	local function conclure()
		finie = true
		if attend then
			task.spawn(thread)
		end
	end
	local limite = task.delay(Config.Shapes.patience, conclure)
	task.spawn(function()
		local reussie, result = pcall(demande)
		enCours -= 1
		if not finie then
			ok, rendu = reussie, result
			task.cancel(limite)
			conclure()
		end
	end)
	if not finie then
		attend = true
		coroutine.yield()
	end
	return ok, rendu
end

-- Le moteur prend une image pour figer un maillage, petit ou grand. Il en fait deux à la fois sans peine ; au-delà, il va moins
-- vite, et s'arrête un long moment s'il en a trop. Quand des joueurs jouent, on les lui remet donc deux par deux, chacun dès
-- qu'un autre est prêt (mesuré dans Studio : 8 ms par maillage, contre 17 un par un).
local ENSEMBLE = 2
local chezLui = 0 -- maillages remis au moteur
local suivants: { thread } = {} -- ceux qui attendent leur tour, dans l'ordre
local retenues = 0 -- joueurs dont l'appareil finit de montrer ce qu'il a reçu : on ne lui envoie rien de plus
local function permis(): boolean
	if retenues > 0 and attentes == 0 then
		return false
	end
	return not tranquille() or chezLui < ENSEMBLE
end
local function relancer()
	while suivants[1] and permis() do
		task.spawn(table.remove(suivants, 1) :: thread)
	end
end
-- Une forme nouvelle fige un instant l'image de chaque appareil qui la découvre : pendant que des joueurs jouent, on les espace
local prochaine = 0 -- pas de remise au moteur avant cet instant
local function espacer()
	if tranquille() then
		local moment = math.max(prochaine, os.clock())
		prochaine = moment + Config.Shapes.rest
		while tranquille() and os.clock() < moment do
			task.wait()
		end
	end
end
local function figer(mesh: EditableMesh): Content
	if not permis() then
		table.insert(suivants, coroutine.running())
		coroutine.yield()
	end
	chezLui += 1
	espacer()
	local ok, content = interroger(function()
		local _, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
		return content
	end)
	chezLui -= 1
	relancer()
	if not ok then
		error(content, 0)
	end
	return content
end

-- Une forme fabriquée n'est gardée que sur le disque, dans le dossier de la partie. Une copie attend donc sous le village, hors de
-- vue, pour deux raisons :
-- - un appareil montre sans peine une forme qui vient d'être faite. S'il ne la découvre qu'après, quand sa zone se pose, son image
--   s'arrête 40 ms pour chacune, et une zone en amène vingt d'un coup (mesuré dans Studio). La copie la lui montre aussitôt ;
-- - dans Studio, l'application Roblox efface toutes les formes si elle s'ouvre pendant un essai : seules restent visibles celles
--   déjà posées dans le monde, tout ce qui se construit ensuite manque. En ligne, un appareil n'ouvre qu'un jeu à la fois.
-- En ligne, seul ce qui se prépare pendant que des joueurs jouent en a donc une, et ce qu'on donne aux appareils d'avance
local EN_MARCHE = RunService:IsServer() and RunService:IsRunning()
local EN_ESSAI = EN_MARCHE and RunService:IsStudio()
-- Arrêter une partie pendant que le moteur fige une forme peut bloquer Studio : à la fermeture, on ne lui en remet plus, et on
-- attend celles qu'il a en main
if EN_MARCHE then
	game:BindToClose(function()
		fermeture = true
		local limite = os.clock() + Config.Shapes.close
		while enCours > 0 and os.clock() < limite do
			task.wait()
		end
	end)
end
local garees = 0
local habillees: { [MeshPart]: boolean } = {} -- celles qu'un mannequin porte
local function reserve(): Folder
	local folder = workspace:FindFirstChild("Reserve")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Reserve"
		folder.Parent = workspace
	end
	return folder
end
local function garer(part: MeshPart, parent: Instance)
	local SHAPES = Config.Shapes
	local copie = part:Clone()
	copie.CanCollide, copie.CanQuery, copie.CanTouch, copie.CastShadow = false, false, false, false
	copie.Position = Vector3.new((garees % SHAPES.row - SHAPES.row / 2) * SHAPES.step, -SHAPES.depth, (garees // SHAPES.row - SHAPES.row / 2) * SHAPES.step)
	copie.Parent = parent
	garees += 1
end
local gardees: { [MeshPart]: boolean } = {} -- celles qui ont leur copie
local function conserver(part: MeshPart)
	if not gardees[part] then
		gardees[part] = true
		garer(part, reserve())
	end
end

-- Dans Studio : une construction que rien n'annonçait
local function signaler(quoi: string, key: string)
	if RunService:IsStudio() then
		warn(`Forme {quoi} : {key}`)
	end
end

-- Le numéro de cette forme sur Roblox, si elle y est. Après trop de refus, on ne lui demande plus rien
local function connue(trace: Trace): number?
	return if refus < Config.Registered.refusals then Connues.trouver(registre, trace) else nil
end

-- Une forme enregistrée, ou nil si Roblox la refuse ou tarde trop. Toujours dans tout son détail : de loin, c'est client/Lointain
-- qui l'allège
local function reprendre(numero: number, collision: Enum.CollisionFidelity): MeshPart?
	local part: MeshPart?, fini = nil, false
	task.spawn(function()
		local ok, result = pcall(function()
			return AssetService:CreateMeshPartAsync(Content.fromUri(`rbxassetid://{numero}`), {
				CollisionFidelity = collision,
				RenderFidelity = Enum.RenderFidelity.Precise,
			})
		end)
		part, fini = if ok then result else nil, true
	end)
	local limite = os.clock() + Config.Registered.patience
	while not fini and os.clock() < limite do
		task.wait()
	end
	if not part then
		refus += 1
	end
	return part
end

-- La forme demandée, ou une autre toute pareille, déjà faite
local function forger(forme: Geometrie): MeshPart
	local trace = Formes._tracer(forme.faces, forme.tint)
	local collision = forme.collision or Enum.CollisionFidelity.Hull
	local key = `{Formes._empreinte(trace)}:{collision.Name}`
	while jumelles[key] == false do
		task.wait()
	end
	local jumelle = jumelles[key]
	if jumelle then
		return jumelle
	end
	jumelles[key] = false
	local ok, result = pcall(Formes._fondre, trace, collision)
	jumelles[key] = if ok then result else nil
	if not ok then
		error(result, 0)
	end
	return result
end

-- Fabrique une forme et la range, si l'appareil ne la refuse pas ; sa géométrie ne sert alors plus
local function fabriquer(forme: Geometrie)
	if not cache[forme.name] then
		local ok, result = pcall(forger, forme)
		if ok then
			cache[forme.name] = result
			table.clear(forme.faces)
			table.clear(forme.simples or {})
		elseif RunService:IsStudio() then
			warn(`Forme refusée : {forme.name} ({result})`)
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

-- Une version allégée peut attendre : elle passe après tout ce qui est demandé, et laisse le jeu tourner entre deux
local function patienter()
	repeat
		task.wait(Config.Far.rest)
	until #pressees + #file + #calculees == 0
end

-- Calcule et range la version allégée de chaque matière d'un objet, là où elle en vaut la peine. Une matière dont plus rien ne
-- se voit laisse un dossier vide
local function alleger(objet: Objet, dossier: Folder)
	local FAR = Config.Far
	local moule = Moule.new(FAR.grain)
	Moule.confondre(moule, objet.fondre or {})
	objet.make(moule)
	local legeres = {}
	for _, couche in Moule.couches(moule) do
		legeres[couche.matiere] = couche
	end
	for _, couche in moules[objet.key] do
		local numero, leger = objet.numeros[couche.matiere], legeres[couche.matiere]
		local entiere = cache[`moule:{objet.key}:{couche.matiere}`]
		local poids = if leger then leger.poids else 0
		local gain = couche.poids - poids
		if not numero or not entiere or gain < FAR.least or poids > couche.poids * FAR.share then
			continue
		elseif leger and gain * objet.poses < FAR.worth then
			continue
		end
		local forme: Instance
		if leger then
			local trace = Formes._tracer(leger.faces)
			if not connue(trace) then
				patienter()
			end
			local part = Formes._fondre(trace, Enum.CollisionFidelity.Box, true)
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part:SetAttribute("Taille", entiere.Size)
			part:SetAttribute("Centre", leger.centre - couche.centre)
			forme = part
		else
			forme = Instance.new("Folder")
		end
		forme.Name = tostring(numero)
		forme.Parent = dossier
	end
end

-- Allège les objets un par un, d'abord ceux qui pèsent le plus dans le monde
local function allegerTout()
	allegeurs += 1
	local thread = coroutine.running()
	ouvriers[thread] = true
	while allegement and #alleges > 0 do
		local best = 1
		for i, objet in alleges do
			local premier = alleges[best]
			if objet.poids * objet.poses > premier.poids * premier.poses then
				best = i
			end
		end
		local objet = table.remove(alleges, best) :: Objet
		local ok, result = pcall(alleger, objet, allegement)
		if not ok then
			task.spawn(error, `{objet.key}, allégé : {result}`, 0)
		end
	end
	ouvriers[thread] = nil
	allegeurs -= 1
end

-- Un seul s'en charge, contrairement aux ouvriers : le moteur s'arrête un instant à chaque forme, et ces instants ne doivent pas se
-- suivre. Reprendre une forme de Roblox ne l'arrête pas
local function allegerEnsemble()
	for _ = allegeurs + 1, if next(registre) then 8 else 1 do
		task.spawn(allegerTout)
	end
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

-- Un joueur attend devant son écran de chargement (true), ou n'attend plus (false)
function Formes.hater(attend: boolean)
	attentes += if attend then 1 else -1
	relancer()
end

-- Son appareil finit de montrer ce qu'il a reçu (true), ou c'est fait (false)
function Formes.retenir(retient: boolean)
	retenues += if retient then 1 else -1
	relancer()
end

-- Un travail long se fait en plusieurs fois quand des joueurs jouent. Renvoie de quoi le couper : à appeler souvent, attendre
-- l'image suivante est fait par pause
function Formes.souffleur(pause: () -> ()): () -> ()
	local debut = os.clock()
	return function()
		if tranquille() and os.clock() - debut > TRANCHE then
			pause()
			debut = os.clock()
		end
	end
end

function Formes.finies(demandees: Lot): boolean
	for _, demande in demandees do
		if not demande.finie then
			return false
		end
	end
	return true
end

function Formes.attendre(demandees: Lot)
	while not Formes.finies(demandees) do
		task.wait()
	end
end

-- Le moteur affiche à part ce qui est rangé dans un personnage : pour ces formes-là, la copie posée sous la carte ne suffit pas (voir
-- garer), il en faut une sur un personnage. Dans Studio, des mannequins les portent donc, une fois prêtes. demander : renvoie les
-- demandes de tout ce qu'un joueur peut tenir ou conduire
function Formes.habiller(demander: () -> Lot)
	if not EN_ESSAI then
		return
	end
	local demandees = demander()
	Formes.attendre(demandees)
	local mannequin: Model, porte = nil :: any, 0
	for _, demande in demandees do
		for _, name in demande.formes do
			local part = cache[name]
			if not part or habillees[part] then
				continue
			end
			habillees[part] = true
			if porte % Config.Shapes.load == 0 then
				if mannequin then
					mannequin.Parent = reserve()
				end
				mannequin = Instance.new("Model")
				mannequin.Name = "Mannequin"
				local humanoid = Instance.new("Humanoid")
				humanoid.RequiresNeck, humanoid.BreakJointsOnDeath, humanoid.EvaluateStateMachine = false, false, false
				humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				humanoid.Parent = mannequin
			end
			garer(part, mannequin)
			porte += 1
		end
	end
	if mannequin then
		mannequin.Parent = reserve()
	end
end

local function rien(): { Geometrie }
	return {}
end

-- Sur le serveur : donne ces formes à tous les appareils, une fois prêtes. Celles d'un objet moulé disent d'où elles
-- viennent : l'appareil n'a rien à recalculer. livraison : son nom, le même que pour Formes.recevoir
function Formes.partager(demandees: Lot, livraison: string)
	Formes.attendre(demandees)
	local folder = Instance.new("Folder")
	folder.Name = PARTAGE .. livraison
	local count, complete = 0, true
	local entieres: { Demande } = {}
	for _, demande in demandees do
		local entiere = true
		for _, name in demande.formes do
			entiere = entiere and cache[name] ~= nil
		end
		if entiere then
			table.insert(entieres, demande)
			count += #demande.formes
		else
			complete = false
		end
	end
	folder:SetAttribute("Nombre", count)
	folder:SetAttribute("Complete", complete)
	folder.Parent = ReplicatedStorage
	-- Pendant que des joueurs jouent, elles partent quelques-unes par image : l'appareil attend d'en avoir le compte
	local parties = 0
	for _, demande in entieres do
		if parties >= Config.Shapes.parcel and tranquille() then
			parties = 0
			task.wait()
		end
		for i, name in demande.formes do
			parties += 1
			if EN_MARCHE then
				conserver(cache[name])
			end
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
end

-- Sur un appareil : les prend, dès qu'elles arrivent. limit : secondes d'attente, au plus. Renvoie false s'il en manque : à
-- l'appareil de les fabriquer
function Formes.recevoir(livraison: string, limit: number): boolean
	local start = os.clock()
	local folder = ReplicatedStorage:WaitForChild(PARTAGE .. livraison, limit)
	if not folder then
		return false
	end
	local count = folder:GetAttribute("Nombre") :: number
	while #folder:GetChildren() < count and os.clock() - start < limit do
		task.wait()
	end
	if #folder:GetChildren() < count then
		return false
	end
	Telechargement.attendre(Telechargement.formes({ folder }, {}), math.min(Config.Registered.entry, start + limit - os.clock()))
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
	return folder:GetAttribute("Complete") == true
end

-- La demande de ce nom, mise dans la file si elle est nouvelle. Hors d'une construction à blanc, on l'attend tant que le
-- jeu démarre ; ensuite, une pièce simple la remplace
local function demander(key: string, calculer: () -> { Geometrie }, objet: string?)
	local devant = presse or not lot -- ce qui se construit pour de bon n'attend pas ce qu'on prépare d'avance
	local demande = demandes[key]
	if not demande then
		demande = { key = key, objet = objet, calculer = calculer, formes = {}, prise = false, reste = 0, finie = false } :: Demande
		demandes[key] = demande
		table.insert(if devant then pressees else file, demande)
		if not lot then
			signaler(if open then "fabriquée seule au démarrage" else "fabriquée en cours de partie", key)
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
			signaler("pas encore prête, une pièce simple la remplace", key)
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

-- Un seul nombre par nuance, et par direction : au 255e et au 500e près
local function cleNuance(color: Color3): number
	return math.round(color.R * 255) * 65536 + math.round(color.G * 255) * 256 + math.round(color.B * 255)
end

local function cleDirection(normal: Vector3): number
	return (math.round(normal.X * 500) * 4001 + math.round(normal.Y * 500)) * 4001 + math.round(normal.Z * 500)
end

-- Facettes plates, prêtes à remettre au moteur
function Formes._tracer(faces: { Face }, tint: Tint?): Trace
	local low, high = math.huge, -math.huge
	for _, face in faces do
		for _, point in face.points do
			low = math.min(low, point.Y)
			high = math.max(high, point.Y)
		end
	end
	local span = math.max(high - low, 1e-3)
	local points: { Vector3 }, corners: { number } = {}, {}
	local tones: { Color3 }, normals: { Vector3 } = {}, {}
	local toneOf: { number }, normalOf: { number } = {}, {}
	-- Rang de chaque nuance : par objet, le plus souvent le même pour bien des points, sinon par valeur
	local known: { [Color3]: number }, toneRanks: { [number]: number } = {}, {}
	local normalRanks: { [number]: number } = {}
	local function toneRank(tone: Color3): number
		local rank = known[tone]
		if not rank then
			-- Une nuance éclaircie peut dépasser le blanc
			local color = Color3.new(math.min(tone.R, 1), math.min(tone.G, 1), math.min(tone.B, 1))
			local key = cleNuance(color)
			rank = toneRanks[key]
			if not rank then
				table.insert(tones, color)
				rank = #tones
				toneRanks[key] = rank
			end
			known[tone] = rank
		end
		return rank
	end
	local function normalRank(normal: Vector3): number
		local key = cleDirection(normal)
		local rank = normalRanks[key]
		if not rank then
			table.insert(normals, normal)
			rank = #normals
			normalRanks[key] = rank
		end
		return rank
	end
	for f, face in faces do
		if f % 40 == 0 then
			souffler()
		end
		local own = face.points
		local normal: Vector3? = nil
		local center = Vector3.zero
		for i = 2, #own - 1 do
			local cross = (own[i] - own[1]):Cross(own[i + 1] - own[1])
			if cross.Magnitude > 1e-7 then
				normal = cross.Unit
				break
			end
		end
		for _, point in own do
			center += point / #own
		end
		if normal then
			local flip = normal:Dot(face.out or center) < 0
			local out = if flip then -normal else normal
			local start = #points
			local flat = if face.normals then 0 else normalRank(out)
			local color = face.color or WHITE
			for i, point in own do
				points[start + i] = point
				if face.colors then
					toneOf[start + i] = toneRank(face.colors[i])
				else
					local shade = if tint then tint(center, out, (point.Y - low) / span) else WHITE
					toneOf[start + i] = toneRank(Color3.new(shade.R * color.R, shade.G * color.G, shade.B * color.B))
				end
				normalOf[start + i] = if face.normals then normalRank(face.normals[i]) else flat
			end
			for i = 2, #own - 1 do
				if (own[i] - own[1]):Cross(own[i + 1] - own[1]).Magnitude > 1e-7 then
					local at = #corners
					corners[at + 1] = start + 1
					corners[at + 2] = start + (if flip then i + 1 else i)
					corners[at + 3] = start + (if flip then i else i + 1)
				end
			end
		end
	end
	return { points = points, tones = tones, normals = normals, toneOf = toneOf, normalOf = normalOf, corners = corners }
end

-- Résumé d'une forme : le même pour deux formes pareilles au millième de stud et à la nuance près
function Formes._empreinte(trace: Trace): string
	local a, b = 0, 0
	local function add(value: number)
		a = (a * 31 + value) % 4294967291
		b = (b * 65599 + value) % 4294967279
	end
	for i, point in trace.points do
		if i % 400 == 0 then
			souffler()
		end
		add(math.round(point.X * 1000))
		add(math.round(point.Y * 1000))
		add(math.round(point.Z * 1000))
		add(trace.toneOf[i] * 65536 + trace.normalOf[i])
	end
	for _, tone in trace.tones do
		add(cleNuance(tone))
	end
	for _, normal in trace.normals do
		add(cleDirection(normal))
	end
	return `{#trace.points}:{#trace.corners}:{a}:{b}`
end

-- Remet une forme au moteur, par paquets : point par point, c'est bien plus long
function Formes._mailler(trace: Trace): EditableMesh
	local corners, toneOf, normalOf = trace.corners, trace.toneOf, trace.normalOf
	local mesh = AssetService:CreateEditableMesh()
	local pointIds = mesh:BatchAdd(Enum.MeshAttribute.Vertex, trace.points)
	local toneIds = (mesh :: any):BatchAdd(Enum.MeshAttribute.Color, trace.tones, table.create(#trace.tones, 1))
	local normalIds = mesh:BatchAdd(Enum.MeshAttribute.Normal, trace.normals)
	local count = #corners / 3
	local triangles, tones, normals = table.create(count), table.create(count), table.create(count)
	for t = 1, count do
		if t % 200 == 0 then
			souffler()
		end
		local i, j, k = corners[t * 3 - 2], corners[t * 3 - 1], corners[t * 3]
		triangles[t] = { pointIds[i], pointIds[j], pointIds[k] }
		tones[t] = { toneIds[toneOf[i]], toneIds[toneOf[j]], toneIds[toneOf[k]] }
		normals[t] = { normalIds[normalOf[i]], normalIds[normalOf[j]], normalIds[normalOf[k]] }
	end
	local triangleIds = mesh:BatchAdd(Enum.MeshAttribute.Face, triangles)
	mesh:BatchSetFaceAttributes(triangleIds, tones)
	mesh:BatchSetFaceAttributes(triangleIds, normals)
	return mesh
end

-- Une fois figée, une forme projette des ombres et se copie du serveur aux joueurs. loin : version allégée, montrée dès qu'elle
-- est faite
function Formes._fondre(trace: Trace, collision: Enum.CollisionFidelity, loin: boolean?): MeshPart
	local numero = connue(trace)
	local prise = if numero then reprendre(numero, collision) else nil
	local part: MeshPart
	if prise then
		part = prise
	else
		local mesh = Formes._mailler(trace)
		local ok, result = pcall(figer, mesh)
		if ok then
			local content = result
			ok, result = interroger(function()
				return AssetService:CreateMeshPartAsync(content, { CollisionFidelity = collision })
			end)
		end
		mesh:Destroy()
		if not ok then
			error(result, 0)
		end
		part = result
	end
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	if not prise and (EN_ESSAI or (EN_MARCHE and not loin and tranquille())) then
		conserver(part)
	end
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

-- Sur le serveur, pour un objet moulé qu'on pose : le numéro de la version allégée de chaque matière. Les appareils la trouvent
-- sous ce nom dans FormesLoin, si elle en vaut la peine, avec la taille et le centre de celle qu'elle remplace (voir
-- client/Lointain). Elle se fabrique après tout le reste
local PLEINES = { "lisse", "bois", "pierre", "metal", "terre", "mur", "toit" } -- on ne voit pas au travers
function Formes.leger(key: string, make: (Moule.Moule) -> (), fondre: { string }?): { [string]: number }
	local objet = legers[key]
	local couches = moules[key]
	if lot or not couches then
		return if objet then objet.numeros else {}
	elseif objet then
		objet.poses += 1
		return objet.numeros
	end
	local nouveau: Objet = { key = key, make = make, fondre = fondre, numeros = {}, poids = 0, poses = 1 }
	legers[key] = nouveau
	for _, couche in couches do
		if couche.poids > Config.Far.least and table.find(PLEINES, couche.matiere) then
			compte += 1
			nouveau.numeros[couche.matiere] = compte
			nouveau.poids += couche.poids
		end
	end
	if nouveau.poids > 0 then
		table.insert(alleges, nouveau)
		if allegement then
			allegerEnsemble()
		end
	end
	return nouveau.numeros
end

-- Le décor est en place : les versions allégées peuvent se fabriquer
function Formes.alleger()
	local dossier = Instance.new("Folder")
	dossier.Name = LOIN
	dossier.Parent = ReplicatedStorage
	allegement = dossier
	allegerEnsemble()
end

-- Toutes les versions allégées sont-elles faites ?
function Formes.allege(): boolean
	return allegeurs == 0 and #alleges == 0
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

-- Icosaèdre de départ d'un caillou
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

-- Caillou ou motte à facettes, de taille 1 : à étirer avec Size. seed : variante, n'importe quel entier.
function Formes.caillou(seed: number?): BasePart
	local variant = (seed or 0) % SEEDS
	return obtain(`caillou:{variant}`, function()
		local random = Random.new(variant * 17 + 3)
		local corners = {}
		for i, corner in CORNERS do
			corners[i] = corner.Unit * 0.5 * random:NextNumber(0.86, 1)
		end
		local faces: { Face } = {}
		for _, t in TRIANGLES do
			table.insert(faces, { points = { corners[t[1]], corners[t[2]], corners[t[3]] } })
		end
		-- Chaque facette a sa propre nuance, plus claire vers le ciel
		local shades = Random.new(variant + 5)
		local last, nuance = Vector3.zero, 0
		return faces, function(center: Vector3): Color3
			if center ~= last then
				last = center
				nuance = shades:NextNumber(-0.1, 0.12)
			end
			return ROCK_LOW:Lerp(WHITE, math.clamp(0.55 + center.Y * 0.5 + nuance, 0, 1))
		end
	end) or plain(Enum.PartType.Ball)
end

----------------------------------------------------------------------------------------------------

-- Fabrique en même temps toutes les formes que demande essai, bien plus vite qu'une par une. essai construit à blanc dans le
-- dossier qu'il reçoit, et qu'on jette : les formes pas encore prêtes y manquent. passeDevant : avant les formes déjà demandées.
-- Renvoie toutes celles qu'il emploie, à donner à Formes.attendre avant de construire pour de bon.
-- Tout se fait d'un coup, sauf si enPlusieursFois : essai doit alors appeler souvent la fonction qu'il reçoit (voir
-- Formes.souffleur), et l'appelant peut attendre
export type Essai = (dossier: Folder, souffler: () -> ()) -> ()
function Formes.demander(essai: Essai, passeDevant: boolean?, enPlusieursFois: boolean?): Lot
	local demandees: Lot = {}
	local dossier = Instance.new("Folder")
	local travail = coroutine.create(essai)
	local souffler = if enPlusieursFois then Formes.souffleur(coroutine.yield) else function() end
	while true do
		lot, presse = demandees, passeDevant == true
		local ok, problem = coroutine.resume(travail, dossier, souffler)
		lot, presse = nil, false
		if not ok then
			error(problem, 0)
		elseif coroutine.status(travail) == "dead" then
			break
		end
		task.wait()
	end
	dossier:Destroy()
	return demandees
end

-- Pareil, et attend qu'elles soient prêtes
function Formes.preparer(essai: Essai, passeDevant: boolean?)
	Formes.attendre(Formes.demander(essai, passeDevant))
end

-- Ce qu'on veut construire a-t-il toutes ses formes ? Sinon, les demande : on s'en passe pour l'instant, et on recommence quand
-- Formes.arrivees le dit. aspect : ce qui distingue ce qu'on veut construire ; essai, passeDevant : voir Formes.demander
function Formes.prete(aspect: string, essai: Essai, passeDevant: boolean?): boolean
	local connu = prets[aspect]
	if connu == true or lot then
		return true -- à blanc, on construit tout
	end
	local demande = connu :: any
	if not demande or (passeDevant and not demande.presse) then
		demande = { lot = Formes.demander(essai, passeDevant), presse = passeDevant == true }
		prets[aspect] = demande
	end
	if Formes.finies(demande.lot) then
		prets[aspect] = true
		return true
	end
	manquent[aspect] = demande.lot
	return false
end

-- Depuis la dernière fois, un aspect refusé par Formes.prete a-t-il reçu toutes ses formes ?
function Formes.arrivees(): boolean
	local une = false
	for aspect, demandees in manquent do
		if Formes.finies(demandees) then
			manquent[aspect] = nil
			prets[aspect] = true
			une = true
		end
	end
	return une
end

-- Fabrique d'avance toutes les formes étirables. À appeler au tout début du démarrage.
function Formes.prechauffer()
	for _, sides in { 6, 8, 12 } do
		Formes.prisme(sides)
	end
	for seed = 0, SEEDS - 1 do
		Formes.caillou(seed)
	end
end

-- Fin du démarrage : plus aucune fabrication ne fait attendre l'appelant
function Formes.fermer()
	open = false
end

return Formes
