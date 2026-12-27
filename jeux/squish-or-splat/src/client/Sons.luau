-- Les sons : effets et musique. Chaque famille (Config.SoundChannels) a son groupe, dont le joueur règle le volume.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Sons = {}

local LOAD_TIMEOUT = 10 -- secondes avant de passer un morceau qui ne se charge pas

local function group(name: string): SoundGroup
	local made = Instance.new("SoundGroup")
	made.Name = name
	made.Volume = 0 -- muet tant que les réglages du joueur ne sont pas arrivés
	made.Parent = SoundService
	return made
end

-- Les morceaux passent l'un après l'autre, dans un ordre mélangé, sans fin
local function playMusic(target: SoundGroup)
	local tracks = table.clone(Config.Music.tracks)
	if #tracks == 0 then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "MusiqueDeFond"
	sound.Volume = Config.Music.volume
	sound.SoundGroup = target
	sound.Parent = SoundService
	while true do
		Random.new():Shuffle(tracks)
		for _, track in tracks do
			sound.SoundId = "rbxassetid://" .. track
			sound:Play()
			local waited = 0
			while not sound.IsLoaded and waited < LOAD_TIMEOUT do
				waited += task.wait(0.5)
			end
			if sound.IsLoaded then
				sound.Ended:Wait()
			end
		end
	end
end

function Sons.start(ctx: any)
	local groups: { [string]: SoundGroup } = {}
	for _, channel in Config.SoundChannels do
		groups[channel] = group("Sons_" .. channel)
	end
	ctx.onSettings(function(settings)
		for channel, target in groups do
			target.Volume = if ctx.settingsReady then settings[channel] else 0
		end
	end)
	local sounds: { [string]: Sound } = {}
	local last: { [string]: number } = {}
	-- name : clé de Config.Sounds. pitch : hauteur en plus du réglage
	function ctx.sound(name: string, pitch: number?)
		local info = Config.Sounds[name]
		local now = os.clock()
		if now - (last[name] or 0) < info.gap then
			return
		end
		last[name] = now
		local sound = sounds[name]
		if not sound then
			sound = Instance.new("Sound")
			sound.Name = name
			sound.SoundId = info.id
			sound.Volume = info.volume
			sound.SoundGroup = groups[info.channel]
			sound.Parent = SoundService
			sounds[name] = sound
		end
		sound.PlaybackSpeed = info.pitch * (pitch or 1)
		sound:Play()
	end
	-- Chargés d'avance : le premier écrasement doit s'entendre
	for name, info in Config.Sounds do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = info.id
		sound.Volume = info.volume
		sound.SoundGroup = groups[info.channel]
		sound.Parent = SoundService
		sounds[name] = sound
	end
	UI.onPress(function()
		ctx.sound("click")
	end)
	task.spawn(playMusic, groups.music)
end

return Sons
