-- La machine à capsules : le serveur tire, puis raconte le tirage au joueur. Les règles sont dans shared/Tirages.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Tirages = require(ReplicatedStorage.Shared.Tirages)
local BonusService = require(script.Parent.BonusService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)
local TutorialService = require(script.Parent.TutorialService)

local CapsuleService = {}

local ANNOUNCE = 5 -- rareté annoncée à tout le serveur
local GAP = 0.8 -- délai minimal entre deux tirages d'un joueur

local random = Random.new()
local last: { [Player]: number } = {}

-- Ce que le joueur porte, lu par les autres joueurs pour le dessiner
local function publish(player: Player, data: any)
	player:SetAttribute("Pets", table.concat(data.capsules.worn, ","))
	player:SetAttribute("Aura", data.capsules.aura)
end

-- Après un pass coupé ou une remise à zéro : range les familiers en trop et montre ce qui reste
function CapsuleService.fit(player: Player, data: any)
	Tirages.fit(Config, data, Tirages.slots(Config, BonusService.get(player).passes))
	publish(player, data)
	Session.changed(player)
end

-- Un tirage : l'objet rangé et ce que le joueur doit voir. nil : plus de ticket.
local function draw(player: Player, data: any): any
	local entry = BonusService.get(player)
	local start = Tirages.spend(Config, data, entry.restricted)
	if not start then
		return nil
	end
	local key, steps = Tirages.roll(Config, start, function()
		return random:NextNumber()
	end)
	local cash = 0
	if data.capsules.owned[key] == Config.Capsules.maxLevel then
		-- Un tirage donne toujours quelque chose
		cash = math.max(100, Economie.income(Config, data, entry) * 60 * Config.Capsules.maxedMinutes)
		data.money += cash
	end
	local new = Tirages.add(Config, data, key, Tirages.slots(Config, entry.passes))
	local item = Tirages.item(Config, key) :: Tirages.Item
	StatsService.event(player, "CapsuleRoll", item.rarity)
	if item.rarity >= ANNOUNCE then
		-- Après l'animation, pour ne pas gâcher la surprise
		task.delay(Config.Capsules.spin * (steps + 1) + Config.Capsules.luckShow * steps + 0.5, function()
			Session.broadcast("capsuleWin", player.DisplayName, key, item.rarity)
		end)
	end
	return { key = key, steps = steps, start = start, new = new, level = data.capsules.owned[key], cash = cash }
end

function CapsuleService.init()
	Session.onJoin(function(player, data)
		-- Un objet retiré du jeu ne doit pas rester porté
		for i = #data.capsules.worn, 1, -1 do
			if not Tirages.item(Config, data.capsules.worn[i]) then
				table.remove(data.capsules.worn, i)
			end
		end
		publish(player, data)
	end)
	Session.onLeave(function(player)
		last[player] = nil
	end)
	-- several : Config.Capsules.multi capsules d'un coup, autant qu'il reste de tickets
	Session.onAction("roll", function(player, data, several)
		if os.clock() - (last[player] or 0) < GAP then
			return
		end
		local list = {}
		for _ = 1, if several == true then Config.Capsules.multi else 1 do
			local result = draw(player, data)
			if not result then
				break
			end
			table.insert(list, result)
		end
		if #list == 0 then
			return
		end
		last[player] = os.clock()
		publish(player, data)
		Session.send(player, "rolled", list)
		TutorialService.advance(player, data, "roll")
		Session.changed(player)
	end)
	Session.onAction("wear", function(player, data, key)
		if type(key) == "string" and Tirages.wear(Config, data, key, Tirages.slots(Config, BonusService.get(player).passes)) then
			publish(player, data)
			Session.changed(player)
		end
	end)
end

return CapsuleService
