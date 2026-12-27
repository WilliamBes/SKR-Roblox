-- Échange de crêpes entre deux joueurs proches. Les règles sont dans shared/Echange.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Echange = require(ReplicatedStorage.Shared.Echange)
local BonusService = require(script.Parent.BonusService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

local TradeService = {}

type Deal = { players: { a: Player, b: Player }, trade: Echange.Trade, token: number, closing: boolean }
local deals: { [Player]: Deal } = {}
local asks: { [Player]: { to: Player, time: number } } = {} -- demandes envoyées

local function side(deal: Deal, player: Player): string
	return if deal.players.a == player then "a" else "b"
end

local function show(deal: Deal)
	for _, player in deal.players :: any do
		local mine = side(deal, player)
		local other = if mine == "a" then "b" else "a"
		Session.send(player, "trade", {
			with = (deal.players :: any)[other].DisplayName,
			mine = (deal.trade :: any)[mine],
			theirs = (deal.trade :: any)[other],
			closing = deal.closing,
		})
	end
end

local function close(deal: Deal, key: string, tone: string?)
	deal.token += 1
	for _, player in deal.players :: any do
		if deals[player] == deal then
			deals[player] = nil
			if player.Parent then
				Session.send(player, "trade", nil)
				Session.notify(player, key, nil, tone)
			end
		end
	end
end

local function close2(a: Player, b: Player): boolean
	local position = Session.position(b)
	return position ~= nil and Session.near(a, position, Config.Trade.reach)
end

local function allowed(a: Player, b: Player): boolean
	return BonusService.get(a).trading and BonusService.get(b).trading
end

local function start(a: Player, b: Player)
	local deal: Deal = { players = { a = a, b = b }, trade = Echange.new(), token = 0, closing = false }
	deals[a], deals[b] = deal, deal
	asks[a], asks[b] = nil, nil
	show(deal)
end

local function finish(deal: Deal)
	deal.closing = true
	deal.token += 1
	local token = deal.token
	show(deal)
	task.wait(Config.Trade.countdown)
	if deal.token ~= token then
		return
	end
	local a, b = deal.players.a, deal.players.b
	local dataA, dataB = Session.data(a), Session.data(b)
	if dataA and dataB and allowed(a, b) and Echange.apply(Config, deal.trade, dataA, dataB) then
		dataA.stats.trades += 1
		dataB.stats.trades += 1
		StatsService.event(a, "Trade")
		Session.changed(a)
		Session.changed(b)
		close(deal, "trade_done", "good")
		-- Les deux sauvegardes ensemble : un départ juste après ne doit pas dédoubler une crêpe
		task.spawn(Session.saveNow, a)
		task.spawn(Session.saveNow, b)
	else
		close(deal, "trade_cancelled", "bad")
	end
end

-- Annule l'échange en cours du joueur, s'il y en a un
function TradeService.stop(player: Player)
	asks[player] = nil
	if deals[player] then
		close(deals[player], "trade_cancelled", "bad")
	end
end

function TradeService.init()
	Session.onAction("tradeAsk", function(player, _, id)
		local other = type(id) == "number" and Players:GetPlayerByUserId(id)
		if not other or other == player or not Session.data(other) or deals[player] then
			return
		end
		if not allowed(player, other) then
			Session.notify(player, "trade_unavailable", nil, "bad")
			return
		elseif deals[other] then
			Session.notify(player, "trade_busy", { other.DisplayName }, "bad")
			return
		elseif not close2(player, other) then
			Session.notify(player, "trade_far", { other.DisplayName }, "bad")
			return
		end
		local ask = asks[other]
		if ask and ask.to == player and os.clock() - ask.time < Config.Trade.askTimeout then
			start(other, player)
			return
		end
		local last = asks[player]
		if last and last.to == other and os.clock() - last.time < 3 then
			return
		end
		asks[player] = { to = other, time = os.clock() }
		Session.send(other, "tradeAsk", player.UserId, player.DisplayName)
		Session.notify(player, "trade_sent", { other.DisplayName })
	end)
	Session.onAction("tradeAnswer", function(player, _, id, yes)
		local other = type(id) == "number" and Players:GetPlayerByUserId(id)
		local ask = other and asks[other]
		if not other or not ask or ask.to ~= player then
			return
		end
		asks[other] = nil
		if yes == true and not deals[player] and not deals[other] and os.clock() - ask.time < Config.Trade.askTimeout and allowed(player, other) then
			start(other, player)
		elseif yes ~= true then
			Session.notify(other, "trade_refused", { player.DisplayName }, "bad")
		end
	end)
	Session.onAction("tradeSet", function(player, data, key, count)
		local deal = deals[player]
		if deal and Echange.set(Config, deal.trade, side(deal, player), data, key, count) then
			deal.token += 1
			deal.closing = false
			show(deal)
		end
	end)
	Session.onAction("tradeReady", function(player)
		local deal = deals[player]
		if not deal then
			return
		end
		local who = side(deal, player)
		if deal.trade.a.ready and deal.trade.b.ready then
			if Echange.confirm(deal.trade, who) then
				if Echange.done(deal.trade) then
					finish(deal)
				else
					show(deal)
				end
			end
		elseif Echange.ready(deal.trade, who) then
			show(deal)
		end
	end)
	Session.onAction("tradeCancel", function(player)
		local deal = deals[player]
		if deal then
			close(deal, "trade_cancelled", "bad")
		end
	end)
	Session.onLeave(function(player)
		TradeService.stop(player)
	end)
end

return TradeService
