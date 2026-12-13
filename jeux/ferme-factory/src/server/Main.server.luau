-- Point d'entrée du serveur : construit le monde, branche chaque service sur la session, puis charge les joueurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formes = require(ReplicatedStorage.Shared.Formes)
local Modeles = script.Parent.Modeles
local Batiments = require(Modeles.Batiments)
local Caisse = require(Modeles.Caisse)
local Decor = require(Modeles.Decor)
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

-- Ce qui ne se construit qu'en cours de partie (achats, récolte) est construit une fois ici, puis
-- jeté : ses formes sont alors prêtes, et personne n'attendra leur fabrication
local function chauffer()
	Batiments.chauffer()
	local bin = Instance.new("Folder")
	for _, cap in { 100, 250, 500, 1000 } do
		Caisse.build(bin, { item = "wheat", rarity = 1, n = 0, cap = cap }, CFrame.identity)
	end
	Decor.fieldBorder(bin, CFrame.identity, 10)
	bin:Destroy()
end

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
chauffer()

Formes.fermer()
Session.start()
