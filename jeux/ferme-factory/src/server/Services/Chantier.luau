-- L'ordre des travaux. Le moteur ne fabrique qu'une quarantaine de formes par seconde (voir shared/Formes) : le jeu arrive donc par
-- étapes, de la plus pressée à la plus lointaine (voir shared/Arrivage). Devant son écran de chargement, un joueur n'attend que ce
-- qui l'entoure : l'entrée de sa ferme (voir PlotService), les routes, les montagnes devant lui, ce qu'il a dans les mains. Le reste
-- se construit pendant qu'il joue, du plus proche au plus loin, puis ce qui peut s'acheter. Un modèle du jeu se construit donc ici
-- une fois à blanc.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Arrivage = require(ReplicatedStorage.Shared.Arrivage)
local Config = require(ReplicatedStorage.Shared.Config)
local Donnees = require(ReplicatedStorage.Shared.Donnees)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Modeles = script.Parent.Parent.Modeles
local Allee = require(Modeles.Allee)
local Batiments = require(Modeles.Batiments)
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Convoyeur = require(Modeles.Convoyeur)
local Decor = require(Modeles.Decor)
local Marquage = require(Modeles.Marquage)
local Outils = require(Modeles.Outils)
local Paysage = require(Modeles.Paysage)
local Portage = require(Modeles.Portage)
local Rayonnage = require(Modeles.Rayonnage)
local Stations = require(Modeles.Stations)
local Vehicules = require(Modeles.Vehicules)
local FarmerService = require(script.Parent.FarmerService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local WorldService = require(script.Parent.WorldService)
local FormesAppareil = require(StarterPlayer.StarterPlayerScripts.Jeu.FormesAppareil)

local Chantier = {}

local ID = CFrame.identity
local AVANCE = 2 -- étapes en route : pendant que le moteur finit les formes de l'une, celles de la suivante se calculent

-- rang, x, z, rayon : voir shared/Arrivage ; essai : la construit à blanc ; finir : une fois ses formes prêtes, la construit pour de
-- bon ou les donne aux appareils ; prise : ses formes sont demandées
type Etape = {
	cle: string,
	rang: number,
	x: number,
	z: number,
	rayon: number,
	essai: Formes.Essai,
	finir: ((Formes.Lot) -> ())?,
	prise: boolean,
	finie: boolean,
}

local etapes: { Etape } = {}
local attendus = 0 -- joueurs devant leur écran de chargement
local personne = true -- aucun n'est encore entré

-- Ce que les services posent sur les fermes dès leur démarrage
local function base(bin: Instance)
	Formes.prechauffer()
	Marquage.build(bin, ID, Config.Farm.zone[1], Config.Farm.zone[2])
	Rayonnage.essai(bin)
	Decor.fieldBorder(bin, ID, Config.Field.size * Config.Farm.tile + 2)
end

local function vehicule(bin: Instance, kind: string)
	Vehicules.build(kind, bin, ID)
	Stations.build(bin, ID, kind, 1)
	Bloc.dessin(bin, Config.Vehicles[kind].icon, ID, 1) -- sur la borne du garage
end

local function prevoir()
	local function ajouter(cle: string, rang: number, essai: Formes.Essai, finir: ((Formes.Lot) -> ())?): Etape
		local une: Etape = { cle = cle, rang = rang, x = 0, z = 0, rayon = math.huge, essai = essai, finir = finir, prise = false, finie = false }
		table.insert(etapes, une)
		return une
	end
	-- Ce que dessinent les appareils eux-mêmes : ils reçoivent leurs formes toutes faites
	local function livrer(nom: string, rang: number, build: () -> ())
		ajouter(nom, rang, build, function(lot)
			Formes.partager(lot, nom)
		end)
	end

	-- Une ferme neuve : le plus souvent, c'est elle que le premier joueur attend
	ajouter("entree", Arrivage.ENTREE, function(bin)
		local data = Donnees.new(Config)
		PlotService.essai(bin, 1, data, true)
		Outils.essai(bin, data)
	end)
	livrer("Depart", Arrivage.ENTREE, FormesAppareil.depart)

	livrer("Champs", Arrivage.UTILE, FormesAppareil.champs)
	-- Un joueur neuf n'en a pas besoin avant une bonne minute : le décor d'abord. Pour les autres, voir avancer
	ajouter("caisses", Arrivage.VIE, function(bin)
		for item in Config.Items do
			Caisse.essai(bin, item)
		end
	end)
	ajouter("Employes", Arrivage.VIE, function(bin)
		FormesAppareil.employes()
		FarmerService.outils(bin)
		Portage.templates(bin)
	end, function()
		FarmerService.outils(ReplicatedStorage)
		Portage.templates(ReplicatedStorage)
		Formes.partager(Formes.demander(FormesAppareil.employes), "Employes")
	end)

	for _, zone in WorldService.zones() do
		local une = ajouter(zone.cle, zone.rang, zone.batir, function()
			WorldService.batir(zone)
		end)
		une.x, une.z, une.rayon = zone.x, zone.z, zone.rayon
	end
	-- Les fermes sans propriétaire, et la place vide de leur garage
	for i = 1, Config.MaxPlayers do
		local une = ajouter("ferme" .. i, Arrivage.DECOR, function(bin)
			PlotService.essai(bin, i, nil, false)
			Stations.build(bin, ID, "libre", 1)
		end, function()
			PlotService.ouvrir(PlotService.farms()[i])
		end)
		local at = WorldService.farmCFrame(i)
		une.x, une.z, une.rayon = at.X, at.Z, Config.Map.farmWidth / 2
	end
	livrer("Suite", Arrivage.VIE, FormesAppareil.suite)

	-- Tout ce qui s'achète
	for _, kind in Config.VehicleOrder do
		ajouter(kind, Arrivage.ACHATS, function(bin)
			vehicule(bin, kind)
		end)
	end
	for i, essai in Batiments.essais() do
		ajouter("batiment" .. i, Arrivage.ACHATS, essai)
	end
	for _, key in Config.BeltOrder do
		ajouter("tapis" .. key, Arrivage.ACHATS, function(bin)
			Convoyeur.build(bin, ID, key)
		end)
	end
	ajouter("goudron", Arrivage.ACHATS, function(bin)
		Allee.build(bin, ID, -Config.Map.farmDepth / 2, Config.Farm.laneEnd, true)
	end)
	ajouter("outils", Arrivage.ACHATS, function(bin)
		Outils.essai(bin)
	end)
end

-- Tout ce qu'un joueur peut tenir ou conduire
local function portes(): Formes.Lot
	return Formes.demander(function(bin)
		Outils.essai(bin)
		for item in Config.Items do
			Caisse.essai(bin, item)
		end
		for _, kind in Config.VehicleOrder do
			Vehicules.build(kind, bin, ID)
		end
	end)
end

-- Ce dont ce joueur se sert déjà ouvre le décor : ses caisses, son équipe et ses tapis
local function avancer(data: any)
	local besoins: { [string]: boolean } = { caisses = data.sales > 0 }
	for key in Config.Workers do
		besoins.Employes = besoins.Employes or data.owned[key] == true
	end
	for _, key in Config.BeltOrder do
		besoins.Employes = besoins.Employes or data.owned[key] == true
	end
	for _, une in etapes do
		if besoins[une.cle] then
			une.rang = math.min(une.rang, Arrivage.DECOR)
		end
	end
end

-- Demande les formes de cette étape, et la finit dès qu'elles sont prêtes. presse : un joueur l'attend ; déjà en route, ses formes
-- passent devant les autres
local function lancer(une: Etape, presse: boolean)
	local premiere = not une.prise
	une.prise = true
	local ok, problem = pcall(function()
		local lot = Formes.demander(une.essai, presse, true)
		if premiere then
			if not presse then
				task.wait() -- l'essai dans une image, la pose dans une autre
			end
			Formes.attendre(lot)
			if une.finir then
				une.finir(lot)
			end
		end
	end)
	if not ok then
		task.spawn(error, `Étape {une.cle} : {problem}`, 0)
	end
	une.finie = une.finie or premiere
end

-- Toutes les formes du jeu, pour outils/enregistrer.luau
function Chantier.tout(): Formes.Lot
	prevoir()
	local tout = Formes.demander(base)
	for _, une in etapes do
		for key, demande in Formes.demander(une.essai) do
			tout[key] = demande
		end
	end
	return tout
end

-- Au démarrage du serveur : demande ce que le premier joueur attendra, et attend seulement ce qu'il faut aux services
function Chantier.ouvrir()
	Formes.hater(true)
	local lot = Formes.demander(base)
	prevoir()
	for _, une in etapes do
		if une.rang == Arrivage.ENTREE then
			task.spawn(lancer, une, false)
		end
	end
	Formes.attendre(lot)
end

-- Prépare l'arrivée d'un joueur, et attend que tout ce qui l'entoure soit debout. La suite de sa ferme se construit ensuite sans
-- lui (voir PlotService)
local function accueillir(player: Player, data: any)
	local farm = PlotService.get(player)
	if not farm then
		return
	end
	Formes.hater(true)
	attendus += 1
	local lot = Formes.demander(function(bin)
		Outils.essai(bin, data)
		for _, crate in data.carried do
			Caisse.essai(bin, crate.item)
		end
	end, true)
	avancer(data)
	local proches: { Etape } = {}
	local devant = Paysage.devant(farm.index)
	for _, une in etapes do
		if table.find(devant, une.cle) then
			une.rang = Arrivage.ENTREE
		end
		if une.rang == Arrivage.ENTREE and une.finir and not une.finie then
			table.insert(proches, une)
			task.spawn(lancer, une, true)
		end
	end
	local limite = os.clock() + Config.Loading.timeout
	local prete = false
	while not prete and player.Parent and os.clock() < limite do
		prete = PlotService.entree(player) and Formes.finies(lot)
		for _, une in proches do
			prete = prete and une.finie
		end
		if not prete then
			task.wait()
		end
	end
	if (Config.Shapes :: any).hold then -- ESSAI
		Formes.hater(false)
		if personne then
			personne = false
			Formes.hater(false)
		end
		Formes.retenir(true)
		task.spawn(function()
			local fin = os.clock() + Config.Loading.entry
			while player.Parent and not player:GetAttribute("Entre") and os.clock() < fin do
				task.wait()
			end
			Formes.retenir(false)
			attendus -= 1
			for _, une in etapes do
				if une.rang == Arrivage.UTILE and not une.finie then
					task.spawn(lancer, une, true)
				end
			end
		end)
		return
	end
	attendus -= 1
	-- Ce qu'il regardera en premier passe devant le reste de sa ferme : ses cultures, et l'horizon derrière lui
	for _, une in etapes do
		if une.rang == Arrivage.UTILE and not une.finie then
			task.spawn(lancer, une, true)
		end
	end
	-- On fabrique à plein régime jusqu'à ce que son écran se lève
	task.spawn(function()
		local fin = os.clock() + Config.Loading.entry
		while player.Parent and not player:GetAttribute("Entre") and os.clock() < fin do
			task.wait()
		end
		Formes.hater(false)
		if personne then
			personne = false
			Formes.hater(false)
		end
	end)
end

-- Après PlotService, qui donne sa ferme au joueur
function Chantier.init()
	Session.onPrepare(accueillir)
	Session.onAction("entered", function(player)
		player:SetAttribute("Entre", true)
	end)
	PlotService.onRefresh(function(_, data)
		if data then
			avancer(data)
		end
		-- Le véhicule du livreur, pour les appareils, dès qu'il en a les formes
		local kind = if data and data.owned.courier then Garage.driven(Config, data, "courier") else nil
		if kind and ReplicatedStorage:FindFirstChild("ObjetsPorteurs") and Vehicules.prete(kind) then
			Portage.livraison(kind)
		end
	end)
end

-- Rien ne se commence tant qu'un joueur attend, ni avant la fin de ce qu'on attend à l'entrée
local function occupe(): boolean
	for _, une in etapes do
		if une.rang == Arrivage.ENTREE and not une.finie then
			return true
		end
	end
	return attendus > 0
end

-- Le reste, étape par étape, pendant que les joueurs jouent. Les versions de loin passent avant ce qui peut s'acheter : elles
-- soulagent les téléphones
function Chantier.poursuivre()
	local enRoute, loin = 0, false
	while true do
		while enRoute >= AVANCE or occupe() do
			task.wait()
		end
		local restantes = {}
		for _, une in etapes do
			if not une.prise then
				table.insert(restantes, une)
			end
		end
		local i = Arrivage.suivante(restantes :: any, WorldService.joueurs())
		if not i then
			break
		elseif restantes[i].rang == Arrivage.ACHATS and not loin then
			loin = true
			Formes.alleger()
			while not Formes.allege() do
				task.wait()
			end
			continue
		end
		enRoute += 1
		task.spawn(function()
			lancer(restantes[i], false)
			enRoute -= 1
		end)
		task.wait() -- une étape par image : dix maisons dont les formes existent déjà ne se posent pas toutes d'un coup
	end
	while enRoute > 0 do
		task.wait()
	end
	Formes.habiller(portes)
	for _, kind in Config.VehicleOrder do
		Portage.livraison(kind)
		task.wait()
	end
end

return Chantier
