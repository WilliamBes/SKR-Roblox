-- Vitesse de marche : boost temporaire (récompense du tutoriel) et pass Vitesse, que le joueur active ou coupe à volonté.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local EconomyService = require(script.Parent.EconomyService)
local PassService = require(script.Parent.PassService)

local SpeedService = {}

function SpeedService.boostRemaining(data): number
	return math.max(0, (data.speedUntil or 0) - os.time())
end

-- Facteur appliqué à la vitesse de base : le plus fort entre le boost et le pass, jamais les deux
function SpeedService.factor(player: Player, data): number
	local factor = 1
	if SpeedService.boostRemaining(data) > 0 then
		factor = Config.Speed.boostMultiplier
	end
	if data.speedPassOn and PassService.owns(player, "FastWalk") then
		factor = math.max(factor, Config.Speed.passMultiplier)
	end
	return factor
end

local function apply(player: Player)
	local data = EconomyService.data(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if data and humanoid then
		humanoid.WalkSpeed = Config.Speed.base * SpeedService.factor(player, data)
	end
end

-- Remet la vitesse normale quand le boost se termine
local function scheduleEnd(player: Player, data)
	task.delay(SpeedService.boostRemaining(data) + 0.5, function()
		if player.Parent then
			apply(player)
			EconomyService.pushState(player)
		end
	end)
end

-- Ajoute du temps de boost (s'ajoute à ce qui reste)
function SpeedService.addBoost(player: Player, seconds: number)
	local data = EconomyService.data(player)
	if not data then
		return
	end
	data.speedUntil = os.time() + SpeedService.boostRemaining(data) + seconds
	apply(player)
	EconomyService.pushState(player)
	scheduleEnd(player, data)
end

local function setPassOn(player: Player, on: any)
	local data = EconomyService.data(player)
	if not data or typeof(on) ~= "boolean" or not PassService.owns(player, "FastWalk") then
		return
	end
	data.speedPassOn = on
	apply(player)
	EconomyService.pushState(player)
end

function SpeedService.setupPlayer(player: Player, data)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		apply(player)
	end)
	apply(player)
	-- Boost encore actif à la connexion : on remet la vitesse normale à sa fin
	if SpeedService.boostRemaining(data) > 0 then
		scheduleEnd(player, data)
	end
end

function SpeedService.init()
	EconomyService.registerAction("setSpeedPass", setPassOn)
	EconomyService.registerStateExtra(function(_, data, state)
		state.speed = { boostRemaining = SpeedService.boostRemaining(data), passOn = data.speedPassOn == true }
	end)
	PassService.Changed:Connect(function(player, key)
		if key == "FastWalk" then
			apply(player)
			EconomyService.pushState(player)
		end
	end)
end

return SpeedService
