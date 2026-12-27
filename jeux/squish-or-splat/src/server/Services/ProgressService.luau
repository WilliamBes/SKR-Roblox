-- L'argent qui rentre, les améliorations, le rebirth, l'absence, la récompense du jour, l'essai gratuit et les réglages.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Quotidien = require(ReplicatedStorage.Shared.Quotidien)
local BonusService = require(script.Parent.BonusService)
local MissionService = require(script.Parent.MissionService)
local PressService = require(script.Parent.PressService)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)
local StatsService = require(script.Parent.StatsService)
local TutorialService = require(script.Parent.TutorialService)

local ProgressService = {}

local offers: { [Player]: number } = {} -- gains de l'absence, à montrer une fois

local function income(player: Player, data: any): number
	return Economie.income(Config, data, BonusService.get(player))
end

-- bought : rebirth acheté, sans tickets
function ProgressService.rebirth(player: Player, data: any, bought: boolean?)
	Economie.rebirth(Config, data)
	PressService.restart(player, data)
	if not bought then
		data.capsules.tickets += Config.Capsules.rebirth
	end
	StatsService.event(player, "Rebirth", data.rebirths)
	Session.broadcast("rebirth", player.UserId, player.DisplayName, data.rebirths)
	Session.changed(player)
end

local function leaderstats(player: Player, data: any)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Value = data.rebirths
	rebirths.Parent = folder
	local toys = Instance.new("IntValue")
	toys.Name = "Toys"
	toys.Value = Collection.count(Config, data)
	toys.Parent = folder
	folder.Parent = player
end

function ProgressService.init()
	Session.onJoin(function(player, data)
		leaderstats(player, data)
		-- Les passes arrivent un instant après : l'absence est comptée sans eux si Roblox tarde
		task.delay(2, function()
			local seconds = if data.lastAway then data.lastAway else 0
			data.lastAway = nil
			local amount = Economie.offline(Config, data, BonusService.get(player), seconds)
			if amount >= 1 and player.Parent then
				offers[player] = amount
				data.money += amount
				Session.send(player, "away", amount, math.min(seconds, Config.Offline.max))
				Session.changed(player)
			end
		end)
		data.lastAway = if data.lastSeen > 0 then os.time() - data.lastSeen else 0
	end)
	Session.onLeave(function(player)
		offers[player] = nil
	end)

	Session.onTick(0.5, function(dt)
		for player, data in Session.all() do
			local gain = income(player, data)
			if gain > 0 then
				data.money += gain * dt
				Session.changed(player)
			end
			if data.trial > 0 then
				data.trial = math.max(0, data.trial - dt)
				if data.trial == 0 then
					Session.send(player, "trialEnd")
				end
				Session.changed(player)
			end
		end
	end)
	Session.onTick(2, function()
		for _, player in Players:GetPlayers() do
			local data = Session.data(player)
			local stats = player:FindFirstChild("leaderstats") :: any
			if data and stats then
				stats.Rebirths.Value = data.rebirths
				stats.Toys.Value = Collection.count(Config, data)
			end
		end
	end)

	Session.onAction("upgrade", function(player, data, key)
		if type(key) ~= "string" or not Config.Upgrades[key] then
			return
		end
		-- L'étagère s'améliore depuis son bouton au sol
		local slot = StandService.slot(player)
		if key == "shelf" and not (slot and Session.near(player, Carte.upgrade(slot).Position, Config.Pads.upgradeReach)) then
			return
		end
		local price = Economie.cost(Config, data, key)
		if price and Economie.buy(Config, data, key) then
			StatsService.spend(player, price, data.money, key)
			Session.send(player, "bought", key)
			StandService.refresh(player)
			MissionService.progress(player, data, "upgrade", 1)
			TutorialService.advance(player, data, "upgrade")
			Session.changed(player)
		end
	end)
	Session.onAction("rebirth", function(player, data)
		local cost = Economie.rebirthCost(Config, data.rebirths)
		if data.money >= cost then
			ProgressService.rebirth(player, data)
		end
	end)
	Session.onAction("daily", function(player, data)
		local slot, amount = Quotidien.claim(Config, data, os.time(), income(player, data))
		if slot then
			data.capsules.tickets += Config.Capsules.daily
			Session.send(player, "daily", slot, amount, Config.Daily[slot].block)
			Session.changed(player)
		end
	end)
	Session.onAction("trial", function(player, data)
		if data.trialUsed or BonusService.owns(player, "auto") then
			return
		end
		data.trialUsed = true
		data.trial = Config.Trial.seconds
		StatsService.event(player, "AutoTrial")
		TutorialService.advance(player, data, "trial")
		Session.changed(player)
	end)
	-- La visite de la boutique se passe d'un geste
	Session.onAction("skipTutorial", function(player, data)
		if data.tutorial >= 6 then
			data.tutorial = 0
			Session.changed(player)
		end
	end)
	Session.onAction("setting", function(player, data, key, value)
		if key == "language" then
			for _, language in Config.Languages do
				if language[1] == value then
					data.settings.language = value
				end
			end
		elseif type(value) == "boolean" and type(Config.Settings[key]) == "boolean" then
			data.settings[key] = value
		elseif type(value) == "number" and value == value and type(Config.Settings[key]) == "number" then
			data.settings[key] = math.clamp(value, 0, 1)
		end
		Session.changed(player)
	end)
	Session.onState(function(player, data, state)
		state.income = income(player, data)
		state.slots = Economie.slots(Config, data, BonusService.get(player))
		state.dailyReady = Quotidien.available(data, os.time())
		state.now = os.time()
	end)
end

return ProgressService
