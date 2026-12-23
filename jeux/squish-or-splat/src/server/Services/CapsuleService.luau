-- La machine à capsules : le serveur tire, puis raconte le tirage au joueur. Les règles sont dans shared/Tirages.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Tirages = require(ReplicatedStorage.Shared.Tirages)
local BonusService = require(script.Parent.BonusService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)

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
	Session.onAction("roll", function(player, data)
		if os.clock() - (last[player] or 0) < GAP or not Session.near(player, Carte.capsules().Position, Config.Capsules.reach) then
			return
		end
		local entry = BonusService.get(player)
		local start = Tirages.spend(Config, data, entry.restricted)
		if not start then
			return
		end
		last[player] = os.clock()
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
		publish(player, data)
		Session.send(player, "rolled", { key = key, steps = steps, start = start, new = new, level = data.capsules.owned[key], cash = cash })
		Session.changed(player)
		StatsService.event(player, "CapsuleRoll", item.rarity)
		if item.rarity >= ANNOUNCE then
			-- Après l'animation, pour ne pas gâcher la surprise
			task.delay(Config.Capsules.spin * (steps + 1) + 0.5, function()
				Session.broadcast("capsuleWin", player.DisplayName, key, item.rarity)
			end)
		end
	end)
	Session.onAction("wear", function(player, data, key)
		if type(key) == "string" and Tirages.wear(Config, data, key, Tirages.slots(Config, BonusService.get(player).passes)) then
			publish(player, data)
			Session.changed(player)
		end
	end)
end

return CapsuleService
