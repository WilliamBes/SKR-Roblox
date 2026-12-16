-- Point d'entrée du serveur : crée les remotes, charge les données et démarre les services.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(ServerScriptService.Commun.PlayerData)
local T = require(ReplicatedStorage.Shared.T)

local Services = script.Parent.Services
local PlotService = require(Services.PlotService)
local PassService = require(Services.PassService)
local RestrictionService = require(Services.RestrictionService)
local EconomyService = require(Services.EconomyService)
local MeteorService = require(Services.MeteorService)
local ShopService = require(Services.ShopService)
local RewardService = require(Services.RewardService)
local LeaderboardService = require(Services.LeaderboardService)
local PetService = require(Services.PetService)
local StatsService = require(Services.StatsService)
local FriendService = require(Services.FriendService)
local BadgeAwardService = require(Services.BadgeAwardService)
local DecorService = require(Services.DecorService)
local StormService = require(Services.StormService)
local GiantService = require(Services.GiantService)
local SpecialService = require(Services.SpecialService)
local NotificationService = require(Services.NotificationService)
local ExpeditionService = require(Services.ExpeditionService)
local SpeedService = require(Services.SpeedService)
local HomeService = require(Services.HomeService)
local ReglagesService = require(Services.ReglagesService)
local PlaytimeService = require(Services.PlaytimeService)

-- Remotes (communication serveur <-> client)
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in { "State", "Action", "Collected", "Impact", "Announce", "Notify", "Hatched", "WorldUnlocked" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

local template = {
	cash = 0,
	totalEarned = 0,
	rebirths = 0,
	upgrades = {},
	boostUntil = 0,
	speedUntil = 0, -- fin du boost de vitesse de marche
	passOff = {}, -- passes que le joueur a coupés dans les Réglages (clé du pass → true, voir PassService)
	playSeconds = 0, -- temps de jeu cumulé, en secondes (voir PlaytimeService)
	volumes = {}, -- volume de chaque son, de 0 à 1 (voir Config.AudioChannels)
	purchases = {},
	robuxSpent = 0,
	meteorsCollected = 0,
	questIndex = 1,
	lastDaily = 0,
	dailyStreak = 0,
	dailyGrace = Config.Daily.graceMax, -- jours de grâce : manquer un jour sans perdre la série
	codesUsed = {},
	questDay = 0, -- jour des quêtes en cours
	questCounts = {},
	questPaid = {},
	pets = {},
	meteorsFound = {}, -- météores ramassés par rareté
	lastSeen = 0, -- heure de la dernière visite, pour les gains hors ligne
	petManual = false, -- true quand le joueur a composé son équipe
	petTeam = {},
	expeditions = {}, -- familiers en expédition (voir ExpeditionService)
	referredBy = 0, -- UserId du parrain, une fois la récompense d'invitation donnée
	inviteDay = 0,
	inviteCount = 0,
}
for _, key in Config.AudioChannels do
	template.volumes[key] = 1
end
for key in Config.Upgrades do
	template.upgrades[key] = 0
end

StatsService.init()
PlotService.init()
DecorService.init()
PassService.init()
RestrictionService.init()

-- Le jeu doit être prêt avant de charger les joueurs
local store
local function onLoaded(player: Player, data)
	-- Mode test (Studio seulement)
	if RunService:IsStudio() then
		data.cash = math.max(data.cash, Config.Studio.minCash)
		data.rebirths = math.max(data.rebirths, Config.Studio.minRebirths)
	end
	-- Avant tout gain : les effets des passes en dépendent
	RestrictionService.load(player)
	PassService.load(player, data)
	if player.Parent == nil then
		return
	end
	local plot = PlotService.assign(player)
	if not plot then
		player:Kick(T:get(player.LocaleId, "kick_full"))
		return
	end
	PlotService.updateVisuals(plot, data)
	-- Entonnoir du tutoriel : seulement pour les nouveaux joueurs
	if data.questIndex == 1 and data.totalEarned == 0 then
		StatsService.onboarding(player, 1, "join")
	end

	local function placeCharacter(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and plot.owner == player then
			task.wait() -- laisse Roblox finir de placer le personnage
			character:PivotTo(PlotService.spawnCFrame(plot))
		end
	end
	player.CharacterAdded:Connect(placeCharacter)
	if player.Character then
		task.spawn(placeCharacter, player.Character)
	end

	RewardService.setupPlayer(player, data)
	PetService.setupPlayer(player, data)
	EconomyService.setupPlayer(player, data)
	FriendService.setupPlayer(player, data)
	NotificationService.setupPlayer(player, data)
	SpeedService.setupPlayer(player, data)
	PlaytimeService.setupPlayer(player, data)
end

local testMode = RunService:IsStudio()
	and (Config.Studio.infiniteCash or Config.Studio.minCash > 0 or Config.Studio.minRebirths > 0)
store = PlayerData.new(Config.DataStoreName, template, {
	noSave = testMode, -- en mode test, rien n'est sauvegardé
	kickMessage = function(player: Player)
		return T:get(player.LocaleId, "kick_data")
	end,
})
EconomyService.init(store, remotes)
MeteorService.init(remotes)
StormService.init(remotes)
GiantService.init(remotes)
SpecialService.init(remotes)
ShopService.init(store)
RewardService.init()
PetService.init(remotes)
ExpeditionService.init()
SpeedService.init()
HomeService.init()
ReglagesService.init(store, template)
PlaytimeService.init()
FriendService.init()
NotificationService.init()
BadgeAwardService.init(testMode)
LeaderboardService.init(store, testMode)
store.Loaded:Connect(onLoaded)

-- Les joueurs déjà chargés avant la connexion (rare, surtout en test)
for _, player in Players:GetPlayers() do
	local data = store:get(player)
	if data and not PlotService.get(player) then
		task.spawn(onLoaded, player, data)
	end
end
