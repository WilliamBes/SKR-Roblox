-- Musique de fond : les morceaux de Config.Music passent l'un après l'autre, dans un ordre mélangé, sans fin.
-- Le volume suit les réglages du joueur (curseurs « Général » et « Musique »).
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Musique = {}

local LOAD_TIMEOUT = 10 -- secondes d'attente avant de passer à un morceau qui ne se charge pas

local sound: Sound? = nil
local gain = 0 -- master × music, de 0 à 1 ; 0 tant que les réglages du joueur ne sont pas arrivés

-- Applique les réglages du joueur (valeurs de 0 à 1)
function Musique.setVolumes(master: number, music: number)
	gain = master * music
	if sound then
		sound.Volume = Config.Music.volume * gain
	end
end

local function shuffled(count: number): { number }
	local order = {}
	for i = 1, count do
		order[i] = i
	end
	for i = count, 2, -1 do
		local j = math.random(i)
		order[i], order[j] = order[j], order[i]
	end
	return order
end

function Musique.start()
	if sound or #Config.Music.tracks == 0 then
		return
	end
	local player = Instance.new("Sound")
	player.Name = "MusiqueDeFond"
	player.Volume = Config.Music.volume * gain
	player.Parent = SoundService
	sound = player

	task.spawn(function()
		local order = shuffled(#Config.Music.tracks)
		local position = 0
		while true do
			position += 1
			if position > #order then
				order = shuffled(#Config.Music.tracks)
				position = 1
			end
			player.SoundId = "rbxassetid://" .. Config.Music.tracks[order[position]]
			player:Play()
			local waited = 0
			while not player.IsLoaded and waited < LOAD_TIMEOUT do
				waited += task.wait(0.5)
			end
			if player.IsLoaded then
				player.Ended:Wait()
			end
		end
	end)
end

return Musique
