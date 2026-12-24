-- Rappels pour les joueurs absents : une notification Roblox, le lendemain, à ceux qui l'ont acceptée. Au départ du
-- joueur, un rappel part dans une file commune à tous les serveurs ; un serveur ouvert l'envoie à l'heure dite. S'il
-- revient avant, le rappel est annulé. Rien ne part tant que Config.Reminders.templates est vide.
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(script.Parent.Session)

local ReminderService = {}

local URL = "https://apis.roblox.com/cloud/v2/users/%d/notifications"
local settings = Config.Reminders

local function queue(): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap(settings.queue)
end

local function send(userId: number, kind: string)
	local template = settings.templates[kind]
	if not template or template == "" then
		return
	end
	local ok, err = pcall(function()
		HttpService:RequestAsync({
			Url = string.format(URL, userId),
			Method = "POST",
			Headers = { ["x-api-key"] = HttpService:GetSecret(settings.secret), ["Content-Type"] = "application/json" } :: any,
			Body = HttpService:JSONEncode({
				source = { universe = "universes/" .. game.GameId },
				payload = { message_id = template, type = "MOMENT", analytics_data = { category = kind } },
			}),
		})
	end)
	-- Un joueur qui n'a pas accepté, ou déjà prévenu aujourd'hui, est refusé par Roblox : normal
	if not ok then
		warn("[Rappels] envoi impossible : " .. tostring(err))
	end
end

local function schedule(player: Player, data: any)
	if not Session.saved(player) then
		return
	end
	-- La série compte plus que la ferme, dès qu'elle est lancée
	local kind = if data.streak.count >= settings.streakMin and settings.templates.streak ~= "" then "streak" else "away"
	-- Le message « away » parle des employés : il ne part que si la ferme en a un
	if settings.templates[kind] == "" or data.sales == 0 or (kind == "away" and not data.owned.farmer) then
		return
	end
	local due = os.time() + settings.delay
	local ok, err = pcall(function()
		queue():SetAsync(tostring(player.UserId), { kind = kind }, settings.delay + 3600, due)
	end)
	if not ok then
		warn("[Rappels] programmation impossible : " .. tostring(err))
	end
end

-- Envoie les rappels à l'heure. Le premier serveur qui réclame un rappel l'envoie, les autres le sautent.
local function sendDue()
	local ok, items = pcall(function()
		return queue():GetRangeAsync(Enum.SortDirection.Ascending, settings.batch, nil, { sortKey = os.time() + 1 })
	end)
	if not ok then
		return
	end
	for _, item in items do
		local mine = nil
		local claimed = pcall(function()
			mine = queue():UpdateAsync(item.key, function(old, sortKey)
				if old and not old.claimed then
					old.claimed = true
					return old, sortKey
				end
				return nil
			end, 300)
		end)
		if claimed and mine then
			send(tonumber(item.key) :: number, (mine :: any).kind)
			pcall(function()
				queue():RemoveAsync(item.key)
			end)
		end
	end
end

function ReminderService.init()
	if RunService:IsStudio() or (settings.templates.streak == "" and settings.templates.away == "") then
		return
	end
	Session.onJoin(function(player)
		task.spawn(function()
			pcall(function()
				queue():RemoveAsync(tostring(player.UserId))
			end)
		end)
	end)
	Session.onLeave(schedule)
	task.spawn(function()
		-- Décalage au hasard : les serveurs n'interrogent pas la file tous en même temps
		task.wait(math.random() * settings.poll)
		while true do
			sendDue()
			task.wait(settings.poll)
		end
	end)
end

return ReminderService
