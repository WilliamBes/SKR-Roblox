-- Demande d'autorisation pour les rappels (notifications d'expérience), une fois le tutoriel fini.
-- Roblox décide seul s'il faut afficher la fenêtre (moins de 13 ans, déjà inscrit, déjà vue ce mois-ci : rien).
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local asked = false

remotes.State.OnClientEvent:Connect(function(state)
	if asked or state.quest ~= nil or (state.sessionElapsed or 0) < Config.Notifications.promptAfterSeconds then
		return
	end
	asked = true
	local ok, canPrompt = pcall(function()
		return ExperienceNotificationService:CanPromptOptInAsync()
	end)
	if ok and canPrompt then
		pcall(function()
			ExperienceNotificationService:PromptOptIn()
		end)
	end
end)
