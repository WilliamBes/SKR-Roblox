-- La presse : trois blocs, une pression, puis garder ou presser encore. Tous les tirages se font ici.
-- Étapes d'un joueur : "blocks" (choix du bloc), "busy" (la presse descend), "choice" (garder ou presser encore).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Tirages = require(ReplicatedStorage.Shared.Tirages)
local Presse = require(ReplicatedStorage.Shared.Presse)
local Semaine = require(ReplicatedStorage.Shared.Semaine)
local BonusService = require(script.Parent.BonusService)
local DuelService = require(script.Parent.DuelService)
local MissionService = require(script.Parent.MissionService)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)
local StatsService = require(script.Parent.StatsService)
local TutorialService = require(script.Parent.TutorialService)

local PressService = {}

local AUTO_THINK = 0.45 -- pause de la presse automatique entre deux gestes
local ANNOUNCE = 6 -- rareté annoncée à tout le serveur

type Round = {
	step: string,
	blocks: { Presse.Block },
	block: Presse.Block?,
	toy: any,
	press: number, -- pressions déjà faites sur ce jouet
	since: number,
	votes: { [Player]: string },
	token: number,
	streak: number, -- pressions risquées réussies d'affilée
	armed: boolean, -- écrasement sûr activé par le joueur pour la prochaine pression risquée
}
local rounds: { [Player]: Round } = {}
local autoOn: { [Player]: boolean } = {}
local random = Random.new()

local function rng(): number
	return random:NextNumber()
end

local function multiplier(player: Player, data: any): number
	return Economie.multiplier(Config, data, BonusService.get(player))
end

-- Dernier conseil donné par chaque joueur, pour qu'il ne clignote pas chez celui qui le reçoit
local advisedAt: { [Player]: number } = {}

local function votes(round: Round): (number, number)
	local keep, press = 0, 0
	for _, vote in round.votes do
		if vote == "keep" then
			keep += 1
		else
			press += 1
		end
	end
	return keep, press
end

-- Chance de la prochaine pression, telle qu'elle est affichée et tirée
local function nextOdds(player: Player, data: any, round: Round): number?
	if not round.toy or round.toy.flat then
		return nil
	end
	local odds = Presse.odds(Config, round.press + 1, round.toy.r, round.block and round.block.kind, BonusService.lucky(player))
	-- Première pression risquée du tutoriel : vraiment garantie, et affichée comme telle
	if odds and TutorialService.freePress(data) and round.press == 1 then
		return 1
	end
	-- Écrasement sûr activé : la prochaine pression risquée est garantie
	return if odds and round.press >= 1 and round.armed and Presse.safe(Config, data) then 1 else odds
end

local function deal(player: Player, data: any)
	local round = rounds[player]
	round.step = "blocks"
	round.blocks = Presse.offer(Config, data, os.time(), rng, BonusService.blocks(player))
	round.block = nil
	round.toy = nil
	round.press = 0
	round.armed = false
	round.since = os.clock()
	round.votes = {}
	StandService.publish(player, { blocks = round.blocks, toy = false, choice = false })
	Session.changed(player)
end

local function publishShelf(player: Player, data: any)
	StandService.publish(player, { shelf = data.shelf })
end

