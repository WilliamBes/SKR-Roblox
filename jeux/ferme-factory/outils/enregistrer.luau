-- Enregistre sur Roblox toutes les formes du jeu : le serveur les reprend alors toutes faites, et chaque appareil les garde d'une
-- partie à l'autre (voir shared/Formes). À relancer avant une publication où des modèles ont changé : une forme absente du registre
-- marche aussi, mais elle se fabrique à chaque démarrage et fige l'image un instant quand on la découvre.
--
-- Se lance par enregistrer.sh, qui donne ce module à Studio et range le registre qu'il rend. La place du jeu doit être à jour, et en
-- édition. Trois façons :
--   "compter" : dit combien de formes sont nouvelles, sans rien envoyer
--   "essai" : en envoie deux, et les relit pour les comparer aux originales
--   "tout" : pareil, puis envoie les autres si ces deux-là sont intactes
-- Chaque forme nouvelle devient pour de bon un objet du compte COMPTE. Celle qui n'a pas changé garde son numéro, et rien ne part deux
-- fois : après un arrêt, relancer envoie ce qui manque.
--
-- L'avancée se lit dans les attributs de ServerStorage.RegistreNouveau.
local COMPTE = 1042054034 -- celui qui gardera les formes : SoakerTV, à qui appartient le jeu. À confirmer avant chaque envoi
local PAR_MINUTE = 150 -- Roblox en accepte 200
local ENSEMBLE = 8 -- envois en route, au plus
local REFUS = 10 -- de suite : Roblox a un problème, inutile d'insister
local ADRESSE = "http://localhost:34899" -- voir enregistrer.sh
local TOLERE = { place = 0.01, nuance = 2, direction = 3 } -- écarts admis à l'essai : studs, sur 255, degrés

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local StudioService = game:GetService("StudioService")

local sortie = Instance.new("Folder")
sortie.Name = "RegistreNouveau"
sortie.Archivable = false -- ne part pas avec la place quand on l'enregistre ou la publie
local function compter(nom: string): number
	local compte = ((sortie:GetAttribute(nom) :: number?) or 0) + 1
	sortie:SetAttribute(nom, compte)
	return compte
end

-- Toutes les formes du jeu, une fois chacune, avec les versions de loin qui en valent la peine. Rien n'est fabriqué. Le calcul change
-- des modules du jeu, que Studio garde jusqu'à la fermeture de la place : son résultat y reste aussi, pour un second lancement
local function calculer(): { any }
	local Config = require(ReplicatedStorage.Shared.Config)
	local Formes = require(ReplicatedStorage.Shared.Formes)
	local Chantier = require(ServerScriptService.Jeu.Services.Chantier)
	if Formes._toutes then
		return Formes._toutes
	end
	Config.Far.rest = 0
	local formes, vues = {}, {}
	Formes._fondre = function(trace)
		local empreinte = Formes._empreinte(trace)
		if not vues[empreinte] then
			vues[empreinte] = true
			table.insert(formes, trace)
		end
		return Instance.new("MeshPart") -- vide : personne ne la verra
	end
	-- Les objets moulés, et combien de fois chacun est posé (voir Bloc.moule)
	local leger = Formes.leger
	local objets = {}
	Formes.leger = function(key, make, fondre)
		local objet = objets[key] or { make = make, fondre = fondre, poses = 0 }
		objet.poses += 1
		objets[key] = objet
		return {}
	end
	Formes.attendre(Chantier.tout())
	Formes.leger = leger
	for key, objet in objets do
		for _ = 1, math.max(objet.poses, Config.MaxPlayers) do -- chaque joueur peut avoir le sien
			Formes.leger(key, objet.make, objet.fondre)
		end
	end
	Formes.alleger()
	repeat
		task.wait()
	until Formes._allege()
	ReplicatedStorage.FormesLoin:Destroy()
	Formes._toutes = formes
	return formes
end

