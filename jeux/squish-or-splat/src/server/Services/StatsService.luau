-- Statistiques du tableau de bord Roblox : entonnoir du tutoriel, argent et événements.
local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local StatsService = {}

local function send(fn: () -> ())
	if not RunService:IsStudio() then
		task.spawn(pcall, fn)
	end
end

function StatsService.funnel(player: Player, step: number, name: string)
	send(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

function StatsService.spend(player: Player, amount: number, balance: number, item: string)
	send(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Sink, "Cash", amount, balance, Enum.AnalyticsEconomyTransactionType.Gameplay.Name, item)
	end)
end

function StatsService.event(player: Player, name: string, value: number?)
	send(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1)
	end)
end

return StatsService
