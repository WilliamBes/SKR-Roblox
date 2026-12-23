-- Les classements du village, tous serveurs confondus : temps de jeu et argent gagné. Un nombre entier par joueur dans
-- un OrderedDataStore, sous son UserId. L'argent du joueur apparaît aussi dans la liste des joueurs de Roblox.
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Session = require(script.Parent.Session)

local RankingService = {}

local MEDALS = { "🥇", "🥈", "🥉" }

-- Stat du panneau (voir Modeles/Commerces) : sa valeur dans la sauvegarde, et comment l'écrire
local STATS: { [string]: { icon: string, value: (any) -> number, text: (number) -> string } } = {
	playtime = {
		icon = "⏱️",
		value = function(data)
			return math.floor(data.play)
		end,
		text = Format.duration,
	},
	money = {
		icon = "💰",
		value = function(data)
			return math.floor(data.earned)
		end,
		text = Marche.money,
	},
}

local names: { [number]: string } = {}

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			return "???"
		end
		names[userId] = name
	end
	return names[userId]
end

local function write(stat: string, lines: { string })
	for _, screen in CollectionService:GetTagged("Classement") do
		if screen:GetAttribute("Stat") == stat then
			local label = screen:FindFirstChildWhichIsA("TextLabel", true)
			if label then
				label.Text = table.concat(lines, "\n")
			end
		end
	end
end

local function publish(store: OrderedDataStore, stat: any)
	for player, data in Session.all() do
		if Session.saved(player) then
			local ok, err = pcall(function()
				store:SetAsync(tostring(player.UserId), stat.value(data))
			end)
			if not ok then
				warn("[Classements] envoi : " .. tostring(err))
			end
		end
	end
end

local function read(store: OrderedDataStore, key: string, stat: any)
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, Config.Rankings.size, 1)
	end)
	if not ok then
		return -- le panneau garde les derniers noms connus
	end
	local lines = { stat.icon }
	for i, entry in (pages :: DataStorePages):GetCurrentPage() do
		table.insert(lines, (MEDALS[i] or i .. ".") .. " " .. nameOf(tonumber(entry.key) or 0) .. "  " .. stat.text(entry.value))
	end
	for i = #lines, #MEDALS do
		table.insert(lines, MEDALS[i] .. " ———")
	end
	write(key, lines)
end

function RankingService.init()
	Session.onJoin(function(player, data)
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local money = Instance.new("StringValue")
		money.Name = "Money"
		money.Value = Marche.money(data.money)
		money.Parent = stats
		stats.Parent = player
	end)
	Session.onState(function(player, data)
		local money = player:FindFirstChild("leaderstats") and (player :: any).leaderstats:FindFirstChild("Money")
		if money then
			money.Value = Marche.money(data.money)
		end
	end)

	local stores: { [string]: OrderedDataStore } = {}
	for key in STATS do
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(Config.Rankings.store .. key)
		end)
		if ok then
			stores[key] = store
		end
	end
	task.spawn(function()
		-- Le premier passage attend que les premiers joueurs soient chargés, pour qu'ils y soient déjà
		task.wait(Config.Rankings.first)
		while true do
			for key, store in stores do
				publish(store, STATS[key])
				read(store, key, STATS[key])
			end
			task.wait(Config.Rankings.refresh)
		end
	end)
end

return RankingService