-- Donne un jouet fini : étagère, fusion, collection, argent. Sert aussi au bloc géant et au jouet du jour.
-- from : d'où il vient s'il ne sort pas de la presse ("giant", "shop"), ou "copy" pour le double d'un jouet déjà donné.
-- bought : il vient d'un achat en Robux. Renvoie le jouet né d'une fusion, nil sans fusion.
function PressService.give(player: Player, data: any, toy: any, from: string?, bought: boolean?): any
	local bonus = BonusService.get(player)
	local new = Collection.discover(data, toy.f, toy.r, toy.flat, bought)
	if toy.flat then
		Collection.addPancake(data, toy.f, toy.r, 1)
	else
		data.stats.best = math.max(data.stats.best, toy.r)
	end
	local slot, old, fused = Economie.place(Config, data, bonus, toy)
	if fused then
		data.stats.fusions += 1
		-- Trois crêpes redeviennent un jouet, parfois jamais vu
		Collection.discover(data, fused.f, fused.r, false, bought)
	end
	local recycled = 0
	if old then
		recycled = old.v * Config.Press.recycle * multiplier(player, data)
		data.money += recycled
	end
	publishShelf(player, data)
	StandService.animate(player, "store", { slot = slot, toy = toy, from = from, fused = fused })
	Session.send(player, "stored", { toy = toy, new = new, slot = slot, recycled = recycled, replaced = slot ~= nil and old ~= nil, fused = fused })
	if toy.r == Config.Secret.rarity then
		Session.broadcast("secret", player.UserId, player.DisplayName, toy.f)
		StatsService.event(player, "SecretToy", toy.f)
	elseif toy.r >= ANNOUNCE and not toy.flat and from ~= "copy" then
		if toy.r == Config.Weekly.rarity then
			StatsService.event(player, "WeeklyToy", toy.f)
		end
		Session.broadcast("announce", player.DisplayName, Jouets.name(toy.f, toy.r), toy.r)
	end
	Session.changed(player)
	return fused
end

local function keep(player: Player, data: any)
	local round = rounds[player]
	if not round or round.step ~= "choice" then
		return
	end
	local toy = round.toy
	round.step = "busy"
	round.token += 1
	local token = round.token
	for copy = 1, Presse.copies(Config, toy) do
		local fused = PressService.give(player, data, table.clone(toy), if copy > 1 then "copy" else nil)
		if fused and fused.s then
			MissionService.progress(player, data, "variant", 1)
		end
	end
	MissionService.kept(player, data, toy)
	DuelService.kept(player, toy)
	StandService.publish(player, { toy = false, choice = false })
	TutorialService.advance(player, data, "keep")
	Session.changed(player)
	task.delay(Config.Press.slide, function()
		if rounds[player] == round and round.token == token then
			deal(player, data)
		end
	end)
end

-- La presse descend, puis résout la pression
local function press(player: Player, data: any)
	local round = rounds[player]
	local number = round.press + 1
	local odds = if number == 1 then 1 else nextOdds(player, data, round)
	if not odds then
		return
	end
	local seconds = Presse.duration(Config, data.upgrades.speed, BonusService.has(player, "fast"))
	round.step = "busy"
	round.token += 1
	local token = round.token
	StandService.animate(player, "press", { seconds = seconds, block = round.block, number = number })
	StandService.publish(player, { choice = false })
	Session.changed(player)
	task.wait(seconds)
	if rounds[player] ~= round or round.token ~= token then
		return
	end
	round.press = number
	data.stats.presses += 1
	MissionService.progress(player, data, "press", 1)
	if Tirages.progress(Config, data) then
		Session.notify(player, "msg_ticket", { 1 }, "good")
	end
	local cash = 0
	local splat = false
	local special = false -- le jouet vient de devenir énorme, doré ou arc-en-ciel
	if number == 1 then
		local block = round.block :: Presse.Block
		round.toy = Presse.first(Config, data.upgrades.power, block, rng)
		-- Pas pendant les premiers gestes du tutoriel, qui attendent un jouet à presser encore
		if round.toy.r ~= Config.Secret.rarity and (data.tutorial == 0 or data.tutorial > 5) then
			round.toy = Semaine.draw(Config, data, data.upgrades.power, block.kind, rng) or round.toy
		end
		special = Presse.variant(Config, round.toy, rng)
		cash = round.toy.v * Config.Press.pop * (Config.Blocks[block.kind].pop or 1) * multiplier(player, data)
		data.money += cash
	elseif rng() < odds then
		-- Garantie par le bloc lui-même : ni la jauge ni la série ne bougent
		local given = Presse.odds(Config, number, round.toy.r, (round.block :: Presse.Block).kind) == 1
		if odds >= 1 and round.armed and Presse.safe(Config, data) and not given and not TutorialService.freePress(data) then
			data.gauge = 0
			round.armed = false
		end
		Presse.up(Config, round.toy)
		special = Presse.variant(Config, round.toy, rng)
		if not given then
			round.streak += 1
			MissionService.progress(player, data, "streak", round.streak)
		end
		cash = round.toy.v * Presse.streakSeconds(Config, math.max(1, round.streak)) * multiplier(player, data)
		data.money += cash
	else
		data.lost = { f = round.toy.f, r = round.toy.r, v = round.toy.v, s = round.toy.s }
		if round.toy.r >= Config.SaveOffer.rarity then
			Session.send(player, "lost", data.lost)
		end
		Presse.flatten(Config, round.toy)
		data.stats.splats += 1
		Presse.fill(Config, data)
		round.streak = 0
		MissionService.progress(player, data, "splat", 1)
		splat = true
	end
	if special then
		MissionService.progress(player, data, "variant", 1)
	end
	round.votes = {}
	round.step = "choice"
	round.since = os.clock()
	local chance = nextOdds(player, data, round)
	StandService.publish(player, { toy = round.toy })
	StandService.animate(player, if splat then "splat" elseif number == 1 then "pop" else "up", { toy = round.toy, cash = cash, block = round.block, streak = round.streak, special = special })
	TutorialService.advance(player, data, if number == 1 then "press" else "again")
	Session.changed(player)
	-- Aplati ou au maximum : plus rien à choisir, il se range tout seul après un instant
	if not chance then
		task.wait(if splat then 1.5 else 1.8)
		if rounds[player] == round and round.token == token then
			keep(player, data)
		end
	else
		StandService.publish(player, { choice = { keep = 0, press = 0 } })
	end
