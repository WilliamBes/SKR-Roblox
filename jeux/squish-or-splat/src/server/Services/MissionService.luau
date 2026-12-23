-- Les missions courtes, les récompenses de famille, les cadeaux de temps joué et le jouet du jour à trouver. Règles dans shared/Missions et shared/Quotidien.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Presse = require(ReplicatedStorage.Shared.Presse)
local Quotidien = require(ReplicatedStorage.Shared.Quotidien)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local MissionService = {}

local random = Random.new()
local function rng(): number
	return random:NextNumber()
end

local function refresh(data: any)
	Quotidien.refresh(Config, data, os.time(), Presse.families(Config, data))
end

-- Le joueur vient de faire quelque chose qui peut compter (voir Missions.progress)
function MissionService.progress(player: Player, data: any, kind: string, amount: number, rarity: number?)
	if Missions.progress(Config, data, kind, amount, rarity) then
		Session.send(player, "missionDone")
	end
end

-- Un jouet gagné à la presse vient d'être gardé. Jamais appelé pour un jouet acheté.
function MissionService.kept(player: Player, data: any, toy: any)
	if toy.flat then
		return
	end
	MissionService.progress(player, data, "keep", 1, toy.r)
	refresh(data)
	if Quotidien.hunt(Config, data, toy.f, toy.r) then
		Session.notify(player, "hunt_found", { Config.Hunt.tickets }, "good")
		StatsService.event(player, "HuntFound")
	end
end

function MissionService.init()
	Session.onJoin(function(_, data)
		Missions.fill(Config, data, rng)
		refresh(data)
	end)
	Session.onTick(1, function(dt)
		for _, data in Session.all() do
			refresh(data)
			data.today.seconds += dt
		end
	end)
	Session.onAction("mission", function(player, data, index)
		local tickets = Missions.claim(Config, data, index, rng)
		if tickets then
			Session.notify(player, "msg_ticket", { tickets }, "good")
			StatsService.event(player, "MissionClaimed", data.missions.done)
			Session.changed(player)
		end
	end)
	Session.onAction("familySet", function(player, data, family)
		local reward = Collection.claim(Config, data, family)
		if reward then
			Session.send(player, "familySet", family, reward)
			StatsService.event(player, "FamilySet", family)
			Session.changed(player)
		end
	end)
	Session.onAction("gift", function(player, data)
		refresh(data)
		local gift = Quotidien.takeGift(Config, data)
		if gift then
			Session.send(player, "gift", gift)
			StatsService.event(player, "PlaytimeGift", data.today.gifts)
			Session.changed(player)
		end
	end)
end

return MissionService
