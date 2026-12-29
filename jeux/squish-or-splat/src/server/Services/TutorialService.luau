-- Étapes du tutoriel, suivies par le serveur. 0 : terminé. Le client montre où appuyer (client/Tutoriel).
-- Dans l'ordre : 1 presser un bloc, 5 presser encore (gagné d'avance), 2 garder le jouet ou risquer encore,
-- 3 améliorer la presse, 4 choisir un 2e bloc,
-- 6 jouer librement jusqu'aux tirages gratuits, 9 ouvrir une capsule, 10 jouer librement jusqu'à la visite de la boutique,
-- 7 ouvrir la boutique, 8 prendre l'essai gratuit. Les étapes 3, 9, 10, 7 et 8 s'abandonnent toutes seules si le joueur les ignore.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local TutorialService = {}

local STEPS = { "press", "keep", "upgrade", "press", "again", "wait", "shop", "trial", "roll", "wait" }
local ORDER = { 1, 5, 2, 3, 4, 6, 9, 10, 7, 8 } -- dans l'ordre où le joueur les voit

local since: { [Player]: number } = {} -- depuis quand le joueur est à cette étape, en secondes de jeu

local function rank(step: number): number
	return table.find(ORDER, step) or #ORDER + 1
end

local function go(player: Player, data: any, step: number)
	data.tutorial = step
	since[player] = data.playtime
	StatsService.funnel(player, rank(step), if step == 0 then "done" else rank(step) .. "_" .. STEPS[step])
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
	go(player, data, ORDER[rank(step) + 1] or 0)
end

-- La 2e pression du premier jouet réussit toujours
function TutorialService.freePress(data: any): boolean
	return data.tutorial == 5
end

-- Aucun bloc géant sur la place ni sur le point de tomber : la visite de la boutique ne le cache pas
local function calm(): boolean
	local left = (workspace:GetAttribute("GiantAt") or 0) - workspace:GetServerTimeNow()
	return (workspace:GetAttribute("GiantHp") or 0) == 0 and left > Config.Trial.calm
end

-- Le guide reprend depuis le début (remise à zéro)
function TutorialService.restart(player: Player, data: any)
	go(player, data, ORDER[1])
end

function TutorialService.init()
	Session.onJoin(function(player, data)
		-- Reprise au milieu d'un jouet : ces étapes supposent un jouet sous la presse
		if data.tutorial == 2 or data.tutorial == 5 then
			data.tutorial = 1
		end
		if data.tutorial > 0 then
			StatsService.funnel(player, rank(data.tutorial), rank(data.tutorial) .. "_" .. STEPS[data.tutorial])
		end
		since[player] = data.playtime
	end)
	Session.onLeave(function(player)
		since[player] = nil
	end)
	Session.onTick(1, function(dt)
		for player, data in Session.all() do
			data.playtime += dt
			local step = data.tutorial
			local waited = data.playtime - (since[player] or 0)
			local ignored = waited >= Config.Tutorial.giveUp
			if step == 3 and waited >= Config.Tutorial.upgrade then
				-- Compté à part : dans l'entonnoir, ce joueur a l'air d'avoir amélioré sa presse
				StatsService.event(player, "UpgradeSkipped")
				go(player, data, 4)
			elseif step == 6 and data.playtime >= Config.Tutorial.roll then
				go(player, data, if data.capsules.tickets > 0 then 9 else 10)
			elseif step == 9 and ignored then
				go(player, data, 10)
			elseif step == 10 and data.playtime >= Config.Trial.after and calm() then
				go(player, data, 7)
			elseif (step == 7 or step == 8) and ignored then
				go(player, data, 0)
			end
		end
	end)
	Session.onAction("shopOpened", function(player, data)
		TutorialService.advance(player, data, "shop")
	end)
end

return TutorialService
