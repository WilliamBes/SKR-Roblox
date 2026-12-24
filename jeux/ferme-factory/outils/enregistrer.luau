-- Enregistre sur Roblox toutes les formes du jeu : le jeu publié les reçoit alors toutes faites, et chaque appareil les garde
-- d'une partie à l'autre (voir shared/Formes). À relancer avant chaque publication où un modèle a changé.
--
-- À exécuter dans Studio, en édition et non en partie, le projet synchronisé et la place fraîchement ouverte : barre de commande,
-- ou assistant. Chaque forme nouvelle devient pour de bon un objet du compte connecté : demander l'accord de son propriétaire.
-- Celle qui n'a pas changé garde son numéro.
--
-- Le travail continue en arrière-plan : son avancée se lit dans les attributs de ServerStorage.RegistreNouveau, et son texte, une
-- fois « fini », est le contenu de src/server/Registre.json.
local MODE: any = "essai" -- "essai" : compte sans rien envoyer ; un nombre : en envoie autant, au plus ; "tout" : toutes
local PAR_MINUTE = 150 -- Roblox en accepte 200

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local sortie = Instance.new("StringValue")
sortie.Name = "RegistreNouveau"
sortie:SetAttribute("Etat", "en cours")
sortie.Parent = ServerStorage
local function compter(nom: string)
	sortie:SetAttribute(nom, ((sortie:GetAttribute(nom) :: number?) or 0) + 1)
end

local function travail()
	local Jeu = ServerScriptService.Jeu
	local Config = require(ReplicatedStorage.Shared.Config)
	local Formes = require(ReplicatedStorage.Shared.Formes)
	local Chantier = require(Jeu.Services.Chantier)
	local ancien = require(Jeu.Registre)
	Config.Far.rest, Config.Far.worth = 0, 0 -- ici chaque objet n'est posé qu'une fois : le jeu, lui, choisira

	-- Numéro de chaque forme déjà enregistrée, par empreinte ; false : elle est en train de partir
	local numeros: { [string]: number | false } = {}
	for _, partie in { ancien.formes, ancien.loin } do
		for _, list in partie do
			for _, forme in list do
				if forme[2] ~= 0 then
					numeros[forme[8]] = forme[2]
				end
			end
		end
	end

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

	-- À la place de la fabrique : chaque forme part sur Roblox, et une pièce vide porte son numéro
	local reste = if MODE == "essai" then 0 elseif MODE == "tout" then math.huge else MODE
	Formes._fondre = function(trace, collision)
		local empreinte = Formes._empreinte(trace)
		while numeros[empreinte] == false do
			task.wait()
		end
		if not numeros[empreinte] then
			compter("Nouvelles")
			if reste > 0 then
				reste -= 1
				numeros[empreinte] = false
				local mesh = Formes._mailler(trace)
				local ok, result = pcall(envoyer, mesh)
				mesh:Destroy()
				numeros[empreinte] = if ok then result else nil :: any
				compter(if ok then "Envoyees" else "Refusees")
				if not ok then
					sortie:SetAttribute("Erreur", tostring(result))
				end
			end
		end
		compter("Formes")
		local part = Instance.new("MeshPart")
		part:SetAttribute("Numero", numeros[empreinte] or nil)
		part:SetAttribute("Empreinte", empreinte)
		part:SetAttribute("Pleine", if collision == Enum.CollisionFidelity.Hull then 1 else 0)
		return part
	end

	-- Les objets moulés qui auront une version allégée (voir Bloc.moule)
	local leger = Formes.leger
	local objets = {}
	Formes.leger = function(key, make, fondre)
		objets[key] = { make = make, fondre = fondre }
		return {}
	end
	local tout = Chantier.tout()
	Formes.attendre(tout)
	Formes.leger = leger

	local function arrondi(value: number): number
		return math.round(value * 1e4) / 1e4
	end
	local function ligne(matiere: string, part: Instance, centre: Vector3, poids: number): { any }?
		local numero = part:GetAttribute("Numero")
		if not numero then
			return nil
		end
		return { matiere, numero, arrondi(centre.X), arrondi(centre.Y), arrondi(centre.Z), poids, part:GetAttribute("Pleine"), part:GetAttribute("Empreinte") }
	end
	local registre = { formes = {}, loin = {} }
	-- Une demande dont une forme manque se fabriquera tout entière, comme avant
	for key, list in Formes._inventaire(tout) do
		local lignes = {}
		for _, forme in list do
			local gardee = if forme.part then ligne(forme.matiere, forme.part, forme.centre, forme.poids) else nil
			if gardee then
				table.insert(lignes, gardee)
			end
		end
		if #list > 0 and #lignes == #list then
			registre.formes[key] = lignes
		end
	end

	local parNumero = {}
	for key, objet in objets do
		for matiere, numero in Formes.leger(key, objet.make, objet.fondre) do
			parNumero[tostring(numero)] = { key = key, matiere = matiere }
		end
	end
	Formes.alleger()
	repeat
		task.wait()
	until Formes._allege()
	local dossier = ReplicatedStorage.FormesLoin
	local manque = {}
	for _, forme in dossier:GetChildren() do
		local de = parNumero[forme.Name]
		local gardee = if forme:IsA("Folder") then { de.matiere, 0, 0, 0, 0 } else ligne(de.matiere, forme, forme:GetAttribute("Centre"), 0)
		if gardee then
			registre.loin[de.key] = registre.loin[de.key] or {}
			table.insert(registre.loin[de.key], gardee)
		else
			manque[de.key] = true
		end
	end
	for key in manque do
		registre.loin[key] = nil
	end
	dossier:Destroy()
	sortie.Value = HttpService:JSONEncode(registre)
end

task.spawn(function()
	local ok, problem = pcall(travail)
	sortie:SetAttribute("Etat", if ok then "fini" else `échec : {problem}`)
end)
