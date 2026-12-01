-- Expéditions de familiers : un familier part pour une durée choisie, même hors ligne, et rapporte de l'argent.
-- Pendant son voyage il quitte l'équipe (voir Regles.availablePets). Chaque départ est une entrée dans
-- data.expeditions : { pet = clé du familier, mission = clé de mission, endsAt = os.time() de retour }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local EconomyService = require(script.Parent.EconomyService)
local PetService = require(script.Parent.PetService)
local StatsService = require(script.Parent.StatsService)

local ExpeditionService = {}

local random = Random.new()

local function slotCount(data): number
	return Regles.expeditionSlots(data.rebirths, Config.Expedition.slotRebirths)
end

-- Envoie un familier (clé) en mission (clé). Les deux viennent du client : tout est revérifié.
local function send(player: Player, petKey: any, missionKey: any)
	local data = EconomyService.data(player)
	local mission = typeof(missionKey) == "string" and Config.expeditionMission(missionKey)
	if not data or not mission or typeof(petKey) ~= "string" or not Config.Pets[petKey] then
		return
	end
	if #data.expeditions >= slotCount(data) then
		return
	end
	if (Regles.availablePets(data.pets, data.expeditions)[petKey] or 0) < 1 then
		return
	end
	table.insert(data.expeditions, { pet = petKey, mission = mission.key, endsAt = os.time() + mission.minutes * 60 })
	StatsService.event(player, "ExpeditionSent", mission.minutes, petKey, mission.key)
	PetService.refresh(player)
end

-- Récupère l'argent d'une expédition terminée (numéro de la place)
local function claim(player: Player, index: any)
	local data = EconomyService.data(player)
	local trip = data and typeof(index) == "number" and data.expeditions[index]
	if not data or not trip or os.time() < trip.endsAt then
		return
	end
	-- Retirée avant de payer : un double appui ne paie pas deux fois
	table.remove(data.expeditions, index)
	local cash = Config.expeditionReward(data, trip.pet, trip.mission)
	EconomyService.grant(player, cash, "TimedReward", "Expedition_" .. trip.mission)
	StatsService.event(player, "ExpeditionClaimed", cash, trip.pet, trip.mission)
	EconomyService.notify(player, "exp_returned", { Format.number(cash) }, "reward")
	local mission = Config.expeditionMission(trip.mission)
	if mission and mission.egg and random:NextNumber() < mission.egg then
		EconomyService.notify(player, "exp_egg", nil, "reward")
		StatsService.event(player, "ExpeditionEgg", 1, trip.pet, trip.mission)
		PetService.giveEgg(player, data, Config.bestEgg(data.rebirths))
	end
	PetService.refresh(player)
end

-- Rappelle un familier avant la fin : il revient les mains vides
local function recall(player: Player, index: any)
	local data = EconomyService.data(player)
	local trip = data and typeof(index) == "number" and data.expeditions[index]
	if not data or not trip or os.time() >= trip.endsAt then
		return
	end
	table.remove(data.expeditions, index)
	PetService.refresh(player)
end

function ExpeditionService.init()
	EconomyService.registerAction("sendExpedition", send)
	EconomyService.registerAction("claimExpedition", claim)
	EconomyService.registerAction("recallExpedition", recall)
	EconomyService.registerStateExtra(function(_player, data, state)
		local now = os.time()
		local trips = {}
		for _, trip in data.expeditions do
			table.insert(trips, {
				pet = trip.pet,
				mission = trip.mission,
				remaining = math.max(0, trip.endsAt - now),
				reward = Config.expeditionReward(data, trip.pet, trip.mission),
			})
		end
		state.expedition = { slots = slotCount(data), trips = trips }
	end)
end

return ExpeditionService
