-- Vérifie quels game passes chaque joueur possède (avec cache), et lesquels il a coupés dans les Réglages.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local RestrictionService = require(script.Parent.RestrictionService)

local PassService = {}

local owned: { [Player]: { [string]: boolean } } = {}
-- Passes coupés par le joueur : c'est la table de sa sauvegarde (data.passOff), clé du pass → true
local switchedOff: { [Player]: { [string]: boolean } } = {}
local changedEvent = Instance.new("BindableEvent")
PassService.Changed = changedEvent.Event -- (player, passKey), à l'achat et quand le joueur active ou coupe un pass

local function check(player: Player, key: string): boolean
	-- Mode test : Studio seulement, pour essayer un pass dont l'ID n'existe pas encore
	if RunService:IsStudio() and table.find(Config.Studio.grantedPasses, key) then
		return true
	end
	local id = Config.GamePasses[key].id
	if id == 0 then
		return false
	end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	return ok and result == true
end

-- data : la sauvegarde du joueur
function PassService.load(player: Player, data)
	local passes = {}
	owned[player] = passes
	switchedOff[player] = data.passOff
	for key in Config.GamePasses do
		passes[key] = check(player, key)
	end
end

-- Vrai si le joueur possède le pass, qu'il l'ait coupé ou non
function PassService.has(player: Player, key: string): boolean
	local passes = owned[player]
	return passes ~= nil and passes[key] == true
end

-- Vrai si le pass doit avoir son effet : possédé, pas coupé par le joueur, et pas interdit par la règle des tirages payants
function PassService.active(player: Player, key: string): boolean
	local off = switchedOff[player]
	return PassService.has(player, key) and not (off and off[key]) and not RestrictionService.blocks(player, key)
end

-- Le joueur active (on = true) ou coupe un pass qu'il possède
function PassService.setEnabled(player: Player, key: string, on: boolean)
	local off = switchedOff[player]
	if not off or not PassService.has(player, key) then
		return
	end
	off[key] = if on then nil else true
	changedEvent:Fire(player, key)
end

function PassService.all(player: Player): { [string]: boolean }
	return owned[player] or {}
end

-- Passes que le joueur a coupés (clé → true)
function PassService.off(player: Player): { [string]: boolean }
	return switchedOff[player] or {}
end

function PassService.init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased or not owned[player] then
			return
		end
		for key, pass in Config.GamePasses do
			if pass.id == passId then
				owned[player][key] = true
				changedEvent:Fire(player, key)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		switchedOff[player] = nil
	end)
end

return PassService
