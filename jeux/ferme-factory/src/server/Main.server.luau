-- Point d'entrée du serveur : construit le monde, branche chaque service sur la session, puis charge les joueurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)
local Modeles = script.Parent.Modeles
local Batiments = require(Modeles.Batiments)
local Caisse = require(Modeles.Caisse)
local Decor = require(Modeles.Decor)
local Routes = require(Modeles.Routes)
local Village = require(Modeles.Village)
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

-- Construit à blanc, puis jette, ce qui demande le plus de formes : le village, les routes, et ce qui
-- n'apparaît qu'en cours de partie (achats, récolte). Leurs formes sont fabriquées toutes ensemble,
-- et personne n'attendra ensuite.
local function essai()
	local bin = Instance.new("Folder")
	Formes.prechauffer()
	Village.build(bin)
	Routes.build(bin)
	Batiments.chauffer()
	for _, cap in { 100, 250, 500, 1000 } do
		Caisse.build(bin, { item = "wheat", rarity = 1, n = 0, cap = cap }, CFrame.identity)
	end
	Decor.fieldBorder(bin, CFrame.identity, 10)
	bin:Destroy()
end

Formes.preparer(essai)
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
