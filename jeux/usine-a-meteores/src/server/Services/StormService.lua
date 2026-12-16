-- Tempête de météores commune à tout le serveur. MeteorService lit StormService.active().
-- Le client lit les attributs StormEndsAt et StormNextAt (heure du serveur) pour son compte à rebours.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regles = require(ReplicatedStorage.Shared.Regles)
local StatsService = require(script.Parent.StatsService)

local StormService = {}

local running = false

function StormService.active(): boolean
	return running
end

function StormService.init(remotes: any)
	local interval = Config.Storm.interval
	if RunService:IsStudio() and Config.Studio.stormInterval > 0 then
		interval = Config.Studio.stormInterval
	end
	local duration = math.min(Config.Storm.duration, interval / 2)
	local start = os.clock()
	local warned = false

	local function publish(active: boolean, left: number)
		local now = workspace:GetServerTimeNow()
		ReplicatedStorage:SetAttribute("StormEndsAt", if active then now + left else 0)
		ReplicatedStorage:SetAttribute("StormNextAt", if active then now + left + interval - duration else now + left)
	end
	publish(false, interval)

	task.spawn(function()
		while true do
			task.wait(0.5)
			local active, left = Regles.stormPhase(os.clock() - start, interval, duration)
			if active ~= running then
				running = active
				warned = false
				publish(active, left)
				remotes.Announce:FireAllClients(if active then "msg_storm_start" else "msg_storm_end", {}, "legendary")
				if active then
					for _, player in Players:GetPlayers() do
						StatsService.event(player, "StormStarted")
					end
				end
			elseif not active and not warned and left <= Config.Storm.warning then
				warned = true
				remotes.Announce:FireAllClients("msg_storm_soon", { math.ceil(left) }, "legendary")
			end
		end
	end)
end

return StormService
