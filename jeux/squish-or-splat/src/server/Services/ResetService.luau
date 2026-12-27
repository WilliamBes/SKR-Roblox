-- Remise à zéro complète, demandée deux fois à l'écran (client/Reglages) avant d'arriver ici.
-- Ce qui reste est décrit dans shared/Donnees.reset.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Donnees = require(ReplicatedStorage.Shared.Donnees)
local CapsuleService = require(script.Parent.CapsuleService)
local DuelService = require(script.Parent.DuelService)
local MissionService = require(script.Parent.MissionService)
local PressService = require(script.Parent.PressService)
local RankingService = require(script.Parent.RankingService)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)
local StatsService = require(script.Parent.StatsService)
local TradeService = require(script.Parent.TradeService)
local TutorialService = require(script.Parent.TutorialService)

local ResetService = {}

local last: { [Player]: number } = {}

function ResetService.init()
	Session.onLeave(function(player)
		last[player] = nil
	end)
	Session.onAction("reset", function(player, data, sure)
		if sure ~= true or os.clock() - (last[player] or -math.huge) < Config.ResetCooldown then
			return
		end
		last[player] = os.clock()
		StatsService.event(player, "Reset", data.rebirths)
		-- D'abord fermer ce qui se sert encore de l'ancienne partie
		DuelService.stop(player)
		TradeService.stop(player)
		PressService.stopAuto(player)
		Donnees.reset(Config, data)
		MissionService.prepare(player, data)
		TutorialService.restart(player, data)
		CapsuleService.fit(player, data)
		RankingService.forget(player)
		PressService.restart(player, data)
		StandService.home(player)
		Session.notify(player, "reset_done", nil, "good")
		Session.saveNow(player)
	end)
end

return ResetService
