-- Enregistre sur Roblox toutes les formes du jeu : le jeu publié les reprend alors toutes faites, et chaque appareil les garde d'une
-- partie à l'autre (voir shared/Formes). À relancer avant chaque publication où un modèle a changé : une forme qui n'est pas dans le
-- registre marche aussi, mais elle se fabrique à chaque démarrage.
--
-- À exécuter dans Studio, en édition et non en partie, le projet synchronisé et la place fraîchement ouverte : barre de commande,
-- ou assistant. Chaque forme nouvelle devient pour de bon un objet du compte connecté : demander l'accord de son propriétaire.
-- Celle qui n'a pas changé garde son numéro.
--
-- Le travail continue en arrière-plan : son avancée se lit dans les attributs de ServerStorage.RegistreNouveau, et son texte, une
-- fois « fini », est le contenu de src/server/Registre.json.
local MODE: any = "essai" -- "essai" : compte sans rien envoyer ; un nombre : en envoie autant, puis les relit ; "tout" : toutes
local PAR_MINUTE = 150 -- Roblox en accepte 200

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local sortie = Instance.new("StringValue")
sortie.Name = "RegistreNouveau"
sortie:SetAttribute("Etat", "en cours")
sortie.Parent = ServerStorage
local function compter(nom: string): number
	local compte = ((sortie:GetAttribute(nom) :: number?) or 0) + 1
	sortie:SetAttribute(nom, compte)
	return compte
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

-- Relit une forme envoyée et cherche, pour chaque facette de l'originale, celle qui lui ressemble le plus. Renvoie les plus grands
-- écarts : place (studs), nuance (sur 255), direction (degrés). Les deux pièces restent sous la sortie, à regarder côte à côte
local function comparer(numero: number, trace: any, mesh: EditableMesh): string
	local source = Content.fromUri(`rbxassetid://{numero}`)
	local debut = os.clock()
	local relue: MeshPart = insister(function()
		return AssetService:CreateMeshPartAsync(source)
	end)
	local duree = os.clock() - debut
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
		local best, ici, la, angle = math.huge, 0, 0, 0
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
		place, nuance, direction = math.max(place, ici), math.max(nuance, la), math.max(direction, angle)
	end
	local fiche = MarketplaceService:GetProductInfoAsync(numero)
	return string.format(
		"%d : %d facettes pour %d, place %.4f stud, nuance %.1f/255, direction %.1f°, taille %s pour %s, reçue en %.2f s, adresse %s, compte %s (%s), libre %s",
		numero,
		#facettes,
		#trace.corners / 3,
		place,
		nuance * 255,
		math.deg(direction),
		tostring(relue.Size),
		tostring(originale.Size),
		duree,
		relue.MeshId,
		tostring(fiche.Creator.Name),
		tostring(fiche.Creator.Id),
		tostring(fiche.IsPublicDomain)
	)
end

local function travail()
	local Jeu = ServerScriptService.Jeu
	local Config = require(ReplicatedStorage.Shared.Config)
	local Connues = require(ReplicatedStorage.Shared.Connues)
	local Formes = require(ReplicatedStorage.Shared.Formes)
	local Chantier = require(Jeu.Services.Chantier)
	local ancien = require(Jeu.Registre)
	local nouveau = {}
	Config.Far.rest = 0

	local prochain, rang = 0, 0
	local function envoyer(mesh: EditableMesh): number
		for essai = 1, 4 do
			prochain = math.max(prochain, os.clock()) + 60 / PAR_MINUTE
			task.wait(prochain - os.clock())
			rang += 1
			local ok, result = pcall(function()
				return (AssetService :: any):CreatePlatformContentAsync(mesh, Enum.AssetType.Mesh, { Name = `Farm shape {rang}` })
			end)
			if ok then
				return tonumber(string.match(result.Uri, "%d+")) :: number
			end
			local code = if typeof(result) == "string" then nil else result.Code
			if code == "RateLimited" then
				prochain = os.clock() + (result.RetryAfter or 30)
			elseif essai == 4 or not (code == "UploadFailed" and result.Retryable) then
				error(if code then `{code} : {result.Message}` else result, 0)
			end
		end
		error("trop d'essais", 0)
	end

	-- Envoie une forme, et la compare s'il s'agit d'un essai. Renvoie son numéro, ou nil si Roblox la refuse
	local function enregistrer(trace: any): number?
		local mesh = Formes._mailler(trace)
		local ok, result = pcall(envoyer, mesh)
		local compte = compter(if ok then "Envoyees" else "Refusees")
		if not ok then
			sortie:SetAttribute("Erreur", tostring(result))
			return nil
		elseif MODE ~= "tout" then
			local _, bilan = pcall(comparer, result, trace, mesh)
			sortie:SetAttribute(`Essai{compte}`, tostring(bilan))
		else
			mesh:Destroy()
		end
		return result
	end

	-- À la place de la fabrique : chaque forme nouvelle part sur Roblox. La pièce rendue est vide, personne ne la verra
	local reste = if MODE == "essai" then 0 elseif MODE == "tout" then math.huge else MODE
	local vues: { [string]: boolean } = {}
	Formes._fondre = function(trace)
		local empreinte = Formes._empreinte(trace)
		if not vues[empreinte] then
			vues[empreinte] = true
			compter("Formes")
			local numero = Connues.trouver(ancien, trace)
			if not numero then
				compter("Nouvelles")
				-- Pour un essai, une forme de plusieurs couleurs et de taille moyenne : on y voit ce qui se perdrait
				local coins = #trace.corners
				if reste > 0 and (MODE == "tout" or #trace.tones > 3 and coins > 300 and coins < 1500) then
					reste -= 1
					numero = enregistrer(trace)
				end
			end
			if numero then
				Connues.ajouter(nouveau, numero, trace)
			end
		end
		return Instance.new("MeshPart")
	end

	-- Les objets moulés qui auront une version allégée, et combien de fois chacun est posé (voir Bloc.moule)
	local leger = Formes.leger
	local objets = {}
	Formes.leger = function(key, make, fondre)
		local objet = objets[key] or { make = make, fondre = fondre, poses = 0 }
		objet.poses += 1
		objets[key] = objet
		return {}
	end
	local debut = os.clock()
	Formes.attendre(Chantier.tout())
	sortie:SetAttribute("SecondesEntieres", os.clock() - debut)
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
	sortie:SetAttribute("Secondes", os.clock() - debut)
	sortie.Value = HttpService:JSONEncode(nouveau)
end

task.spawn(function()
	local ok, problem = pcall(travail)
	sortie:SetAttribute("Etat", if ok then "fini" else `échec : {problem}`)
end)