local prochain, rang = 0, 0
-- Renvoie le numéro de la forme sur Roblox. Erreur : { definitive, message } ; definitive : les suivantes seront refusées aussi
local function envoyer(trace: any): number
	local mesh = require(ReplicatedStorage.Shared.Formes)._mailler(trace)
	local message = ""
	for _ = 1, 4 do
		prochain = math.max(prochain, os.clock()) + 60 / PAR_MINUTE
		task.wait(prochain - os.clock())
		rang += 1
		local ok, result = pcall(function()
			return (AssetService :: any):CreatePlatformContentAsync(mesh, Enum.AssetType.Mesh, { Name = `Farm shape {rang}`, CreatorId = COMPTE })
		end)
		if ok then
			mesh:Destroy()
			return tonumber(string.match(result.Uri, "%d+")) :: number
		end
		local code = if typeof(result) == "table" then result.Code else "?"
		message = if typeof(result) == "table" then `{code} : {result.Message}` else tostring(result)
		if code == "RateLimited" then
			prochain = os.clock() + (result.RetryAfter or 30)
		elseif code == "UploadFailed" and result.Retryable then
			prochain = os.clock() + 5
		else
			mesh:Destroy()
			error({ definitive = code ~= "UploadFailed" and code ~= "ContentRejected" and code ~= "TooLarge", message = message }, 0)
		end
	end
	mesh:Destroy()
	error({ definitive = false, message = message }, 0)
end

-- Roblox peut mettre un moment à rendre ce qu'il vient de recevoir
local function insister(demander: () -> any): any
	for essai = 1, 12 do
		local ok, result = pcall(demander)
		if ok then
			return result
		elseif essai == 12 then
			error(result, 0)
		end
		task.wait(5)
	end
end

-- Relit une forme envoyée et cherche, pour chaque facette de l'originale, celle qui lui ressemble le plus. Renvoie si elle est intacte,
-- et le bilan. Les deux pièces restent sous la sortie, à regarder côte à côte
local function comparer(numero: number, trace: any): (boolean, string)
	local source = Content.fromUri(`rbxassetid://{numero}`)
	local debut = os.clock()
	local relue: MeshPart = insister(function()
		return AssetService:CreateMeshPartAsync(source)
	end)
	local duree = os.clock() - debut
	local mesh = require(ReplicatedStorage.Shared.Formes)._mailler(trace)
	local originale = AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
	for nom, part in { Originale = originale, Relue = relue } do
		part.Name = `{nom}{numero}`
		part.Anchored = true
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = sortie
	end

	local lue: EditableMesh = insister(function()
		return AssetService:CreateEditableMeshAsync(source)
	end)
	local facettes = {}
	for _, face in lue:GetFaces() :: { number } do
		local points, nuances, directions = lue:GetFaceVertices(face), lue:GetFaceColors(face), lue:GetFaceNormals(face)
		local facette = {}
		for i = 1, 3 do
			local colored, color = pcall(lue.GetColor, lue, nuances[i])
			facette[i] = { point = lue:GetPosition(points[i]), color = if colored and color then color else Color3.new(), normal = lue:GetNormal(directions[i]) }
		end
		table.insert(facettes, facette)
	end
	lue:Destroy()

	local place, nuance, direction = 0, 0, 0
	for t = 1, #trace.corners, 3 do
		local best, ici, la, angle = math.huge, math.huge, math.huge, math.huge
		for _, facette in facettes do
			for tour = 0, 2 do
				local d, c, a = 0, 0, 0
				for i = 0, 2 do
					local coin, relu = trace.corners[t + i], facette[(i + tour) % 3 + 1]
					local tone, normal = trace.tones[trace.toneOf[coin]], trace.normals[trace.normalOf[coin]]
					d = math.max(d, (trace.points[coin] - relu.point).Magnitude)
					c = math.max(c, math.abs(tone.R - relu.color.R), math.abs(tone.G - relu.color.G), math.abs(tone.B - relu.color.B))
					a = math.max(a, math.acos(math.clamp(normal:Dot(relu.normal), -1, 1)))
				end
				if d + 0.01 * c < best then
					best, ici, la, angle = d + 0.01 * c, d, c, a
				end
			end
		end
		place, nuance, direction = math.max(place, ici), math.max(nuance, la * 255), math.max(direction, math.deg(angle))
	end
	local taille = (relue.Size - originale.Size).Magnitude
	local intacte = #facettes == #trace.corners / 3
		and math.max(place, taille) < TOLERE.place
		and nuance < TOLERE.nuance
		and direction < TOLERE.direction
	local fiche = MarketplaceService:GetProductInfoAsync(numero)
	return intacte,
		string.format(
			"%d %s : %d facettes pour %d, place %.4f stud, taille %.4f, nuance %.1f/255, direction %.1f°, reçue en %.2f s, adresse %s, compte %s (%s), libre %s",
			numero,
			if intacte then "intacte" else "ABÎMÉE",
			#facettes,
			#trace.corners / 3,
			place,
			taille,
			nuance,
			direction,
			duree,
			relue.MeshId,
			tostring(fiche.Creator.Name),
			tostring(fiche.Creator.Id),
			tostring(fiche.IsPublicDomain)
		)
end

