-- Tutoriel (objectifs), cadeaux de temps de jeu, récompense quotidienne et codes promo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local PetService = require(script.Parent.PetService)
local StatsService = require(script.Parent.StatsService)
local SpeedService = require(script.Parent.SpeedService)

local RewardService = {}

local sessionStart: { [Player]: number } = {}
local claimedGifts: { [Player]: { [number]: boolean } } = {}
local offlineGains: { [Player]: number } = {} -- gains hors ligne versés à l'arrivée

local function today(): number
	return os.time() // 86400
end

------------------------------------------------------------------------------
-- Objectifs
------------------------------------------------------------------------------
local function questProgress(quest, data): number
	if quest.type == "collect" then
		return data.meteorsCollected
	elseif quest.type == "upgrade" then
		return data.upgrades[quest.key] or 0
	elseif quest.type == "earned" then
		return data.totalEarned
	elseif quest.type == "hatch" then
		-- Un familier ne disparaît jamais (la fusion en donne un doré) : en avoir un prouve qu'un œuf a été ouvert
		return if next(data.pets) then 1 else 0
	elseif quest.type == "rebirth" then
		return data.rebirths
	end
	return 0
end

local function checkQuest(player: Player, data)
	local quest = Config.Quests[data.questIndex]
	if not quest then
		return
	end
	-- Un rebirth remet les améliorations à zéro : on considère l'objectif réussi s'il y a déjà eu un rebirth
	local done = questProgress(quest, data) >= quest.target or (data.rebirths > 0 and quest.type ~= "rebirth")
	if done then
		-- Étape 1 de l'entonnoir = arrivée du joueur, d'où le + 1
		StatsService.onboarding(player, data.questIndex + 1, quest.type .. (quest.key and "_" .. quest.key or "") .. "_" .. quest.target)
		data.questIndex += 1
		if quest.reward > 0 then
			EconomyService.grant(player, quest.reward, "Onboarding", "Quest" .. (data.questIndex - 1))
			EconomyService.notify(player, "msg_quest_done", { Format.number(quest.reward) }, "reward")
		end
		if quest.speedSeconds then
			SpeedService.addBoost(player, quest.speedSeconds)
			EconomyService.notify(player, "msg_quest_speed", { Config.Speed.boostMultiplier, Format.time(quest.speedSeconds) }, "reward")
		end
	end
end

------------------------------------------------------------------------------
-- Cadeaux de temps de jeu
------------------------------------------------------------------------------
local function claimGift(player: Player, index: any)
	local data = EconomyService.data(player)
	local gift = typeof(index) == "number" and Config.Gifts[index]
	local claimed = claimedGifts[player]
	if not data or not gift or not claimed or claimed[index] then
		return
	end
	local elapsed = os.time() - (sessionStart[player] or os.time())
	if elapsed < gift.minutes * 60 then
		return
	end
	claimed[index] = true
	if gift.boostSeconds then
		EconomyService.addBoost(player, gift.boostSeconds)
	end
	if gift.eggs then
		if gift.boostSeconds then
			EconomyService.notify(player, "msg_gift_egg_boost", { gift.eggs, Config.Boost.multiplier }, "reward")
		else
			EconomyService.notify(player, "msg_gift_egg", { gift.eggs }, "reward")
		end
		local eggKey = Config.bestEgg(data.rebirths)
		for _ = 1, gift.eggs do
			PetService.giveEgg(player, data, eggKey)
		end
		return
	end
	local cash = Config.incomeReward(data, gift.incomeMinutes, Config.GiftMinimum)
	EconomyService.grant(player, cash, "TimedReward", "Gift" .. index)
	if gift.boostSeconds then
		EconomyService.notify(player, "msg_gift_boost", { Format.number(cash), Config.Boost.multiplier }, "reward")
	else
		EconomyService.notify(player, "msg_gift", { Format.number(cash) }, "reward")
	end
end

------------------------------------------------------------------------------
-- Récompense quotidienne
------------------------------------------------------------------------------
-- Série, jours de grâce restants et jour de grâce utilisé si le joueur récupère sa récompense maintenant
local function nextStreak(data): (number, number, boolean)
	local daily = Config.Daily
	return Regles.nextDailyStreak(data.lastDaily, today(), data.dailyStreak, data.dailyGrace, daily.maxStreak, daily.graceMax, daily.graceEvery)
