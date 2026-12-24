-- Point d'entrée du serveur : construit le monde, branche chaque service sur la session, puis charge les joueurs.
local debut = os.clock() -- ESSAI_CHRONO
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Chrono = require(ReplicatedStorage.Shared.Chrono) -- ESSAI_CHRONO
Chrono.dire(string.format("serveur : premier script %.2f", debut)) -- ESSAI_CHRONO

local Formes = require(ReplicatedStorage.Shared.Formes)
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
local StatsService = require(Services.StatsService)
local ReminderService = require(Services.ReminderService)
local WeatherService = require(Services.WeatherService)
local BienfaitService = require(Services.BienfaitService)
local BancService = require(Services.BancService)
local TitleService = require(Services.TitleService)
local ShopService = require(Services.ShopService)
local Chantier = require(Services.Chantier)

-- Le personnage n'apparaît qu'une fois la ferme du joueur attribuée (PlotService), directement dessus
game:GetService("Players").CharacterAutoLoads = false

-- Les formes du paysage et d'une ferme neuve d'abord ; celles des appareils et du village suivent (voir Chantier)
Chrono.dire("modules charges") -- ESSAI_CHRONO
local depart = Chantier.depart()
Chrono.dire("essai a blanc du depart fait") -- ESSAI_CHRONO
Chantier.appareils()
Chrono.dire("essai a blanc des appareils fait") -- ESSAI_CHRONO
local village = Chantier.village()
Chrono.dire("essai a blanc du village fait") -- ESSAI_CHRONO
Formes.attendre(depart)
Chrono.bilan("formes du depart pretes") -- ESSAI_CHRONO
WorldService.init()
Chrono.dire("monde pose") -- ESSAI_CHRONO
Chantier.init()
-- Avant tous les autres : la ferme se dessine avec ce que les employés ont fait pendant l'absence
AbsenceService.init()
-- Puis : les autres services ont besoin de la ferme du joueur
PlotService.init()
Chrono.dire("fermes posees") -- ESSAI_CHRONO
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
BienfaitService.init()
BancService.init()
TitleService.init()
WeatherService.init()
ShopService.init()
StatsService.init()

Formes.fermer()
Chrono.dire("services prets") -- ESSAI_CHRONO
Session.start()
Chrono.dire("joueurs admis") -- ESSAI_CHRONO
Chantier.suite(village)
Chrono.bilan("tout est pret") -- ESSAI_CHRONO
