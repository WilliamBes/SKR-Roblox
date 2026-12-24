-- Les boosts de serveur : un joueur en offre un, tout le serveur en profite. Le temps payé vit dans la sauvegarde de
-- l'acheteur (voir shared/Bienfaits) ; ici, on le lance, on l'écoule, et chacun est prévenu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bienfaits = require(ReplicatedStorage.Shared.Bienfaits)
local Config = require(ReplicatedStorage.Shared.Config)
local Recompenses = require(ReplicatedStorage.Shared.Recompenses)
local Session = require(script.Parent.Session)
local VehicleService = require(script.Parent.VehicleService)

local BienfaitService = {}

local server = Bienfaits.new()
local effects: { [string]: number } = {} -- ce que les boosts en cours multiplient, pour tous

-- Un joueur offre-t-il la pluie en ce moment ?
function BienfaitService.raining(): boolean
	return effects.rain ~= nil
end

-- Un boost commence ou finit : chacun le ressent tout de suite
local function spread()
	effects = Bienfaits.effects(Config, server)
	for player, data in Session.all() do
		Recompenses.share(data, effects)
		VehicleService.stride(player, data)
		Session.changed(player)
	end
end

-- Lance tout le temps que ce joueur a payé, et le dit à tout le serveur
function BienfaitService.launch(player: Player, data: any, kind: string)
	if Bienfaits.launch(server, data, kind, player.UserId, player.DisplayName) then
		spread()
		Session.broadcast("serverBoost", kind, player.UserId, player.DisplayName)
	end
end

local function buyer(by: number): any
	local player = Players:GetPlayerByUserId(by)
	return player and Session.data(player)
end

function BienfaitService.init()
	Session.onJoin(function(player, data)
		Bienfaits.back(server, data, player.UserId)
		Recompenses.share(data, effects)
	end)
	-- Le temps gardé d'une visite précédente se relance depuis la boutique
	Session.onAction("launchBoost", function(player, data, kind)
		if type(kind) == "string" and Config.ServerBoosts[kind] and Bienfaits.waiting(server, data, kind, player.UserId) > 0 then
			BienfaitService.launch(player, data, kind)
		end
	end)
	Session.onState(function(player, data, state)
		state.server = effects
		state.running = Bienfaits.list(Config, server)
		state.waiting = {}
		for kind in data.serverBoosts do
			local seconds = Bienfaits.waiting(server, data, kind, player.UserId)
			state.waiting[kind] = if seconds > 0 then seconds else nil
		end
	end)
	Session.onTick(1, function(seconds)
		if Bienfaits.tick(server, seconds, buyer) then
			spread()
		end
	end)
end

return BienfaitService