end

local function dailyReward(data, streak: number): number
	local days = math.min(streak, Config.Daily.rewardStreakCap)
	return Config.incomeReward(data, Config.Daily.incomeMinutesPerDay * days, Config.Daily.minimum * days)
end

-- Bonus du jour clé (en plus de la récompense du jour) : argent, ou 0 s'il n'y en a pas
local function milestoneReward(data, streak: number): number
	local milestone = Config.Daily.milestones[streak]
	return if milestone then Config.incomeReward(data, milestone.incomeMinutes, milestone.minimum) else 0
end

local function claimDaily(player: Player)
	local data = EconomyService.data(player)
	if not data or data.lastDaily >= today() then
		return
	end
	local streak, grace, saved = nextStreak(data)
	local cash = dailyReward(data, streak)
	local bonus = milestoneReward(data, streak)
	data.dailyStreak = streak
	data.dailyGrace = grace
	data.lastDaily = today()
	EconomyService.grant(player, cash, "TimedReward", "Daily" .. streak)
	EconomyService.notify(player, "msg_daily", { streak, Format.number(cash) }, "reward")
	if saved then
		EconomyService.notify(player, "msg_daily_saved", { streak }, "reward")
	end
	if bonus > 0 then
		EconomyService.grant(player, bonus, "TimedReward", "DailyBonus" .. streak)
		EconomyService.addBoost(player, Config.Daily.milestones[streak].boostSeconds)
		EconomyService.notify(player, "msg_daily_bonus", { streak, Format.number(bonus) }, "reward")
	end
end

------------------------------------------------------------------------------
-- Codes promo
------------------------------------------------------------------------------
local function redeemCode(player: Player, text: any)
	local data = EconomyService.data(player)
	if not data or typeof(text) ~= "string" or #text > 30 then
		return
	end
	local code = string.upper((text:gsub("%s", "")))
	local reward = Config.Codes[code]
	if not reward then
		EconomyService.notify(player, "msg_code_invalid", nil, "error")
		return
	end
	if data.codesUsed[code] then
		EconomyService.notify(player, "msg_code_used", nil, "error")
		return
	end
	data.codesUsed[code] = true
	local cash = (reward.cash or 0)
	if reward.incomeMinutes then
		cash += Config.incomeReward(data, reward.incomeMinutes, 0)
	end
	if cash > 0 then
		EconomyService.grant(player, cash, "Code", code)
	end
	local boostTime = reward.boostSeconds and Format.time(reward.boostSeconds)
	if reward.boostSeconds then
		EconomyService.addBoost(player, reward.boostSeconds)
	end
	if cash > 0 and boostTime then
		EconomyService.notify(player, "msg_code_both", { Format.number(cash), Config.Boost.multiplier, boostTime }, "reward")
	elseif boostTime then
		EconomyService.notify(player, "msg_code_boost", { Config.Boost.multiplier, boostTime }, "reward")
	else
		EconomyService.notify(player, "msg_code_cash", { Format.number(cash) }, "reward")
	end
end

------------------------------------------------------------------------------
-- Quêtes du jour
------------------------------------------------------------------------------
-- Remet les compteurs à zéro au changement de jour
local function refreshDailyQuests(data)
	if data.questDay ~= today() then
		data.questDay = today()
		data.questCounts = {}
		data.questPaid = {}
	end
end

local function addProgress(player: Player, kind: string, value: number)
	local data = EconomyService.data(player)
	if not data then
		return
	end
	refreshDailyQuests(data)
	local count = data.questCounts[kind] or 0
	-- Le combo garde le meilleur enchaînement, les autres s'additionnent
	data.questCounts[kind] = if kind == "combo" then math.max(count, value) else count + value
end

