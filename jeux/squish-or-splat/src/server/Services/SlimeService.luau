-- La bataille de slime : une boule lancée sur un autre joueur l'aplatit deux secondes, puis il rebondit. Personne ne perd rien.
-- Le serveur vise, choisit le point de chute et décide qui est touché ; les écrans dessinent (client/BatailleSlime).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Slime = require(ReplicatedStorage.Shared.Slime)
local EventService = require(script.Parent.EventService)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)

local SlimeService = {}

local lastThrow: { [Player]: number } = {}
local shields: { [Player]: number } = {} -- heure jusqu'à laquelle un joueur touché ne peut plus l'être

-- Participe-t-il en ce moment ? Pas sur son propre stand, ni pendant les premiers pas du guide, ni s'il a coupé le slime.
local function playing(player: Player, data: any): boolean
	local slot = StandService.slot(player)
	return data.settings.slime and (data.tutorial < 1 or data.tutorial > 5) and slot ~= nil and Session.position(player) ~= nil and not StandService.near(player, slot, Config.Slime.home)
end

local function targets(thrower: Player): { Slime.Spot }
	local list = {}
	local now = os.clock()
	for player, data in Session.all() do
		local position = Session.position(player)
		if player ~= thrower and position and now >= (shields[player] or 0) and playing(player, data) then
			table.insert(list, { id = player, x = position.X, z = position.Z })
		end
	end
	return list
end

local function land(thrower: Player, to: Vector3)
	for _, spot in Slime.splashed(Config, to.X, to.Z, targets(thrower)) do
		local player: Player = spot.id
		local position = Session.position(player)
		if position and math.abs(position.Y - to.Y) < Config.Slime.height and EventService.flatten(player, Config.Slime.flat, function()
			Session.send(player, "slimeBounce")
		end) then
			shields[player] = os.clock() + Config.Slime.shield
			Session.broadcast("slimeHit", player.UserId)
			Session.notify(player, "msg_slimed", { thrower.DisplayName }, "pink")
			if thrower.Parent then
				Session.notify(thrower, "msg_slimeHit", { player.DisplayName }, "good")
			end
		end
	end
end

function SlimeService.init()
	Session.onAction("slime", function(player, data, direction)
		local now = os.clock()
		if typeof(direction) ~= "Vector3" or now - (lastThrow[player] or 0) < Config.Slime.cooldown or not playing(player, data) then
			return
		end
		local flatDirection = Vector3.new(direction.X, 0, direction.Z)
		local size = flatDirection.Magnitude
		local from = Session.position(player)
		if size ~= size or size < 0.01 or size == math.huge or not from then
			return
		end
		lastThrow[player] = now
		flatDirection /= size
		local target = Slime.aim(Config, from.X, from.Z, flatDirection.X, flatDirection.Z, targets(player))
		local to = from + flatDirection * Config.Slime.free
		local seconds = Slime.flight(Config, Config.Slime.free)
		if target then
			local root = target.id.Character.PrimaryPart :: BasePart
			seconds = Slime.flight(Config, (root.Position - from).Magnitude)
			-- Là où il sera s'il continue tout droit : changer de direction permet d'esquiver
			local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
			if speed.Magnitude > Config.Slime.lead then
				speed = speed.Unit * Config.Slime.lead
			end
			to = root.Position + speed * seconds
		end
		Session.broadcast("slimeThrow", player.UserId, StandService.slot(player), from, to, seconds)
		task.delay(seconds, land, player, to)
	end)
	-- L'écran montre le bouton et la cible d'après cet attribut
	Session.onTick(0.3, function()
		local now = os.clock()
		for player, data in Session.all() do
			player:SetAttribute("Slime", if not playing(player, data) then nil elseif now < (shields[player] or 0) then "shield" else "open")
		end
	end)
	Session.onLeave(function(player)
		lastThrow[player] = nil
		shields[player] = nil
	end)
end

return SlimeService
