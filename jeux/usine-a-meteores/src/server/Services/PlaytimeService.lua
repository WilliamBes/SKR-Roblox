-- Temps de jeu cumulé de chaque joueur (data.playSeconds, en secondes), pour le classement « Temps de jeu ».
-- Le temps est ajouté toutes les Config.Playtime.tickSeconds secondes et au départ du joueur : un crash
-- serveur fait perdre au plus tickSeconds secondes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PlaytimeService = {}

local tracked: { [Player]: { playSeconds: number } } = {}
local lastTick: { [Player]: number } = {}

-- Ajoute au joueur le temps écoulé depuis le dernier relevé
local function flush(player: Player)
	local data = tracked[player]
	local last = lastTick[player]
	if not data or not last then
		return
	end
	local now = os.time()
	data.playSeconds += math.max(0, now - last)
	lastTick[player] = now
end

function PlaytimeService.setupPlayer(player: Player, data)
	tracked[player] = data
	lastTick[player] = os.time()
end

function PlaytimeService.init()
	task.spawn(function()
		while true do
			task.wait(Config.Playtime.tickSeconds)
			for player in tracked do
				flush(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		flush(player)
		tracked[player] = nil
		lastTick[player] = nil
	end)
end

return PlaytimeService
