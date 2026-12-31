-- Les missions courtes, les missions d'étagère, les récompenses de famille, les cadeaux de temps joué, le jouet du jour à trouver et le changement
-- du jouet de la semaine. Règles dans shared/Missions, shared/Etagere, shared/Quotidien et shared/Semaine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Etagere = require(ReplicatedStorage.Shared.Etagere)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Missions = require(ReplicatedStorage.Shared.Missions)
local Presse = require(ReplicatedStorage.Shared.Presse)
local Quotidien = require(ReplicatedStorage.Shared.Quotidien)
local Semaine = require(ReplicatedStorage.Shared.Semaine)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)
local StatsService = require(script.Parent.StatsService)

local MissionService = {}

local random = Random.new()
local function rng(): number
	return random:NextNumber()
end

local function refresh(data: any)
	Quotidien.refresh(Config, data, os.time(), Presse.families(Config, data))
end

-- Nouvelle semaine, nouveau jouet : le joueur l'apprend, sauf pendant le tutoriel
local function refreshWeek(player: Player, data: any)
	if Semaine.refresh(Config, data, os.time()) then
		if data.tutorial == 0 then
			Session.notify(player, "week_new", { Jouets.name(Semaine.toy(Config, data.weekly.week), Config.Weekly.rarity) }, "good")
		end
		Session.changed(player)
	end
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

-- Missions, jouet du jour et jouet de la semaine d'un joueur qui arrive ou qui repart de zéro
function MissionService.prepare(player: Player, data: any)
	Missions.fill(Config, data, rng)
	refresh(data)
	refreshWeek(player, data)
end

function MissionService.init()
	Session.onJoin(MissionService.prepare)
	Session.onTick(1, function(dt)
		for player, data in Session.all() do
			refresh(data)
			refreshWeek(player, data)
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
	-- Une place d'étagère de plus, pour toujours : sa porte s'ouvre tout de suite
	Session.onAction("shelfMission", function(player, data)
		if Etagere.claim(Config, data) then
			Session.notify(player, "shelf_claimed", nil, "good")
			StatsService.event(player, "ShelfMission", data.shelfMissions)
			StandService.refresh(player)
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
	-- Jouets regardés dans la collection : leur point rouge ne revient plus
	Session.onAction("viewed", function(_, data, keys)
		if type(keys) ~= "table" then
			return
		end
		for _, key in keys do
			if type(key) == "string" and data.fresh[key] then
				data.fresh[key] = nil
			end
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
