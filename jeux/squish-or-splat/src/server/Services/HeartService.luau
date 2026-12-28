-- Les cœurs mis sur les stands des autres, et la couronne du stand le plus aimé du serveur. Règles dans shared/Coeurs.
-- Qui a aimé qui n'est jamais sauvegardé : seul le total de celui qui reçoit l'est.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Coeurs = require(ReplicatedStorage.Shared.Coeurs)
local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)
local StandService = require(script.Parent.StandService)

local HeartService = {}

local DAY = 86400

local given: { [number]: { [number]: number } } = {} -- gardé quand un joueur s'en va : revenir ne redonne pas de cœur
local shown: { [Player]: number } = {} -- total déjà publié
local crowned: number? = nil

local function crown()
	local hearts = {}
	for player, data in Session.all() do
		local slot = StandService.slot(player)
		if slot then
			hearts[slot] = data.hearts
		end
	end
	local leader = Coeurs.leader(hearts, crowned)
	if leader == crowned then
		return
	end
	crowned = leader
	for player in Session.all() do
		local slot = StandService.slot(player)
		if slot then
			local loved = slot == leader
			if (player:GetAttribute("Loved") == true) ~= loved then
				player:SetAttribute("Loved", if loved then true else nil)
				StandService.publish(player, { loved = loved })
				if loved then
					Session.notify(player, "msg_loved", nil, "sel")
				end
			end
		end
	end
end

local function publish(player: Player, data: any)
	if shown[player] ~= data.hearts then
		shown[player] = data.hearts
		StandService.publish(player, { hearts = data.hearts })
	end
end

function HeartService.init()
	Session.onJoin(function(player, data)
		publish(player, data)
		crown()
	end)
	Session.onLeave(function(player)
		if StandService.slot(player) == nil and player:GetAttribute("Loved") then
			crowned = nil -- son stand est libre : la couronne passe au suivant
		end
		shown[player] = nil
		crown()
	end)
	Session.onAction("heart", function(player, _, slot)
		local owner = if type(slot) == "number" then StandService.owner(slot) else nil
		local data = owner and Session.data(owner)
		if not owner or not data or owner == player or not StandService.near(player, slot, Config.Hearts.reach + 4) then
			return
		end
		local mine = given[player.UserId] or {}
		given[player.UserId] = mine
		if not Coeurs.give(mine, owner.UserId, os.time() // DAY) then
			return
		end
		data.hearts += 1
		publish(owner, data)
		Session.broadcast("heart", slot, player.UserId)
		Session.notify(owner, "msg_heart", { player.DisplayName }, "pink")
		Session.changed(player)
		Session.changed(owner)
		crown()
	end)
	-- Après une remise à zéro, le total change sans cœur donné
	Session.onTick(2, function()
		for player, data in Session.all() do
			publish(player, data)
		end
		crown()
	end)
	Session.onState(function(player, _, state)
		local today = os.time() // DAY
		local hearted: { [string]: boolean } = {}
		local mine: { [number]: number } = given[player.UserId] or {}
		for userId, day in mine do
			if day == today then
				hearted[tostring(userId)] = true
			end
		end
		state.hearted = hearted
	end)
end

return HeartService
