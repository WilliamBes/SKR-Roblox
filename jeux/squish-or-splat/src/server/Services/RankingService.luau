-- Les classements de la place, tous serveurs confondus. Un nombre entier par joueur dans un OrderedDataStore, sous son UserId.
-- Les écrans sont dessinés par le client, à partir des attributs Top_… de workspace.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Collection = require(ReplicatedStorage.Shared.Collection)
local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)

local RankingService = {}

local STATS: { [string]: (any) -> number } = {
	rebirths = function(data)
		return data.rebirths
	end,
	toys = function(data)
		return Collection.count(Config, data)
	end,
	splats = function(data)
		return data.stats.splats
	end,
}

local names: { [number]: string } = {}
local FORGET = -1 -- à la place d'une valeur envoyée : le score est à effacer
local sent: { [string]: number } = {} -- dernière valeur envoyée, pour ne pas la renvoyer à l'identique

local function nameOf(userId: number): string
	local here = Players:GetPlayerByUserId(userId)
	if here then
		return here.DisplayName
	end
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			return "???"
		end
		names[userId] = name
	end
	return names[userId]
end

local function publish(key: string, rows: { { name: string, value: number } })
	workspace:SetAttribute("Top_" .. key, HttpService:JSONEncode(rows))
end

-- Les joueurs de ce serveur : en attendant la première lecture, ou si Roblox ne répond pas
local function here(key: string, value: (any) -> number)
	local rows = {}
	for player, data in Session.all() do
		if value(data) > 0 then
			table.insert(rows, { name = player.DisplayName, value = value(data) })
		end
	end
	table.sort(rows, function(a, b)
		return a.value > b.value
	end)
	publish(key, rows)
end

local function refresh(store: OrderedDataStore, key: string, value: (any) -> number)
	for player, data in Session.all() do
		local id, amount = tostring(player.UserId), math.floor(value(data))
		if amount > 0 and player.UserId > 0 and sent[key .. id] ~= amount then
			local ok, err = pcall(function()
				store:SetAsync(id, amount)
			end)
			if ok then
				sent[key .. id] = amount
			else
				warn("[Classements] envoi : " .. tostring(err))
			end
		elseif sent[key .. id] == FORGET then
			if pcall(store.RemoveAsync, store, id) then
				sent[key .. id] = nil
			end
		end
	end
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, Config.Rankings.size)
	end)
	if not ok then
		return -- les écrans gardent les derniers noms connus
	end
	local rows = {}
	for _, entry in (pages :: DataStorePages):GetCurrentPage() do
		table.insert(rows, { name = nameOf(tonumber(entry.key) or 0), value = entry.value })
	end
	publish(key, rows)
end

-- Remise à zéro : ses anciens scores quittent les classements à la prochaine lecture
function RankingService.forget(player: Player)
	for key in STATS do
		sent[key .. player.UserId] = FORGET
	end
end

function RankingService.init()
	Session.onLeave(function(player)
		for key in STATS do
			sent[key .. player.UserId] = nil
		end
	end)
	task.spawn(function()
		task.wait(Config.Rankings.first)
		local stores: { [string]: OrderedDataStore } = {}
		for key in STATS do
			local ok, store = pcall(function()
				return DataStoreService:GetOrderedDataStore(Config.Rankings.store .. key)
			end)
			if ok then
				stores[key] = store
			end
		end
		while true do
			for key, value in STATS do
				if stores[key] and not Config.Studio.noSave then
					refresh(stores[key], key, value)
				else
					here(key, value)
				end
			end
			task.wait(Config.Rankings.refresh)
		end
	end)
end

return RankingService
