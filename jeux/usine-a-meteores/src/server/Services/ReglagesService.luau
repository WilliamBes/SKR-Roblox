-- Réglages du joueur : volumes des sons et passes activés ou coupés (gardés avec la sauvegarde), remise à zéro de la progression.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local T = require(ReplicatedStorage.Shared.T)
local EconomyService = require(script.Parent.EconomyService)
local PassService = require(script.Parent.PassService)

local ReglagesService = {}

local store
local template: { [string]: any }
-- Remise à zéro en deux demandes : la première arme, la seconde (dans les délais) efface
local armedAt: { [Player]: number } = {}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function setVolume(player: Player, key: any, value: any)
	local data = EconomyService.data(player)
	if not data or typeof(key) ~= "string" or not table.find(Config.AudioChannels, key) then
		return
	end
	if typeof(value) ~= "number" or value ~= value then
		return
	end
	data.volumes[key] = math.floor(math.clamp(value, 0, 1) * 100 + 0.5) / 100
	-- Pas de pushState : le client garde déjà la valeur qu'il vient d'envoyer
end

-- Active ou coupe l'effet d'un pass que le joueur possède
local function setPass(player: Player, key: any, on: any)
	if typeof(key) ~= "string" or Config.GamePasses[key] == nil or typeof(on) ~= "boolean" then
		return
	end
	PassService.setEnabled(player, key, on)
end

local function requestReset(player: Player)
	armedAt[player] = os.clock()
end

local function confirmReset(player: Player)
	local armed = armedAt[player]
	armedAt[player] = nil
	local data = EconomyService.data(player)
	if not data or not armed or os.clock() - armed > Config.Reset.confirmSeconds then
		return
	end
	-- Tout repart de zéro, sauf ce qui vient d'achats ou de réglages : reçus, Robux dépensés, volumes
	for key in table.clone(data) do
		if not table.find(Config.Reset.keep, key) then
			data[key] = deepCopy(template[key])
		end
	end
	store:saveNow(player)
	player:Kick(T:get(player.LocaleId, "kick_reset"))
end

function ReglagesService.init(playerData, dataTemplate: { [string]: any })
	store = playerData
	template = dataTemplate
	EconomyService.registerAction("setVolume", setVolume)
	EconomyService.registerAction("setPass", setPass)
	EconomyService.registerAction("requestReset", requestReset)
	EconomyService.registerAction("confirmReset", confirmReset)
	EconomyService.registerStateExtra(function(_, data, state)
		state.volumes = data.volumes
	end)
	Players.PlayerRemoving:Connect(function(player)
		armedAt[player] = nil
	end)
end

return ReglagesService
