-- Étapes du tutoriel, suivies par le serveur. 0 : terminé. Le client montre où appuyer (client/Tutoriel).
-- 1 presser un bloc, 2 garder le jouet, 3 améliorer la presse, 4 choisir un 2e bloc, 5 presser encore,
-- 6 jouer librement jusqu'à la visite de la boutique, 7 ouvrir la boutique, 8 prendre l'essai gratuit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local TutorialService = {}

local STEPS = { "press", "keep", "upgrade", "press", "again", "wait", "shop", "trial" }

local function go(player: Player, data: any, step: number)
	data.tutorial = step
	StatsService.funnel(player, if step == 0 then #STEPS + 1 else step, if step == 0 then "done" else step .. "_" .. STEPS[step])
	if step == 3 then
		-- De quoi acheter la première amélioration, quoi qu'il arrive
		data.money = math.max(data.money, Config.Upgrades.power.cost)
	end
	Session.changed(player)
end

-- Le joueur vient de faire action : avance si c'est ce que l'étape attend
function TutorialService.advance(player: Player, data: any, action: string)
	local step = data.tutorial
	if step == 0 or STEPS[step] ~= action then
		return
	end
	go(player, data, if step == #STEPS then 0 else step + 1)
end

-- La 2e pression du tutoriel réussit toujours
function TutorialService.freePress(data: any): boolean
	return data.tutorial == 5
end

function TutorialService.init()
	Session.onJoin(function(player, data)
		-- Reprise au milieu d'un jouet : ces étapes supposent un jouet sous la presse
		if data.tutorial == 2 then
			data.tutorial = 1
		elseif data.tutorial == 5 then
			data.tutorial = 4
		end
		if data.tutorial > 0 then
			StatsService.funnel(player, data.tutorial, data.tutorial .. "_" .. STEPS[data.tutorial])
		end
	end)
	Session.onTick(1, function(dt)
		for player, data in Session.all() do
			data.playtime += dt
			if data.tutorial == 6 and data.playtime >= Config.Trial.after then
				go(player, data, 7)
			end
		end
	end)
	Session.onAction("shopOpened", function(player, data)
		TutorialService.advance(player, data, "shop")
	end)
end

return TutorialService
