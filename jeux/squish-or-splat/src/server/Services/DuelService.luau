-- Duel de presses : deux joueurs pressent chacun chez soi, le meilleur jouet gardé gagne. Règles dans shared/Duel.
-- Seuls les jouets gagnés à la presse comptent : PressService appelle DuelService.kept.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Duel = require(ReplicatedStorage.Shared.Duel)
local Economie = require(ReplicatedStorage.Shared.Economie)
local BonusService = require(script.Parent.BonusService)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)
local StatsService = require(script.Parent.StatsService)

local DuelService = {}

type Match = { players: { [string]: Player }, best: { [string]: any }, starts: number, ends: number, over: boolean }
local matches: { [Player]: Match } = {}
local asks: { [Player]: { to: Player, time: number } } = {} -- demandes envoyées
local rested: { [Player]: number } = {} -- heure à partir de laquelle un joueur peut recommencer

local function side(match: Match, player: Player): (string, string)
	if match.players.a == player then
		return "a", "b"
	end
	return "b", "a"
end

local function score(match: Match, who: string): number
	return if match.best[who] then Duel.score(Config, match.best[who]) else 0
end

local function show(match: Match)
	for _, player in match.players do
		local mine, other = side(match, player)
		Session.send(player, "duel", {
			with = match.players[other].DisplayName,
			mine = match.best[mine],
			theirs = match.best[other],
			starts = match.starts,
			ends = match.ends,
		})
	end
end

-- Raison pour laquelle un joueur ne peut pas se battre maintenant, nil s'il le peut
local function blocked(player: Player, data: any): string?
	if not data or matches[player] or (data.tutorial > 0 and data.tutorial <= 5) then
		return "duel_busy"
	end
	return if os.clock() < (rested[player] or 0) then "duel_rest" else nil
end

local function start(a: Player, b: Player)
	local now = workspace:GetServerTimeNow()
	local starts = now + Config.Duel.countdown
	local match: Match = { players = { a = a, b = b }, best = {}, starts = starts, ends = starts + Config.Duel.seconds, over = false }
	matches[a], matches[b] = match, match
	asks[a], asks[b] = nil, nil
	StatsService.event(a, "Duel")
	show(match)
end

-- left : le joueur qui vient de partir, qui laisse la victoire à l'autre
local function finish(match: Match, left: Player?)
	if match.over then
		return
	end
	match.over = true
	local winner = Duel.winner(score(match, "a"), score(match, "b"))
	if left then
		winner = select(2, side(match, left))
	end
	for who, player in match.players do
		matches[player] = nil
		rested[player] = os.clock() + Config.Duel.cooldown
		local data = Session.data(player)
		if player == left or not data then
			continue
		end
		local won = winner == nil or winner == who
		local prize = Duel.prize(Config, won, Economie.income(Config, data, BonusService.get(player)))
		data.money += prize
		if winner == who then
			data.stats.duels += 1
		end
		if winner then
			StandService.publish(player, { crown = winner == who })
		end
		local _, other = side(match, player)
		Session.send(player, "duelEnd", {
			result = if winner == nil then "draw" elseif won then "win" else "lose",
			prize = prize,
			mine = match.best[who],
			theirs = match.best[other],
		})
		Session.changed(player)
	end
	if winner and not left then
		local first = match.players[winner]
		local second = match.players[if winner == "a" then "b" else "a"]
		for player in Session.all() do
			if player ~= first and player ~= second then
				Session.notify(player, "duel_news", { first.DisplayName, second.DisplayName })
			end
		end
	end
end

-- Un jouet gagné à la presse vient d'être gardé
function DuelService.kept(player: Player, toy: any)
	local match = matches[player]
	if not match or match.over or workspace:GetServerTimeNow() < match.starts then
		return
	end
	local who = side(match, player)
	if Duel.score(Config, toy) > score(match, who) then
		match.best[who] = { f = toy.f, r = toy.r, s = toy.s, flat = toy.flat }
		show(match)
	end
end

-- Le joueur arrête là (remise à zéro) : le duel se finit sur les jouets déjà gardés
function DuelService.stop(player: Player)
	asks[player] = nil
	if matches[player] then
		finish(matches[player])
	end
end

function DuelService.init()
	Session.onAction("duelAsk", function(player, data, id)
		local other = type(id) == "number" and Players:GetPlayerByUserId(id)
		if not other or other == player then
			return
		end
		local mine = blocked(player, data)
		if mine == "duel_rest" then
			Session.notify(player, "duel_rest", { math.ceil(rested[player] - os.clock()) }, "bad")
			return
		elseif mine or blocked(other, Session.data(other)) then
			Session.notify(player, "duel_busy", nil, "bad")
			return
		end
		local ask = asks[other]
		if ask and ask.to == player and os.clock() - ask.time < Config.Duel.askTimeout then
			start(other, player)
			return
		end
		local last = asks[player]
		if last and last.to == other and os.clock() - last.time < 5 then
			return
		end
		asks[player] = { to = other, time = os.clock() }
		Session.send(other, "duelAsk", player.UserId, player.DisplayName)
		Session.notify(player, "duel_sent", { other.DisplayName })
	end)
	Session.onAction("duelAnswer", function(player, data, id, yes)
		local other = type(id) == "number" and Players:GetPlayerByUserId(id)
		local ask = other and asks[other]
		if not other or not ask or ask.to ~= player then
			return
		end
		asks[other] = nil
		if yes ~= true then
			Session.notify(other, "trade_refused", { player.DisplayName }, "bad")
		elseif os.clock() - ask.time < Config.Duel.askTimeout and not blocked(player, data) and not blocked(other, Session.data(other)) then
			start(other, player)
		else
			Session.notify(player, "duel_busy", nil, "bad")
		end
	end)
	Session.onTick(0.25, function()
		local now = workspace:GetServerTimeNow()
		for _, match in table.clone(matches) do
			if now >= match.ends then
				finish(match)
			end
		end
	end)
	Session.onLeave(function(player)
		local match = matches[player]
		if match then
			finish(match, player)
		end
		asks[player] = nil
		rested[player] = nil
	end)
end

return DuelService
