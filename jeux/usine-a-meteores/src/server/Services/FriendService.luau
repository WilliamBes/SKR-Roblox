-- Bonus « ami sur le serveur » et récompenses d'invitation (le parrain et le nouveau joueur).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local StatsService = require(script.Parent.StatsService)

local FriendService = {}

local friends: { [Player]: { [Player]: boolean } } = {}

local function friendCount(player: Player): number
	local count = 0
	for _ in pairs(friends[player] or {}) do
		count += 1
	end
	return count
end

local function findFriends(player: Player)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local ok, isFriend = pcall(function()
				return player:IsFriendsWithAsync(other.UserId)
			end)
			-- L'appel attend le réseau : les deux joueurs doivent toujours être là
			if ok and isFriend and friends[player] and friends[other] then
				friends[player][other] = true
				friends[other][player] = true
				EconomyService.pushState(player)
				EconomyService.pushState(other)
			end
		end
	end
end

-- Roblox peut renseigner le parrain quelques secondes après l'arrivée
local function referrerId(player: Player): number
	for _ = 1, Config.Invite.joinDataTries do
		local ok, joinData = pcall(function()
			return player:GetJoinData()
		end)
		local id = ok and joinData.ReferredByPlayerId
		if id and id ~= 0 then
			return id
		end
		task.wait(1)
		if player.Parent == nil then
			break
		end
	end
	return 0
end

local function give(player: Player, data, reward, sku: string): number
	local cash = Config.incomeReward(data, reward.incomeMinutes, reward.minimum)
	EconomyService.grant(player, cash, "Invite", sku)
	EconomyService.addBoost(player, reward.boostSeconds)
	return cash
end

-- Une seule fois par nouveau joueur. Le parrain n'est récompensé que s'il est sur ce serveur.
local function rewardReferral(player: Player)
	local id = referrerId(player)
	local data = EconomyService.data(player)
	if id == 0 or id == player.UserId or not data or data.referredBy ~= 0 then
		return
	end
	data.referredBy = id
	local cash = give(player, data, Config.Invite.newPlayer, "Welcome")
	EconomyService.notify(player, "msg_invited_welcome", { Format.number(cash) }, "reward")

	local inviter = Players:GetPlayerByUserId(id)
	local inviterData = inviter and EconomyService.data(inviter)
	if not inviter or not inviterData then
		return
	end
	local allowed, day, count = Regles.inviteQuota(inviterData.inviteDay, inviterData.inviteCount, os.time() // 86400, Config.Invite.maxPerDay)
	if not allowed then
		return
	end
	inviterData.inviteDay = day
	inviterData.inviteCount = count
	local inviterCash = give(inviter, inviterData, Config.Invite.inviter, "Inviter")
	EconomyService.notify(inviter, "msg_invite_reward", { player.DisplayName, Format.number(inviterCash) }, "reward")
	StatsService.event(inviter, "InviteReward")
end

-- À appeler avant que le joueur ne gagne de l'argent : sert à reconnaître un nouveau joueur
function FriendService.setupPlayer(player: Player, data)
	friends[player] = {}
	task.spawn(findFriends, player)
	if data.totalEarned == 0 and data.rebirths == 0 then
		task.spawn(rewardReferral, player)
	end
end

function FriendService.init()
	EconomyService.registerMultiplier(function(player)
		return Regles.friendMultiplier(friendCount(player), Config.Friends.bonusPerFriend, Config.Friends.maxFriends)
	end)
	EconomyService.registerStateExtra(function(player, _data, state)
		state.friendBonus = Regles.friendMultiplier(friendCount(player), Config.Friends.bonusPerFriend, Config.Friends.maxFriends) - 1
	end)

	Players.PlayerRemoving:Connect(function(player)
		for other in pairs(friends[player] or {}) do
			if friends[other] then
				friends[other][player] = nil
				EconomyService.pushState(other)
			end
		end
		friends[player] = nil
	end)
end

return FriendService
