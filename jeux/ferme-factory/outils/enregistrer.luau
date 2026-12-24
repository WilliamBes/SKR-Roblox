-- Enregistre sur Roblox toutes les formes du jeu : le serveur les reprend alors toutes faites, et chaque appareil les garde d'une
-- partie à l'autre (voir shared/Formes). À relancer avant une publication où des modèles ont changé : une forme absente du registre
-- marche aussi, mais elle se fabrique à chaque démarrage et fige l'image un instant quand on la découvre.
--
-- Construire la place, puis l'ouvrir dans Studio, en édition et non en partie :
--   rojo build jeux/ferme-factory/outils/enregistrer.project.json -o <dossier temporaire>/enregistrer.rbxlx
-- Dans la barre de commande : require(game.ServerStorage.Enregistrer)("tout")
--   "compter" : dit combien de formes sont nouvelles, sans rien envoyer
--   "essai" : en envoie deux, et les relit pour les comparer aux originales
--   "tout" : pareil, puis envoie les autres si ces deux-là sont intactes
-- Chaque forme nouvelle devient pour de bon un objet du compte connecté : demander l'accord de son propriétaire. Celle qui n'a pas
-- changé garde son numéro.
--
-- L'avancée se lit dans les attributs de ServerStorage.RegistreNouveau. Une fois « fini », son texte est le contenu de
-- src/server/Registre.json ; il part aussi à l'adresse RECEPTION, si un programme l'y attend.
local PAR_MINUTE = 150 -- Roblox en accepte 200
local ENSEMBLE = 8 -- envois en route, au plus
local RECEPTION = "http://localhost:34899/registre"
local TOLERE = { place = 0.01, nuance = 2, direction = 3 } -- écarts admis à l'essai : studs, sur 255, degrés

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local sortie = Instance.new("StringValue")
sortie.Name = "RegistreNouveau"
local function compter(nom: string): number
	local compte = ((sortie:GetAttribute(nom) :: number?) or 0) + 1
	sortie:SetAttribute(nom, compte)
	return compte
end

-- Toutes les formes du jeu, une fois chacune, avec les versions de loin qui en valent la peine. Rien n'est fabriqué
local function calculer(): { any }
	local Config = require(ReplicatedStorage.Shared.Config)
	local Formes = require(ReplicatedStorage.Shared.Formes)
	local Chantier = require(ServerScriptService.Jeu.Services.Chantier)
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
		for _ = 1, objet.poses * Config.MaxPlayers do -- une ferme par joueur
			Formes.leger(key, objet.make, objet.fondre)
		end
	end
	Formes.alleger()
	repeat
		task.wait()
	until Formes._allege()
	ReplicatedStorage.FormesLoin:Destroy()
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
			return (AssetService :: any):CreatePlatformContentAsync(mesh, Enum.AssetType.Mesh, { Name = `Farm shape {rang}` })
		end)
		if ok then
			mesh:Destroy()
			return tonumber(string.match(result.Uri, "%d+")) :: number
		end
		local code = if typeof(result) == "table" then result.Code else "?"
		message = if typeof(result) == "table" then `{code} : {result.Message}` else tostring(result)
		if code == "RateLimited" then
			prochain = os.clock() + (result.RetryAfter or 30)
		elseif not (code == "UploadFailed" and result.Retryable) then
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

local function travail(mode: string)
	local Connues = require(ReplicatedStorage.Shared.Connues)
	local ancien = require(ServerScriptService.Jeu.Registre)
	local nouveau = {}
	local function deposer()
		sortie.Value = HttpService:JSONEncode(nouveau)
		task.spawn(pcall, function()
			HttpService:PostAsync(RECEPTION, sortie.Value)
		end)
	end

	local debut = os.clock()
	local restantes = {}
	for _, trace in calculer() do
		compter("Formes")
		local numero = Connues.trouver(ancien, trace)
		if numero then
			Connues.ajouter(nouveau, numero, trace)
		else
			compter("Nouvelles")
			table.insert(restantes, trace)
		end
	end
	sortie:SetAttribute("Calcul", os.clock() - debut)

	-- L'essai : des formes de plusieurs couleurs et de taille moyenne, on y voit ce qui se perdrait
	for essai = 1, if mode == "compter" then 0 else math.min(2, #restantes) do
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
		Connues.ajouter(nouveau, result, trace)
		deposer()
		local intacte, bilan = comparer(result, trace)
		sortie:SetAttribute(`Essai{essai}`, bilan)
		if not intacte then
			error("une forme d'essai est revenue abîmée", 0)
		end
	end

	-- Les autres, plusieurs en route à la fois. Déposées de temps en temps : rien ne se perd si Studio s'arrête
	local enRoute, arret = 0, false
	for _, trace in if mode == "tout" then restantes else {} do
		while enRoute >= ENSEMBLE and not arret do
			task.wait()
		end
		if arret then
			break
		end
		enRoute += 1
		task.spawn(function()
			local ok, result = pcall(envoyer, trace)
			if ok then
				Connues.ajouter(nouveau, result, trace)
				if compter("Envoyees") % 100 == 0 then
					deposer()
				end
			else
				compter("Refusees")
				sortie:SetAttribute("Erreur", tostring(result.message or result))
				arret = arret or result.definitive == true
			end
			enRoute -= 1
		end)
	end
	while enRoute > 0 do
		task.wait()
	end
	deposer()
	sortie:SetAttribute("Secondes", os.clock() - debut)
end

return function(mode: string)
	sortie:SetAttribute("Etat", "en cours")
	sortie.Parent = ServerStorage
	pcall(function()
		(HttpService :: any).HttpEnabled = true -- pour RECEPTION
	end)
	task.spawn(function()
		local ok, problem = pcall(travail, mode)
		sortie:SetAttribute("Etat", if ok then "fini" else `échec : {problem}`)
		print(`Enregistrement des formes : {sortie:GetAttribute("Etat")}`)
	end)
end
