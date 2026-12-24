-- Le retour du joueur : sa ferme rattrape le travail de ses employés pendant son absence (voir HorsLigne), et son
-- écran reçoit le résumé jusqu'à ce qu'il l'ait lu (voir client/FenetreAbsence).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HorsLigne = require(ReplicatedStorage.Shared.HorsLigne)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local AbsenceService = {}

local random = Random.new()
local summaries: { [Player]: any } = {}

local function chance(): number
	return random:NextNumber()
end

function AbsenceService.init()
	Session.onJoin(function(player, data)
		-- Ce que les porteurs et le livreur avaient en route revient d'abord à sa place
		Transport.recover(data)
		if data.lastSeen <= 0 then
			return
		end
		local before = data.money
		local result = HorsLigne.run(Config, data, os.time() - data.lastSeen, chance)
		StatsService.shop(player, data, before, "Water") -- la seule dépense de ses employés pendant l'absence
		if next(result.produced) then
			result.id = os.time()
			summaries[player] = result
		end
	end)
	Session.onState(function(player, _data, state)
		state.away = summaries[player]
	end)
	Session.onAction("awaySeen", function(player)
		if summaries[player] then
			summaries[player] = nil
			Session.changed(player)
		end
	end)
	Session.onLeave(function(player)
		summaries[player] = nil
	end)
	Session.onReset(function(player)
		summaries[player] = nil
	end)
end

return AbsenceService
