-- Chapitres, missions, quêtes du jour, cadeaux, série quotidienne, codes, index et boosts : tout est vérifié ici, sur la
-- sauvegarde, avant de donner quoi que ce soit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cadeaux = require(ReplicatedStorage.Shared.Cadeaux)
local Chapitres = require(ReplicatedStorage.Shared.Chapitres)
local Codes = require(script.Parent.Parent.Codes)
local Config = require(ReplicatedStorage.Shared.Config)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Recompenses = require(ReplicatedStorage.Shared.Recompenses)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local RewardService = {}

local lastCode: { [Player]: number } = {}

local function today(): number
	return os.time() // 86400
end

-- Donne la récompense et l'annonce : le client écrit ce qu'elle contient (évènement « reward »). origin : d'où elle
-- vient, pour les statistiques (Config.Analytics.skus)
local function give(player: Player, data: any, reward: any, origin: string)
	local money = if reward.money then Recompenses.money(Config, data, reward.money) else nil
	local before = data.money
	Recompenses.give(Config, data, reward)
	StatsService.reward(player, data, before, origin)
	StatsService.event(player, "Reward", 1, origin)
	Session.send(player, "reward", { money = money, seeds = reward.seeds, boost = reward.boost })
	Session.changed(player)
end

function RewardService.init()
	Session.onAction("mission", function(player, data, kind)
		local reward = Missions.claim(Config, data, kind)
		if reward then
			give(player, data, reward, "Mission")
		end
	end)
	Session.onAction("chapter", function(player, data, number)
		local reward = Chapitres.claim(Config, data, number)
		if reward then
			give(player, data, reward, "Chapter")
		end
	end)
	Session.onAction("quest", function(player, data, kind)
		Missions.refresh(Config, data, today())
		local reward, all = Missions.claimQuest(Config, data, kind)
		if reward then
			give(player, data, reward, "Quest")
		end
		if all then
			give(player, data, all, "Quest")
		end
	end)
	Session.onAction("gift", function(player, data)
		Missions.refresh(Config, data, today())
		local reward = Cadeaux.openGift(Config, data)
		if reward then
			give(player, data, reward, "Gift")
		end
	end)
	Session.onAction("streak", function(player, data)
		local reward = Cadeaux.claimStreak(Config, data, today())
		if reward then
			give(player, data, reward, "Streak")
		end
	end)
	Session.onAction("code", function(player, data, text)
		local now = os.clock()
		if type(text) ~= "string" or #text > Config.CodeLength or now - (lastCode[player] or -math.huge) < 1 then
			return
		end
		lastCode[player] = now
		local code = string.upper((string.gsub(text, "%s", "")))
		local reward = Codes[code]
		if not reward then
			Session.notify(player, "msg_codeWrong", nil, "bad")
		elseif data.codes[code] then
			Session.notify(player, "msg_codeUsed", nil, "bad")
		else
			data.codes[code] = true
			give(player, data, reward, "Code")
		end
	end)

	Session.onJoin(function(_player, data)
		Missions.refresh(Config, data, today())
		Cadeaux.discover(data) -- ce qu'il avait déjà : pas d'annonce
	end)
	Session.onReset(function(_player, data)
		Missions.refresh(Config, data, today())
	end)
	Session.onLeave(function(player)
		lastCode[player] = nil
	end)
	Session.onState(function(_player, _data, state)
		state.day = today()
	end)
	Session.onTick(1, function(seconds)
		for player, data in Session.all() do
			data.play += seconds
			local before = data.today.day
			Missions.refresh(Config, data, today())
			local ended = Recompenses.tick(data, seconds)
			for _, found in Cadeaux.discover(data) do
				Session.send(player, "discovered", found.item, found.rarity)
				ended = true
			end
			if ended or before ~= data.today.day then
				Session.changed(player)
			end
		end
	end)
end

return RewardService
