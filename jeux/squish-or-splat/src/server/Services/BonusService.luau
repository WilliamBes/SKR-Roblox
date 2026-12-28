-- Ce qui multiplie les gains ou change les règles pour un joueur : passes, amis présents, restrictions de Roblox.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)

local BonusService = {}

local TRIES = 4

-- owned : passes achetés ; passes : ceux qui agissent (le joueur peut en couper)
export type Entry = { owned: { [string]: boolean }, passes: { [string]: boolean }, friends: number, restricted: boolean, trading: boolean }
local entries: { [Player]: Entry } = {}
local friends: { [Player]: { [Player]: boolean } } = {}
local EMPTY: Entry = { owned = {}, passes = {}, friends = 0, restricted = true, trading = false }

-- { passes, friends } pour Economie, plus les restrictions. Restreint tant que Roblox n'a pas répondu.
function BonusService.get(player: Player): Entry
	return entries[player] or EMPTY
end

function BonusService.has(player: Player, key: string): boolean
	return BonusService.get(player).passes[key] == true
end

-- Acheté, même coupé
function BonusService.owns(player: Player, key: string): boolean
	return BonusService.get(player).owned[key] == true
end

-- La chance améliorée n'agit jamais pour un joueur que Roblox restreint
function BonusService.lucky(player: Player): boolean
	local entry = BonusService.get(player)
	return entry.passes.luck == true and not entry.restricted
end

-- Passes qui ouvrent des blocs. Un bloc vendu contient un tirage : aucun pour un joueur que Roblox restreint.
function BonusService.blocks(player: Player): { [string]: boolean }
	local entry = BonusService.get(player)
	return if entry.restricted then {} else entry.passes
end

-- Presse automatique : le pass, ou l'essai gratuit
function BonusService.auto(player: Player, data: any): boolean
	return BonusService.has(player, "auto") or data.trial > 0
end

local function apply(player: Player, entry: Entry, key: string)
	local data = Session.data(player)
	local on = entry.owned[key] == true and not (data and data.passesOff[key])
	entry.passes[key] = if on then true else (nil :: any)
	if player.Parent and key == "vip" then
		player:SetAttribute("VIP", if on then true else nil)
	end
	Session.changed(player)
end

function BonusService.grant(player: Player, key: string)
	local entry = entries[player]
	if entry then
		entry.owned[key] = true
		apply(player, entry, key)
	end
end

-- Coupe ou rallume un pass acheté. Renvoie false s'il n'est pas à lui.
function BonusService.toggle(player: Player, data: any, key: string): boolean
	local entry = entries[player]
	if not entry or not entry.owned[key] then
		return false
	end
	data.passesOff[key] = if data.passesOff[key] then nil else true
	apply(player, entry, key)
	return true
end

local function retry(fn: () -> any): (boolean, any)
	for try = 1, TRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		task.wait(try * 2)
	end
	return false, nil
end

local function loadPasses(player: Player)
	for key, pass in Config.Passes do
		if RunService:IsStudio() and table.find(Config.Studio.passes, key) then
			BonusService.grant(player, key)
		elseif pass.id ~= 0 then
			task.spawn(function()
				local ok, owned = retry(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
				end)
				if ok and owned then
					BonusService.grant(player, key)
				end
			end)
		end
	end
end

local function loadPolicy(player: Player)
	local ok, info = retry(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local entry = entries[player]
	if ok and entry then
		entry.restricted = info.ArePaidRandomItemsRestricted ~= false
		entry.trading = info.IsPaidItemTradingAllowed == true
		Session.changed(player)
	end
end

local function count(player: Player)
	local entry = entries[player]
	if entry then
		local total = 0
		for _ in friends[player] do
			total += 1
		end
		entry.friends = total
		Session.changed(player)
	end
end

local function checkFriends(player: Player, other: Player)
	local ok, result = retry(function()
		return player:IsFriendsWithAsync(other.UserId)
	end)
	if ok and result and friends[player] and friends[other] then
		for _, pair in { { player, other }, { other, player } } do
			friends[pair[1]][pair[2]] = true
			count(pair[1])
			Session.notify(pair[1], "msg_friend", { pair[2].DisplayName, math.floor(Config.Friends.bonus * 100 + 0.5) }, "good")
		end
	end
end

function BonusService.init()
	Session.onJoin(function(player)
		entries[player] = { owned = {}, passes = {}, friends = 0, restricted = true, trading = false }
		friends[player] = {}
		loadPasses(player)
		task.spawn(loadPolicy, player)
		for other in friends do
			if other ~= player then
				task.spawn(checkFriends, player, other)
			end
		end
	end)
	Session.onLeave(function(player)
		entries[player] = nil
		friends[player] = nil
		for other, list in friends do
			if list[player] then
				list[player] = nil
				count(other)
			end
		end
	end)
	Session.onState(function(player, _, state)
		local entry = BonusService.get(player)
		state.owned = entry.owned
		state.passes = entry.passes
		state.friends = entry.friends
		state.restricted = entry.restricted
		state.trading = entry.trading
	end)
end

return BonusService