end

local function canPlay(player: Player, data: any): boolean
	local slot = StandService.slot(player)
	if not slot then
		return false
	end
	return BonusService.auto(player, data) or StandService.near(player, slot, Config.Press.reach)
end

local function choose(player: Player, data: any, index: any)
	local round = rounds[player]
	if not round or round.step ~= "blocks" or type(index) ~= "number" or not round.blocks[index] then
		return
	end
	if not canPlay(player, data) then
		Session.notify(player, "hint_far", nil, "bad")
		return
	end
	round.block = round.blocks[index]
	StandService.publish(player, { blocks = false })
	StandService.animate(player, "choose", { index = index, block = round.block })
	press(player, data)
end

local function auto(player: Player, data: any)
	local round = rounds[player]
	if not round or not autoOn[player] or os.clock() - round.since < AUTO_THINK then
		return
	end
	if round.step == "blocks" then
		task.spawn(choose, player, data, Presse.best(Config, round.blocks))
	elseif round.step == "choice" and round.toy and not round.toy.flat then
		if round.press < data.autoTarget and nextOdds(player, data, round) then
			task.spawn(press, player, data)
		else
			keep(player, data)
		end
	end
end

-- Coupe la presse automatique
function PressService.stopAuto(player: Player)
	autoOn[player] = nil
end

-- Rebirth ou remise à zéro : tout recommence, y compris les blocs
function PressService.restart(player: Player, data: any)
	local round = rounds[player]
	if round then
		round.token += 1
		round.streak = 0
		publishShelf(player, data)
		StandService.publish(player, { rebirths = data.rebirths })
		StandService.refresh(player)
		deal(player, data)
	end
end

