-- Statistiques envoyées au Creator Dashboard (AnalyticsService).
-- Rien n'est enregistré depuis Studio : les graphiques se remplissent dans le jeu publié, après
-- environ 24 h.
local AnalyticsService = game:GetService("AnalyticsService")

local StatsService = {}

-- Entonnoir du tutoriel : étape 1 = arrivée, puis une étape par objectif réussi
function StatsService.onboarding(player: Player, step: number, name: string)
	local ok, err = pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
	if not ok then
		warn("[Stats] tutoriel : " .. tostring(err))
	end
end

return StatsService
