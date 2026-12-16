-- Attribue les badges Roblox mérités. Roblox affiche lui-même la notification au joueur.
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)

local BadgeAwardService = {}

local RETRY_SECONDS = 60

-- Badges déjà traités (ou en cours) pour chaque joueur présent
local handled: { [Player]: { [string]: boolean } } = {}
local ids: { [string]: number } = {}

local function award(player: Player, key: string)
	local ok, err = pcall(function()
		if not BadgeService:UserHasBadgeAsync(player.UserId, ids[key]) then
			BadgeService:AwardBadgeAsync(player.UserId, ids[key])
		end
	end)
	if not ok then
		warn("[Badges] " .. key .. " : " .. tostring(err))
		-- Nouvel essai plus tard, au prochain changement d'état
		task.delay(RETRY_SECONDS, function()
			if handled[player] then
				handled[player][key] = nil
			end
		end)
	end
end

-- disabled : mode test Studio, pour ne pas donner de vrais badges avec des données truquées
function BadgeAwardService.init(disabled: boolean)
	if disabled then
		return
	end
	for _, badge in Config.Badges do
		if badge.id ~= 0 then
			ids[badge.key] = badge.id
		end
	end

	EconomyService.registerStateExtra(function(player, data)
		local done = handled[player]
		if not done then
			done = {}
			handled[player] = done
		end
		for _, key in Regles.earnedBadges(data, Config.Badges, #Config.Quests) do
			if ids[key] and not done[key] then
				done[key] = true
				task.spawn(award, player, key)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		handled[player] = nil
	end)
end

return BadgeAwardService