-- chemin : "/" pour le registre, "/fin" pour le bilan. Personne à l'écoute : tant pis
local function donner(chemin: string, texte: string)
	pcall(function()
		HttpService:PostAsync(ADRESSE .. chemin, texte)
	end)
end

local function travail(mode: string)
	local connecte = StudioService:GetUserId()
	if mode ~= "compter" and connecte ~= COMPTE then
		error(`Studio est ouvert avec le compte {connecte}, au lieu de {COMPTE}`, 0)
	end
	local Connues = require(ReplicatedStorage.Shared.Connues)
	local Formes = require(ReplicatedStorage.Shared.Formes)
	local ancien = require(ServerScriptService.Jeu.Registre)
	-- Gardé comme les formes : un second lancement ne renvoie pas ce que le premier a envoyé
	Formes._registre = Formes._registre or {}
	local registre = Formes._registre

	local debut = os.clock()
	local restantes = {}
	for _, trace in calculer() do
		compter("Formes")
		if not Connues.trouver(registre, trace) then
			local numero = Connues.trouver(ancien, trace)
			if numero then
				Connues.ajouter(registre, numero, trace)
			else
				compter("Nouvelles")
				table.insert(restantes, trace)
			end
		end
	end
	sortie:SetAttribute("Calcul", os.clock() - debut)
	if mode == "compter" then
		return
	end

	-- L'essai : des formes de plusieurs couleurs et de taille moyenne, on y voit ce qui se perdrait
	for essai = 1, math.min(2, #restantes) do
		local choix = 1
		for i, trace in restantes do
			if #trace.tones > 3 and #trace.corners > 300 and #trace.corners < 1500 then
				choix = i
				break
			end
		end
		local trace = table.remove(restantes, choix)
		local ok, result = pcall(envoyer, trace)
		if not ok then
			error(result.message or result, 0)
		end
		compter("Envoyees")
		local relue, intacte, bilan = pcall(comparer, result, trace)
		sortie:SetAttribute(`Essai{essai}`, if relue then bilan else `{result} pas relue : {intacte}`)
		if relue and not intacte then
			error("une forme d'essai est revenue abîmée", 0)
		end
		-- Même si Roblox tarde à la rendre : elle est partie, un second lancement ne doit pas la renvoyer
		Connues.ajouter(registre, result, trace)
		donner("/", HttpService:JSONEncode(registre))
		if not relue then
			error("Roblox n'a pas rendu une forme d'essai : relancer plus tard", 0)
		end
	end
	if mode == "essai" then
		return
	end

	-- Les autres, plusieurs en route à la fois. Données de temps en temps : rien ne se perd si Studio s'arrête
	local enRoute, refus, arret = 0, 0, false
	for _, trace in restantes do
		while enRoute >= ENSEMBLE do
			task.wait()
		end
		if arret then
			break
		end
		enRoute += 1
		task.spawn(function()
			local ok, result = pcall(envoyer, trace)
			enRoute -= 1
			if ok then
				refus = 0
				Connues.ajouter(registre, result, trace)
				if compter("Envoyees") % 50 == 0 then
					donner("/", HttpService:JSONEncode(registre))
				end
			else
				refus += 1
				compter("Refusees")
				sortie:SetAttribute("Erreur", tostring(result.message or result))
				arret = arret or result.definitive == true or refus >= REFUS
			end
		end)
	end
	while enRoute > 0 do
		task.wait()
	end
	donner("/", HttpService:JSONEncode(registre))
	if arret then
		error("Roblox refuse les envois", 0)
	end
end

-- ouvert : si la place permettait déjà les demandes sur le réseau. Sinon, elles se referment à la fin
return function(mode: string, ouvert: boolean?)
	local precedente = ServerStorage:FindFirstChild(sortie.Name)
	if precedente then
		precedente:Destroy()
	end
	sortie:SetAttribute("Etat", "en cours")
	sortie.Parent = ServerStorage
	task.spawn(function()
		local debut = os.clock()
		local ok, problem = pcall(travail, mode)
		local etat = if ok then "fini" else `échec : {problem}`
		sortie:SetAttribute("Secondes", os.clock() - debut)
		sortie:SetAttribute("Etat", etat)
		local lignes = {}
		for nom, valeur in sortie:GetAttributes() do
			table.insert(lignes, `{nom} : {valeur}`)
		end
		table.sort(lignes)
		donner("/fin", etat .. "\n" .. table.concat(lignes, "\n"))
		if ouvert == false then
			(HttpService :: any).HttpEnabled = false
		end
		print(`Enregistrement des formes : {etat}`)
	end)
end
