-- L'ordre des travaux au démarrage du serveur. Le moteur ne fabrique qu'une quarantaine de formes par seconde (voir
-- shared/Formes) : d'abord celles du paysage et d'une ferme neuve, pour que le premier joueur entre vite ; puis celles du
-- village ; puis tout ce qui peut s'acheter, pendant qu'il joue. Un modèle du jeu se construit donc ici une fois à blanc.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Config = require(ReplicatedStorage.Shared.Config)
local Donnees = require(ReplicatedStorage.Shared.Donnees)
local Formes = require(ReplicatedStorage.Shared.Formes)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Modeles = script.Parent.Parent.Modeles
local Allee = require(Modeles.Allee)
local Batiments = require(Modeles.Batiments)
local Bloc = require(Modeles.Bloc)
local Caisse = require(Modeles.Caisse)
local Convoyeur = require(Modeles.Convoyeur)
local Decor = require(Modeles.Decor)
local Marquage = require(Modeles.Marquage)
local Outils = require(Modeles.Outils)
local Portage = require(Modeles.Portage)
local Rayonnage = require(Modeles.Rayonnage)
local Stations = require(Modeles.Stations)
local Vehicules = require(Modeles.Vehicules)
local Village = require(Modeles.Village)
local FarmerService = require(script.Parent.FarmerService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local WorldService = require(script.Parent.WorldService)
local FormesAppareil = require(StarterPlayer.StarterPlayerScripts.Jeu.FormesAppareil)

local Chantier = {}

local ID = CFrame.identity
local complet = false -- toutes les formes du jeu sont prêtes

-- Construit à blanc, puis jette : restent les formes demandées, ajoutées à lot
local function blanc(lot: Formes.Lot, build: (Instance) -> (), passeDevant: boolean?)
	local demandees = Formes.demander(function()
		local bin = Instance.new("Folder")
		build(bin)
		bin:Destroy()
	end, passeDevant)
	for key, demande in demandees do
		lot[key] = demande
	end
end

local function vehicule(bin: Instance, kind: string)
	Vehicules.build(kind, bin, ID)
	Stations.build(bin, ID, kind, 1)
	Bloc.dessin(bin, Config.Vehicles[kind].icon, ID, 1) -- sur la borne du garage
end

-- Une ferme telle qu'elle apparaît à l'arrivée de son joueur, d'après sa sauvegarde ; nil : une ferme libre
local function ferme(bin: Instance, data: any)
	for _, key in Config.BuildingOrder do
		Batiments.build(bin, key, ID, data)
	end
	Allee.build(bin, ID, -Config.Map.farmDepth / 2, Config.Farm.laneEnd, Progression.lanePaved(Config, data))
	if data then
		Outils.essai(bin, data)
		vehicule(bin, data.garage.now.player)
		vehicule(bin, data.garage.want.player)
		if data.owned.courier or data.garage.now.courier ~= "" then
			vehicule(bin, Garage.driven(Config, data, "courier"))
		end
		for _, key in Config.BeltOrder do
			if data.owned[key] then
				Convoyeur.build(bin, ID, key)
			end
		end
	end
end

-- Ce qu'il faut à l'arrivée du premier joueur : le paysage, une ferme libre, une ferme neuve et les objets qu'on y porte
function Chantier.depart(): Formes.Lot
	local lot: Formes.Lot = {}
	blanc(lot, function(bin)
		Formes.prechauffer()
		PlotService.terrain(bin, ID, 1)
		ferme(bin, nil)
		ferme(bin, Donnees.new(Config))
		Stations.build(bin, ID, "libre", 1)
		for seed = 0, 1 do
			Batiments.fallow(bin, ID, seed)
		end
		Decor.fieldBorder(bin, ID, Config.Field.size * Config.Farm.tile + 2)
		Marquage.build(bin, ID, Config.Farm.zone[1], Config.Farm.zone[2])
		Rayonnage.essai(bin)
		for _, kind in FarmerService.TOOLS do
			Outils.employe(bin, kind)
		end
		for item in Config.Items do
			Caisse.build(bin, { item = item, rarity = 1, n = 0, cap = Config.CrateSize }, ID)
			Caisse.light(bin, { item = item, rarity = 1, n = 0, cap = Config.CrateSize }, ID)
		end
		Portage.templates(bin)
		WorldService.paysage(bin)
	end)
	return lot
end

-- Celles que dessinent les appareils eux-mêmes (employés, cultures, prairie, flèche)
local function appareils(): Formes.Lot
	local lot: Formes.Lot = {}
	blanc(lot, function()
		Formes.prechauffer()
		FormesAppareil.depart()
	end)
	return lot
end

-- Ils les reçoivent toutes faites
function Chantier.appareils()
	task.spawn(Formes.partager, appareils(), "Depart", true)
end

local function village(): Formes.Lot
	local lot: Formes.Lot = {}
	for _, etape in Village.ETAPES do
		task.wait()
		blanc(lot, etape)
	end
	return lot
end

local function habitants(): Formes.Lot
	local lot: Formes.Lot = {}
	task.wait()
	blanc(lot, FormesAppareil.suite)
	return lot
end

-- Tout ce qui s'achète. Le serveur souffle entre deux constructions
local function achats(): Formes.Lot
	local lot: Formes.Lot = {}
	for _, kind in Config.VehicleOrder do
		task.wait()
		blanc(lot, function(bin)
			vehicule(bin, kind)
		end)
	end
	for _, essai in Batiments.essais() do
		task.wait()
		blanc(lot, essai)
	end
	for _, key in Config.BeltOrder do
		task.wait()
		blanc(lot, function(bin)
			Convoyeur.build(bin, ID, key)
		end)
	end
	task.wait()
	blanc(lot, function(bin)
		Allee.build(bin, ID, -Config.Map.farmDepth / 2, Config.Farm.laneEnd, true)
	end)
	task.wait()
	blanc(lot, Outils.essai)
	return lot
end

-- Tout ce qu'un joueur peut tenir ou conduire
local function portes(): Formes.Lot
	local lot: Formes.Lot = {}
	blanc(lot, function(bin)
		Outils.essai(bin)
		for item in Config.Items do
			local crate = { item = item, rarity = 1, n = 0, cap = Config.CrateSize }
			Caisse.build(bin, crate, ID)
			Caisse.light(bin, crate, ID)
		end
		for _, kind in Config.VehicleOrder do
			Vehicules.build(kind, bin, ID)
		end
	end)
	return lot
end

-- Les formes du village, demandées derrière les autres, puis celles de ses habitants et des petites bêtes, pour les appareils
function Chantier.village(): Formes.Lot
	local lot = village()
	task.spawn(Formes.partager, habitants(), "Suite")
	return lot
end

-- Toutes les formes du jeu, pour outils/enregistrer.luau
function Chantier.tout(): Formes.Lot
	local tout = Chantier.depart()
	for _, lot in { appareils(), village(), habitants(), achats() } do
		for key, demande in lot do
			tout[key] = demande
		end
	end
	return tout
end

function Chantier.init()
	-- Un joueur qui arrive pendant les travaux attend que sa ferme soit prête, avant tout le reste
	Session.onPrepare(function(data)
		if complet then
			return
		end
		local lot: Formes.Lot = {}
		blanc(lot, function(bin)
			ferme(bin, data)
		end, true)
		Formes.attendre(lot, true)
		if data.owned.courier then
			Portage.livraison(Garage.driven(Config, data, "courier"))
		end
	end)
end

-- Une fois les joueurs admis : le village dès que ses formes sont prêtes, puis ce qui s'achète
function Chantier.suite(duVillage: Formes.Lot)
	task.spawn(function()
		Formes.attendre(duVillage)
		WorldService.village()
	end)
	Formes.attendre(achats())
	complet = true
	Formes.habiller(portes)
	for _, kind in Config.VehicleOrder do
		Portage.livraison(kind)
		task.wait()
	end
	PlotService.finir()
	Formes.alleger()
end

return Chantier
