-- Les amis présents sur le serveur : chacun rapporte un bonus de ventes et d'XP (Config.Friends).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Session = require(script.Parent.Session)

local FriendService = {}

local friends: { [Player]: { [Player]: boolean } } = {} -- joueurs arrivés, avec leurs amis présents

local function count(player: Player): number
	local total = if RunService:IsStudio() then Config.Studio.friends else 0
	for _ in friends[player] do
		total += 1
	end
	return total
end

-- Applique le bonus qui correspond aux amis présents
local function refresh(player: Player)
	local data = Session.data(player)
	if data then
		Progression.setFriends(data, count(player))
		Session.changed(player)
	end
end

-- Roblox peut échouer à répondre : quelques essais, sinon on les considère comme inconnus
local function areFriends(player: Player, other: Player): boolean
	for attempt = 1, Config.Friends.tries do
		local ok, result = pcall(function()
			return player:IsFriendsWithAsync(other.UserId)
		end)
		if ok then
			return result
		end
		if attempt < Config.Friends.tries then
			task.wait(Config.Friends.retryDelay)
		end
	end
	return false
end

local function welcome(player: Player, friend: Player)
	friends[player][friend] = true
	refresh(player)
	local percent = math.floor((Progression.friendBonus(Config, Session.data(player)) - 1) * 100 + 0.5)
	Session.notify(player, "msg_friend", { friend.DisplayName, percent }, "good")
end

local function check(player: Player, other: Player)
	-- La réponse a pu tarder : les deux joueurs doivent toujours être là
	if areFriends(player, other) and friends[player] and friends[other] and not friends[player][other] then
		welcome(player, other)
		welcome(other, player)
	end
end

function FriendService.init()
	Session.onJoin(function(player)
		friends[player] = {}
		refresh(player)
		for other in friends do
			if other ~= player then
				task.spawn(check, player, other)
			end
		end
	end)
	Session.onState(function(_, data, state)
		state.friendBonus = Progression.friendBonus(Config, data)
	end)
	Session.onLeave(function(player)
		friends[player] = nil
		for other, list in friends do
			if list[player] then
				list[player] = nil
				refresh(other)
			end
		end
	end)
end

return FriendService
