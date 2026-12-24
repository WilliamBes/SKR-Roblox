-- Point d'entrée du serveur : construit le monde, branche chaque service sur la session, puis charge les joueurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)
local Modeles = script.Parent.Modeles
local Allee = require(Modeles.Allee)
local Batiments = require(Modeles.Batiments)
local Caisse = require(Modeles.Caisse)
local Decor = require(Modeles.Decor)
local Outils = require(Modeles.Outils)
local Portage = require(Modeles.Portage)
local Stations = require(Modeles.Stations)
local Vehicules = require(Modeles.Vehicules)
local Config = require(ReplicatedStorage.Shared.Config)
local Services = script.Parent.Services
local Session = require(Services.Session)
local WorldService = require(Services.WorldService)
local AbsenceService = require(Services.AbsenceService)
local PlotService = require(Services.PlotService)
local CarryService = require(Services.CarryService)
local FieldService = require(Services.FieldService)
local MarketService = require(Services.MarketService)
local ProgressService = require(Services.ProgressService)
local FarmerService = require(Services.FarmerService)
local TutorialService = require(Services.TutorialService)
local VehicleService = require(Services.VehicleService)
local AtelierService = require(Services.AtelierService)
local ConveyorService = require(Services.ConveyorService)
local KeeperService = require(Services.KeeperService)
local StockageService = require(Services.StockageService)
local PorterService = require(Services.PorterService)
local ConcessionService = require(Services.ConcessionService)
local GarageService = require(Services.GarageService)
local CourierService = require(Services.CourierService)
local FriendService = require(Services.FriendService)
local SettingsService = require(Services.SettingsService)
local RewardService = require(Services.RewardService)
local BadgeAwardService = require(Services.BadgeAwardService)
local RankingService = require(Services.RankingService)
local ReminderService = require(Services.ReminderService)
local WeatherService = require(Services.WeatherService)
local ShopService = require(Services.ShopService)

-- Construit à blanc, puis jette, tout ce qui demande des formes : le village, une ferme, et ce qui n'apparaît qu'en cours
-- de partie (achats, récolte). Leurs formes sont fabriquées toutes ensemble, et personne n'attendra ensuite.
local function essai()
	local bin = Instance.new("Folder")
	Formes.prechauffer()
	WorldService.paysage(bin)
	PlotService.terrain(bin, CFrame.identity, 1)
	for _, paved in { false, true } do
		Allee.build(bin, CFrame.identity, -Config.Map.farmDepth / 2, Config.Farm.laneEnd, paved)
	end
	Batiments.chauffer()
	for _, cap in { 50, 75, 100, 150 } do
		Caisse.build(bin, { item = "wheat", rarity = 1, n = 0, cap = cap }, CFrame.identity)
		Caisse.light(bin, { item = "wheat", rarity = 1, n = 0, cap = cap }, CFrame.identity)
	end
	for item in Config.Items do
		Caisse.build(bin, { item = item, rarity = 1, n = 0, cap = Config.CrateSize }, CFrame.identity)
	end
	Decor.fieldBorder(bin, CFrame.identity, Config.Field.size * Config.Farm.tile + 2)
	Decor.stump(bin, Vector3.zero, Random.new(1))
	Decor.log(bin, Vector3.zero, Random.new(1))
	-- Terrains et bâtiments pas encore achetés, outils des fermiers, charrettes et véhicules des livreurs
	Batiments.fallow(bin, CFrame.identity, Config.Field.size * Config.Farm.tile, 1)
	Batiments.ruin(bin, "tank", CFrame.identity, 1)
	for _, kind in FarmerService.TOOLS do
		Outils.build(kind).Parent = bin
	end
	Portage.templates(bin)
	for _, kind in Config.VehicleOrder do
		Vehicules.build(kind, bin, CFrame.identity)
		Stations.build(bin, CFrame.identity, kind, 1)
	end
	Stations.build(bin, CFrame.identity, "libre", 1)
	bin:Destroy()
end

-- Le personnage n'apparaît qu'une fois la ferme du joueur attribuée (PlotService), directement dessus
game:GetService("Players").CharacterAutoLoads = false

Formes.preparer(essai)
WorldService.init()
-- Avant tous les autres : la ferme se dessine avec ce que les employés ont fait pendant l'absence
AbsenceService.init()
-- Puis : les autres services ont besoin de la ferme du joueur
PlotService.init()
-- Avant CarryService : à l'arrivée, la sauvegarde doit dire « à pied » avant que les caisses s'affichent
VehicleService.init()
GarageService.init()
CarryService.init()
FieldService.init()
MarketService.init()
ConcessionService.init()
ProgressService.init()
AtelierService.init()
ConveyorService.init()
FarmerService.init()
-- Après FarmerService, qui crée le dossier des employés
KeeperService.init()
StockageService.init()
PorterService.init()
-- Après PorterService, qui fabrique les modèles et rend les caisses restées en route
CourierService.init()
TutorialService.init()
FriendService.init()
SettingsService.init()
RewardService.init()
BadgeAwardService.init()
RankingService.init()
ReminderService.init()
WeatherService.init()
ShopService.init()

Formes.fermer()
Session.start()