-- Verse les quêtes terminées et renvoie la première qui reste à faire
local function dailyQuestState(player: Player, data)
	refreshDailyQuests(data)
	local settings = Config.DailyQuests
	local picked = Regles.dailyPick(data.questDay, #settings.pool, settings.count)
	local current = nil
	for number, index in picked do
		local quest = settings.pool[index]
		local progress = math.min(data.questCounts[quest.type] or 0, quest.target)
		local reward = Config.incomeReward(data, quest.incomeMinutes, quest.minimum)
		if not data.questPaid[quest.type] and progress >= quest.target then
			data.questPaid[quest.type] = true
			EconomyService.grant(player, reward, "TimedReward", "DailyQuest_" .. quest.type)
			EconomyService.notify(player, "msg_dailyquest_done", { Format.number(reward) }, "reward")
			local allDone = true
			for _, other in picked do
				allDone = allDone and data.questPaid[settings.pool[other].type] == true
			end
			if allDone then
				EconomyService.addBoost(player, settings.allDoneBoostSeconds)
				EconomyService.notify(player, "msg_dailyquest_all", { Config.Boost.multiplier, Format.time(settings.allDoneBoostSeconds) }, "reward")
			end
		end
		if not current and not data.questPaid[quest.type] then
			current = {
				number = number,
				total = #picked,
				type = quest.type,
				progress = progress,
				target = quest.target,
				reward = reward,
			}
		end
	end
	return current
end

------------------------------------------------------------------------------
-- Gains hors ligne
------------------------------------------------------------------------------
local function payOffline(player: Player, data)
	local settings = Config.Offline
	local lastSeen = data.lastSeen
	if RunService:IsStudio() and Config.Studio.offlineSeconds > 0 then
		lastSeen = os.time() - Config.Studio.offlineSeconds
	end
	data.lastSeen = os.time()
	local minutes = Regles.offlineMinutes(lastSeen, os.time(), settings.minMinutes, settings.maxHours, settings.incomeMinutesPerHour)
	local cash = if minutes > 0 then Config.incomeReward(data, minutes, 0) else 0
	if cash > 0 then
		offlineGains[player] = cash
		EconomyService.grant(player, cash, "TimedReward", "Offline")
	end
end

------------------------------------------------------------------------------
function RewardService.setupPlayer(player: Player, data)
	sessionStart[player] = os.time()
	claimedGifts[player] = {}
	-- Nouveau joueur : le jour d'arrivée compte comme déjà passé, la récompense quotidienne commence le jour 2
	if data.lastDaily == 0 then
		data.lastDaily = today()
	end
	payOffline(player, data)
end

function RewardService.init()
	-- Dernière visite, tenue à jour pendant la partie (seulement pour les joueurs déjà accueillis)
	task.spawn(function()
		while true do
			task.wait(Config.Offline.refreshSeconds)
			for player in sessionStart do
				local data = EconomyService.data(player)
				if data then
					data.lastSeen = os.time()
				end
			end
		end
	end)
	EconomyService.registerAction("claimGift", claimGift)
	EconomyService.registerAction("claimDaily", claimDaily)
	EconomyService.registerAction("code", redeemCode)
	EconomyService.onProgress(addProgress)
	-- Une minute de jeu de plus pour la quête « play »
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in Players:GetPlayers() do
				addProgress(player, "play", 1)
				EconomyService.pushState(player)
			end
		end
	end)


	EconomyService.registerStateExtra(function(player, data, state)
		checkQuest(player, data)
		local quest = Config.Quests[data.questIndex]
		if quest then
			state.quest = {
				number = data.questIndex,
				total = #Config.Quests,
				progress = math.min(questProgress(quest, data), quest.target),
				target = quest.target,
				reward = quest.reward,
				speedSeconds = quest.speedSeconds,
				type = quest.type,
				key = quest.key,
			}
		end

		state.dailyQuest = dailyQuestState(player, data)
		state.offlineGain = offlineGains[player]

		local gifts = {}
		for i in Config.Gifts do
			gifts[i] = claimedGifts[player] and claimedGifts[player][i] == true
		end
		state.giftsClaimed = gifts
		state.sessionElapsed = os.time() - (sessionStart[player] or os.time())

		local claimable = data.lastDaily < today()
		local streak, grace, saved = data.dailyStreak, data.dailyGrace, false
		if claimable then
			streak, grace, saved = nextStreak(data)
		end
		state.daily = {
			claimable = claimable,
			streak = streak,
			reward = claimable and dailyReward(data, streak) or 0,
			bonus = claimable and milestoneReward(data, streak) or 0,
			nextBonusDay = Regles.nextMilestone(streak, Config.Daily.milestones, Config.Daily.maxStreak) or 0,
			grace = grace,
			saved = saved,
		}
	end)

	Players.PlayerRemoving:Connect(function(player)
		sessionStart[player] = nil
		claimedGifts[player] = nil
		offlineGains[player] = nil
	end)
end

return RewardService
