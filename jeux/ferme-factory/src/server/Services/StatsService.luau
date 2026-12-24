-- Statistiques envoyées au Creator Dashboard (AnalyticsService) : tutoriel, argent du jeu gagné et dépensé, évènements.
-- Rien n'est enregistré depuis Studio : les graphiques se remplissent dans le jeu publié, après environ 24 h.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Comptes = require(ReplicatedStorage.Shared.Comptes)
local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)

local StatsService = {}

local KIND = Enum.AnalyticsEconomyTransactionType
local FLOW = Enum.AnalyticsEconomyFlowType

local books: { [Player]: Comptes.Livre } = {} -- mouvements en attente d'envoi

local function send(label: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn(`[Stats] {label} : {err}`)
	end
end

local function note(player: Player, data: any, before: number, kind: Enum.AnalyticsEconomyTransactionType, sku: string)
	-- L'argent sans limite et le mode test fausseraient les graphiques
	if not Session.saved(player) then
		return
	end
	local book = books[player]
	if not book then
		book = {}
		books[player] = book
	end
	Comptes.noter(book, kind.Name, sku, data.money - before, data.money)
end

-- Mouvements d'argent. before = argent du joueur juste avant ; sku = l'article (voir Comptes.articles).
-- Les ventes
function StatsService.sale(player: Player, data: any, before: number, sku: string)
	note(player, data, before, KIND.Gameplay, sku)
end

function StatsService.shop(player: Player, data: any, before: number, sku: string)
	note(player, data, before, KIND.Shop, sku)
end

function StatsService.reward(player: Player, data: any, before: number, sku: string)
	note(player, data, before, KIND.TimedReward, sku)
end

-- Entonnoir du tutoriel : étape 1 = arrivée, puis une étape par objectif réussi
function StatsService.onboarding(player: Player, step: number, name: string)
	send("tutoriel", function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

-- Évènement libre : un nombre, et une précision qui le découpe dans les graphiques
function StatsService.event(player: Player, name: string, value: number, detail: string?)
	if not Session.saved(player) then
		return
	end
	send(name, function()
		local fields = if detail then { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = detail } else nil
		AnalyticsService:LogCustomEvent(player, name, value, fields)
	end)
end

local function flush(player: Player)
	local book = books[player]
	books[player] = nil
	for _, line in book or {} do
		send("argent", function()
			local flow = if line.amount > 0 then FLOW.Source else FLOW.Sink
			AnalyticsService:LogEconomyEvent(player, flow, Config.Analytics.currency, math.abs(line.amount), line.balance, line.kind, line.sku)
		end)
	end
end

function StatsService.init()
	Session.onLeave(flush)
	Session.onTick(Config.Analytics.every, function()
		for player in Session.all() do
			flush(player)
		end
	end)
end

return StatsService
