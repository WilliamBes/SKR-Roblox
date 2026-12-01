-- Tirages aléatoires payants : demande à Roblox si le joueur y est restreint (voir Config.RandomItems).
-- Tant que la réponse n'est pas arrivée, le joueur est traité comme restreint.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local RestrictionService = {}

local simulated = RunService:IsStudio() and Config.Studio.randomRestricted
local answers: { [Player]: boolean } = {}
local changedEvent = Instance.new("BindableEvent")
RestrictionService.Changed = changedEvent.Event -- (player), quand la réponse arrive en retard

-- true ou false selon Roblox, nil si la demande a échoué
local function ask(player: Player): boolean?
	if simulated then
		return true
	end
	local ok, result = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if not ok then
		warn("[Restriction] PolicyService ne répond pas : " .. tostring(result))
		return nil
	end
	return result.ArePaidRandomItemsRestricted ~= false
end

-- Attend la première réponse ; en cas d'échec, réessaie en arrière-plan
function RestrictionService.load(player: Player)
	local answer = ask(player)
	if answer ~= nil then
		if player.Parent then -- le joueur a pu partir pendant la demande
			answers[player] = answer
		end
		return
	end
	task.spawn(function()
		while player.Parent do
			task.wait(Config.RandomItems.retrySeconds)
			local later = ask(player)
			if later ~= nil and player.Parent then
				answers[player] = later
				changedEvent:Fire(player)
				return
			end
		end
	end)
end

function RestrictionService.isRestricted(player: Player): boolean
	return answers[player] ~= false
end

-- Vrai si cet achat (clé de Config.GamePasses ou Config.Products) est interdit à ce joueur
function RestrictionService.blocks(player: Player, key: string): boolean
	return Config.RandomItems.blocked[key] == true and RestrictionService.isRestricted(player)
end

function RestrictionService.init()
	Players.PlayerRemoving:Connect(function(player)
		answers[player] = nil
	end)
end

return RestrictionService
