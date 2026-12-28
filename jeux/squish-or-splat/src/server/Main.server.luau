-- Point d'entrée du serveur : construit la carte, branche chaque service sur la session, puis charge les joueurs.
local Players = game:GetService("Players")

local Decor = require(script.Parent.Decor)
local Place = require(script.Parent.Place)
local Services = script.Parent.Services
local Session = require(Services.Session)
local BlockService = require(Services.BlockService)
local BonusService = require(Services.BonusService)
local CapsuleService = require(Services.CapsuleService)
local DuelService = require(Services.DuelService)
local EventService = require(Services.EventService)
local HeartService = require(Services.HeartService)
local MissionService = require(Services.MissionService)
local PressService = require(Services.PressService)
local ProgressService = require(Services.ProgressService)
local RankingService = require(Services.RankingService)
local ResetService = require(Services.ResetService)
local ShopService = require(Services.ShopService)
local SlimeService = require(Services.SlimeService)
local StandService = require(Services.StandService)
local TradeService = require(Services.TradeService)
local TutorialService = require(Services.TutorialService)

-- Le personnage n'apparaît qu'une fois son stand attribué
Players.CharacterAutoLoads = false
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			humanoid.WalkSpeed = 24
			humanoid.Died:Connect(function()
				task.wait(Players.RespawnTime)
				if player.Parent then
					player:LoadCharacterAsync()
				end
			end)
		end
	end)
end)

Decor.build()
Place.build()
BonusService.init()
TutorialService.init()
-- Le stand avant la presse : elle y publie ses blocs
StandService.init()
PressService.init()
BlockService.init()
DuelService.init()
MissionService.init()
ProgressService.init()
EventService.init()
SlimeService.init()
HeartService.init()
TradeService.init()
CapsuleService.init()
RankingService.init()
ResetService.init()
ShopService.init()
Session.start()
