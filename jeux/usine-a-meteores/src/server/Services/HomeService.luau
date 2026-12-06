-- Bouton « retour à l'usine » : ramène le joueur sur sa plateforme, avec un délai entre deux utilisations.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)

local HomeService = {}

local lastUse: { [Player]: number } = {}

local function goHome(player: Player)
	local now = os.clock()
	if now - (lastUse[player] or -math.huge) < Config.Home.cooldown then
		return
	end
	local plot = PlotService.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not plot or not root then
		return
	end
	lastUse[player] = now
	character:PivotTo(PlotService.spawnCFrame(plot))
end

function HomeService.init()
	EconomyService.registerAction("goHome", goHome)
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
end

return HomeService