function PressService.init()
	Session.onJoin(function(player, data)
		rounds[player] = { step = "blocks", blocks = {}, block = nil, toy = nil, press = 0, since = os.clock(), votes = {}, token = 0, streak = 0, armed = false }
		deal(player, data)
	end)
	Session.onLeave(function(player, data)
		local round = rounds[player]
		-- Un jouet encore sous la presse n'est pas perdu
		if round and round.toy and round.step == "choice" then
			for _ = 1, Presse.copies(Config, round.toy) do
				Economie.place(Config, data, BonusService.get(player), table.clone(round.toy))
			end
			Collection.discover(data, round.toy.f, round.toy.r, round.toy.flat)
			if round.toy.flat then
				Collection.addPancake(data, round.toy.f, round.toy.r, 1)
			end
		end
		rounds[player] = nil
		autoOn[player] = nil
		advisedAt[player] = nil
		for _, other in rounds do
			other.votes[player] = nil
		end
	end)
	Session.onAction("choose", choose)
	Session.onAction("keep", keep)
	Session.onAction("again", function(player, data)
		local round = rounds[player]
		if round and round.step == "choice" and nextOdds(player, data, round) then
			if canPlay(player, data) then
				press(player, data)
			else
				Session.notify(player, "hint_far", nil, "bad")
			end
		end
	end)
	-- La jauge pleine reste en réserve : le joueur choisit pour quelle pression risquée l'utiliser
	Session.onAction("safe", function(player, data, on)
		local round = rounds[player]
		if round then
			round.armed = on == true and Presse.safe(Config, data)
			Session.changed(player)
		end
	end)
	Session.onAction("auto", function(player, data, on)
		autoOn[player] = if on == true and BonusService.auto(player, data) then true else (nil :: any)
		Session.changed(player)
	end)
	Session.onAction("autoTarget", function(player, data, target)
		if type(target) == "number" and target == math.floor(target) and target >= 1 and target <= Config.Press.maxPresses then
			data.autoTarget = target
			Session.changed(player)
		end
	end)
	-- Le public vote devant la presse d'un autre. Le vote ne change rien aux chances.
	Session.onAction("vote", function(player, _, slot, vote)
		if type(slot) ~= "number" or (vote ~= "keep" and vote ~= "press") then
			return
		end
		local owner = StandService.owner(slot)
		local round = owner and rounds[owner]
		if not owner or not round or owner == player or round.step ~= "choice" or not StandService.near(player, slot, Config.Press.voteReach) then
			return
		end
		if round.votes[player] == vote or os.clock() - (advisedAt[player] or 0) < Config.Press.adviceGap then
			return
		end
		advisedAt[player] = os.clock()
		round.votes[player] = vote
		local yes, no = votes(round)
		StandService.publish(owner, { choice = { keep = yes, press = no } })
		-- Celui qui hésite voit qui le conseille, et le conseiller sait que c'est parti
		Session.send(owner, "advice", { id = player.UserId, name = player.DisplayName, vote = vote })
		Session.notify(player, "msg_advice_sent", nil, "good")
	end)
	Session.onState(function(player, data, state)
		local round = rounds[player]
		if not round then
			return
		end
		state.step = round.step
		state.blocks = round.blocks
		state.block = round.block
		state.toy = round.toy
		state.press = round.press
		state.streak = round.streak
		state.odds = nextOdds(player, data, round)
		state.armed = round.armed
		state.lucky = BonusService.lucky(player)
		state.autoOn = autoOn[player] == true
		state.autoAllowed = BonusService.auto(player, data)
	end)
	Session.onTick(0.1, function()
		for player, data in Session.all() do
			local round = rounds[player]
			if autoOn[player] and not BonusService.auto(player, data) then
				autoOn[player] = nil
				Session.changed(player)
			end
			auto(player, data)
			-- Personne ne choisit : le jouet est gardé
			if round and round.step == "choice" and round.toy and not round.toy.flat and os.clock() - round.since > Config.Press.choiceTimeout then
				keep(player, data)
			end
		end
	end)
	-- Tests dans Studio seulement : forcer le prochain bloc
	if RunService:IsStudio() then
		Session.onAction("testGift", function(_, data, kind)
			if Config.Blocks[kind] then
				table.insert(data.gifts, kind)
			end
		end)
		-- Le prochain bloc donne le jouet de la semaine
		Session.onAction("testWeekly", function(_, data)
			data.weekly.found = false
			data.weekly.blocks = Config.Weekly.sure
		end)
	end
end

return PressService
