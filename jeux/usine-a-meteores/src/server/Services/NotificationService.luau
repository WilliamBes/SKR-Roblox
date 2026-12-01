-- Rappels pour les joueurs absents (notifications d'expérience Roblox).
-- Quand un joueur part, un rappel est programmé dans une file MemoryStore (triée par heure d'envoi).
-- Chaque serveur vivant envoie les rappels échus : un serveur peut donc se fermer sans perdre le rappel.
-- Si le joueur revient avant l'envoi, le rappel est annulé. Roblox limite à un rappel par joueur et par jour.
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local StatsService = require(script.Parent.StatsService)

local NotificationService = {}

local LAUNCH_PREFIX = "notif:"
local API_URL = "https://apis.roblox.com/cloud/v2/users/%d/notifications"

local function queue(): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap(Config.Notifications.queueName)
end
local tracked: { [Player]: any } = {} -- données vivantes du joueur, lues à son départ

-- Rien en Studio sauf demande explicite (Config.Studio.notifications), et rien sans modèle de message
local function active(): boolean
	if RunService:IsStudio() and not Config.Studio.notifications then
		return false
	end
	local templates = Config.Notifications.templates
	return templates.offline ~= 0 or templates.streak ~= 0 or templates.expedition ~= 0
end

-- Retour par une notification : le lancement contient « notif:<type> »
local function trackReturn(player: Player)
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	local launch = ok and joinData.LaunchData
	if type(launch) == "string" and string.sub(launch, 1, #LAUNCH_PREFIX) == LAUNCH_PREFIX then
		StatsService.event(player, "notif_return", 1, string.sub(launch, #LAUNCH_PREFIX + 1))
	end
end

local function send(userId: number, entry): boolean
	local settings = Config.Notifications
	local template = settings.templates[entry.kind]
	if not template or template == 0 then
		return false
	end
	local ok, result = pcall(function()
		local parameters = nil
		if entry.kind == "streak" then
			parameters = { streak = { string_value = tostring(entry.streak) } }
		end
		return HttpService:RequestAsync({
			Url = string.format(API_URL, userId),
			Method = "POST",
			Headers = {
				["x-api-key"] = HttpService:GetSecret(settings.secretName),
				["Content-Type"] = "application/json",
			},
			Body = HttpService:JSONEncode({
				source = { universe = "universes/" .. game.GameId },
				payload = {
					message_id = tostring(template),
					type = "MOMENT",
					parameters = parameters,
					join_experience = { launch_data = LAUNCH_PREFIX .. entry.kind },
					analytics_data = { category = entry.kind },
				},
			}),
		})
	end)
	if not ok then
		warn("[Rappels] envoi impossible :", result)
		return false
	end
	if not result.Success then
		-- 429 : déjà un rappel aujourd'hui, ou joueur non inscrit : normal, rien à faire
		return false
	end
	return true
end

local function schedule(player: Player)
	local data = tracked[player]
	tracked[player] = nil
	if not data then
		return
	end
	local settings = Config.Notifications
	local now = os.time()
	local templates = settings.templates
	local kind, due = Regles.pickNotification(
		data,
		now,
		if templates.offline ~= 0 then settings.minEarned else math.huge,
		settings.offlineHours * 3600,
		if templates.streak ~= 0 then settings.streakMin else math.huge,
		settings.streakOffsetHours * 3600,
		templates.expedition ~= 0
	)
	if not kind then
		return
	end
	local lifetime = math.min(due - now + 3600, settings.maxDelayDays * 86400)
	local ok, err = pcall(function()
		queue():SetAsync(tostring(player.UserId), { kind = kind, streak = data.dailyStreak }, lifetime, due)
	end)
	if not ok then
		warn("[Rappels] programmation impossible :", err)
	end
end

-- Envoie les rappels échus. Le premier serveur qui « réclame » un rappel l'envoie, les autres le sautent.
local function sendDue()
	local settings = Config.Notifications
	local ok, items = pcall(function()
		return queue():GetRangeAsync(Enum.SortDirection.Ascending, settings.batch, nil, { sortKey = os.time() + 1 })
	end)
	if not ok then
		return
	end
	for _, item in items do
		local claimed = nil
		local claimOk = pcall(function()
			claimed = queue():UpdateAsync(item.key, function(old, sortKey)
				if old and not old.claimed then
					old.claimed = true
					return old, sortKey
				end
				return nil
			end, 300)
		end)
		if claimOk and claimed then
			send(tonumber(item.key) :: number, claimed)
			pcall(function()
				queue():RemoveAsync(item.key)
			end)
		end
	end
end

-- À appeler quand les données du joueur sont chargées
function NotificationService.setupPlayer(player: Player, data)
	if not active() then
		return
	end
	tracked[player] = data
	trackReturn(player)
	-- Il est revenu : le rappel n'a plus de sens
	task.spawn(function()
		pcall(function()
			queue():RemoveAsync(tostring(player.UserId))
		end)
	end)
end

function NotificationService.init()
	if not active() then
		return
	end
	Players.PlayerRemoving:Connect(schedule)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			schedule(player)
		end
	end)
	task.spawn(function()
		-- Décalage au hasard : les serveurs n'interrogent pas la file tous en même temps
		task.wait(math.random() * Config.Notifications.pollSeconds)
		while true do
			sendDue()
			task.wait(Config.Notifications.pollSeconds)
		end
	end)
end

return NotificationService
