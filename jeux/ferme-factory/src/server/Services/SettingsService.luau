-- Les réglages du joueur (sons, langue, conduite) : son appareil les applique, le serveur les garde.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Reglages = require(ReplicatedStorage.Shared.Reglages)
local Session = require(script.Parent.Session)

local SettingsService = {}

function SettingsService.init()
	Session.onAction("setting", function(player, data, key, value)
		if Reglages.set(Config, data.settings, key, value) then
			Session.changed(player)
		end
	end)
end

return SettingsService
