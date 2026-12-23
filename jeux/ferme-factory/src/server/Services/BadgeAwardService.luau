-- Donne les badges Roblox mérités (Config.Badges). Roblox affiche lui-même l'annonce au joueur. Un badge sans numéro
-- n'est pas encore créé sur Roblox : il est ignoré.
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cadeaux = require(ReplicatedStorage.Shared.Cadeaux)
local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)

local BadgeAwardService = {}

local CHECK = 5 -- secondes entre deux vérifications
local RETRY = 60 -- secondes avant un nouvel essai si Roblox n'a pas répondu

local handled: { [Player]: { [string]: boolean } } = {}

local function award(player: Player, key: string, id: number)
	local ok, err = pcall(function()
		if not BadgeService:UserHasBadgeAsync(player.UserId, id) then
			BadgeService:AwardBadgeAsync(player.UserId, id)
		end
	end)
	if not ok then
		warn("[Badges] " .. key .. " : " .. tostring(err))
		task.delay(RETRY, function()
			if handled[player] then
				handled[player][key] = nil
			end
		end)
	end
end

function BadgeAwardService.init()
	local ids: { [string]: number } = {}
	for _, badge in Config.Badges do
		if badge.id ~= 0 then
			ids[badge.key] = badge.id
		end
	end
	if next(ids) == nil then
		return
	end
	Session.onLeave(function(player)
		handled[player] = nil
	end)
	Session.onTick(CHECK, function()
		for player, data in Session.all() do
			-- Pas de vrai badge pour une partie d'essai
			if not Session.saved(player) then
				continue
			end
			local done = handled[player] or {}
			handled[player] = done
			for _, key in Cadeaux.badges(Config, data) do
				if ids[key] and not done[key] then
					done[key] = true
					task.spawn(award, player, key, ids[key])
				end
			end
		end
	end)
end

return BadgeAwardService
