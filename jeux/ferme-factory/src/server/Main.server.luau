-- Point d'entrée du serveur : construit le monde, branche chaque service sur la session, puis charge les joueurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)
local Services = script.Parent.Services
local Session = require(Services.Session)
local WorldService = require(Services.WorldService)
local PlotService = require(Services.PlotService)
local CarryService = require(Services.CarryService)
local FieldService = require(Services.FieldService)
local MarketService = require(Services.MarketService)
local ProgressService = require(Services.ProgressService)
local FarmerService = require(Services.FarmerService)
local TutorialService = require(Services.TutorialService)

Formes.prechauffer()
WorldService.init()
-- En premier : les autres services ont besoin de la ferme du joueur
PlotService.init()
CarryService.init()
FieldService.init()
MarketService.init()
ProgressService.init()
FarmerService.init()
TutorialService.init()

Formes.fermer()
Session.start()
