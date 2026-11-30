-- Statistiques envoyées au Creator Dashboard (AnalyticsService) : tutoriel, économie, événements.
-- Rien n'est enregistré depuis Studio : les graphiques se remplissent dans le jeu publié, après environ 24 h.
-- Ne dépend d'aucun autre service, pour pouvoir être appelé de partout.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local StatsService = {}

-- Revenus de jeu (météores, raffinerie) en attente : trop fréquents pour être envoyés un par un
local pending: { [Player]: { amount: number, balance: number } } = {}

-- L'argent illimité du mode test vaut math.huge : à ne pas envoyer
local function finite(n: number): boolean
	return n == n and n < math.huge and n > -math.huge
end

local function send(label: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn("[Stats] " .. label .. " : " .. tostring(err))
	end
end

local function economy(player: Player, flow: Enum.AnalyticsEconomyFlowType, amount: number, balance: number, kind: string, sku: string?)
	if amount <= 0 or not finite(amount) or not finite(balance) then
		return
	end
	send("economie", function()
		AnalyticsService:LogEconomyEvent(player, flow, Config.Analytics.currency, amount, balance, kind, sku)
	end)
end

function StatsService.flush(player: Player)
	local entry = pending[player]
	if entry then
		pending[player] = nil
		economy(player, Enum.AnalyticsEconomyFlowType.Source, entry.amount, entry.balance, Enum.AnalyticsEconomyTransactionType.Gameplay.Name)
	end
end

-- Revenu fréquent : cumulé puis envoyé toutes les Config.Analytics.flushSeconds
function StatsService.income(player: Player, amount: number, balance: number)
	local entry = pending[player]
	if not entry then
		entry = { amount = 0, balance = 0 }
		pending[player] = entry
	end
	entry.amount += amount
	entry.balance = balance
end

-- Gain ponctuel (cadeau, objectif, achat Robux…). balance = argent après le gain.
function StatsService.source(player: Player, amount: number, balance: number, kind: string, sku: string?)
	StatsService.flush(player)
	economy(player, Enum.AnalyticsEconomyFlowType.Source, amount, balance, kind, sku)
end

-- Dépense. balance = argent après la dépense.
function StatsService.sink(player: Player, amount: number, balance: number, kind: string, sku: string?)
	StatsService.flush(player)
	economy(player, Enum.AnalyticsEconomyFlowType.Sink, amount, balance, kind, sku)
end

-- Entonnoir du tutoriel : étape 1 = arrivée, puis une étape par objectif réussi
function StatsService.onboarding(player: Player, step: number, name: string)
	send("tutoriel", function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

-- Événement libre, avec jusqu'à 3 précisions (textes)
function StatsService.event(player: Player, name: string, value: number?, field1: string?, field2: string?)
	local fields = {}
	if field1 then
		fields[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = field1
	end
	if field2 then
		fields[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = field2
	end
	send(name, function()
		AnalyticsService:LogCustomEvent(player, name, value or 1, fields)
	end)
end

function StatsService.init()
	Players.PlayerRemoving:Connect(StatsService.flush)
	task.spawn(function()
		while true do
			task.wait(Config.Analytics.flushSeconds)
			for player in pending do
				StatsService.flush(player)
			end
		end
	end)
end

return StatsService
