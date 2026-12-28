-- Ce que tout le serveur partage : le bloc géant qui tombe sur la place, et la presse à joueurs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Presse = require(ReplicatedStorage.Shared.Presse)
local PressService = require(script.Parent.PressService)
local Session = require(script.Parent.Session)

local EventService = {}

local random = Random.new()
local nextGiant = 0 -- heure (os.clock) du prochain bloc
local waiting: { string } = {} -- blocs offerts, avec le nom de qui les offre
local giant: any = nil -- { hp, max, ends, from }
local lastHit: { [Player]: number } = {}
local crushing = false
local flattened: { [Player]: number } = {}

local function rng(): number
	return random:NextNumber()
end

local function schedule(seconds: number)
	nextGiant = os.clock() + seconds
	workspace:SetAttribute("GiantAt", workspace:GetServerTimeNow() + seconds)
end

local function publishGiant()
	workspace:SetAttribute("GiantHp", if giant then giant.hp else 0)
	workspace:SetAttribute("GiantMax", if giant then giant.max else 0)
end

local function burst()
	local free = giant ~= nil and giant.from == nil -- un bloc offert ne donne pas de ticket
	giant = nil
	publishGiant()
	Session.broadcast("giantPop")
	for player, data in Session.all() do
		data.stats.giants += 1
		if free then
			data.capsules.tickets += Config.Capsules.giant
		end
		-- Un tirage comme un bloc ordinaire, une rareté plus haut
		local chances = Presse.baseChances(Config, data.upgrades.power)
		local rarity = math.min(Config.MaxRarity, Presse.draw(chances, rng()) + Config.Giant.rarity)
		local family = 1 + math.floor(rng() * Presse.families(Config, data))
		local value = Presse.value(Config, data.upgrades.power, rarity) * Config.Giant.value
		task.delay(1.1, function()
			if Session.data(player) == data then
				PressService.give(player, data, { f = family, r = rarity, v = value }, "giant", not free)
			end
		end)
	end
	if #waiting > 0 then
		schedule(6)
	else
		schedule(Config.Giant.every)
	end
end

local function drop()
	local from = table.remove(waiting, 1)
	local max = Config.Giant.health * math.max(1, #Players:GetPlayers())
	giant = { hp = max, max = max, ends = os.clock() + Config.Giant.duration, from = from }
	publishGiant()
	Session.broadcast("giantDrop", from)
end

-- Un joueur offre un bloc géant à tout le serveur
function EventService.order(name: string)
	table.insert(waiting, name)
	if not giant and nextGiant - os.clock() > 4 then
		schedule(4)
	end
	Session.broadcast("giantGift", name)
end

-- Aplatit un personnage pendant quelques secondes. Renvoie false s'il l'est déjà ou n'a pas de personnage.
-- done : appelé quand il se relève, sauf si la presse à joueurs l'a repris entre-temps.
function EventService.flatten(player: Player, seconds: number, done: (() -> ())?): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local untilTime = os.clock() + seconds
	if (flattened[player] or 0) >= untilTime then
		return false
	end
	flattened[player] = untilTime
	character:SetAttribute("Flat", true)
	task.delay(seconds, function()
		if flattened[player] == untilTime then
			flattened[player] = nil
			if character.Parent then
				character:SetAttribute("Flat", nil)
				if done then
					done()
				end
			end
		end
	end)
	return true
end

local function crush()
	if crushing then
		return
	end
	crushing = true
	Session.broadcast("crush")
	task.wait(Config.Crush.windup + Config.Crush.fall)
	local center = Carte.crush().Position
	for player in Session.all() do
		local position = Session.position(player)
		if position and (Vector3.new(position.X, center.Y, position.Z) - center).Magnitude <= Config.Crush.radius then
			if EventService.flatten(player, Config.Crush.seconds) then
				Session.notify(player, "msg_flat", { Config.Crush.seconds })
			end
		end
	end
	task.wait(Config.Crush.cooldown)
	crushing = false
end

function EventService.init()
	schedule(Config.Giant.first)
	publishGiant()
	Session.onTick(0.25, function()
		local now = os.clock()
		if giant then
			if now >= giant.ends then
				burst()
			end
		elseif now >= nextGiant and next(Session.all()) then
			drop()
		end
	end)
	Session.onAction("hitGiant", function(player)
		local now = os.clock()
		if not giant or now - (lastHit[player] or 0) < Config.Giant.hitGap or not Session.near(player, Carte.giant().Position, Config.Giant.reach) then
			return
		end
		lastHit[player] = now
		giant.hp -= 1
		publishGiant()
		Session.broadcast("giantHit", player.UserId)
		if giant.hp <= 0 then
			burst()
		end
	end)
	-- Y aller d'un geste, quand il est là ou sur le point de tomber
	Session.onAction("goGiant", function(player)
		local character = player.Character
		if character and (giant or nextGiant - os.clock() <= Config.Giant.warning) then
			local at = Carte.giant().Position + Vector3.new(random:NextNumber(-6, 6), 3.2, 22)
			character:PivotTo(CFrame.lookAt(at, Vector3.new(Carte.giant().X, at.Y, Carte.giant().Z)))
		end
	end)
	Session.onAction("crush", function(player)
		if Session.near(player, Carte.crush().Position, 40) then
			crush()
		end
	end)
	Session.onLeave(function(player)
		lastHit[player] = nil
		flattened[player] = nil
	end)
end

return EventService
