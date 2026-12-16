-- Les sons du jeu : effets (clics, récolte, gains, bruits de pas) et musique de fond. Chaque famille a son
-- groupe, dont le volume suit les curseurs du menu Réglages.
local Players = game:GetService("Players")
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
local function playMusic(music: SoundGroup)
	local tracks = table.clone(Config.Music.tracks)
	if #tracks == 0 then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "MusiqueDeFond"
	sound.Volume = Config.Music.volume
	sound.SoundGroup = music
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
	local groups = { music = group("Musique"), effects = group("Effets") }
	ctx.onSettings(function(settings)
		for channel, target in groups do
			target.Volume = if ctx.settingsReady then settings.master * settings[channel] else 0
		end
	end)

	local sounds: { [string]: Sound } = {}
	local last: { [string]: number } = {}
	-- name : clé de Config.Sounds
	function ctx.sound(name: string)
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
			sound.PlaybackSpeed = info.pitch
			sound.SoundGroup = groups.effects
			sound.Parent = SoundService
			sounds[name] = sound
		end
		sound:Play()
	end

	UI.onPress(function()
		ctx.sound("click")
	end)
	ctx.onEvent("harvest", function()
		ctx.sound("harvest")
	end)
	ctx.onEvent("notify", function(_, _, tone)
		if tone == "good" then
			ctx.sound("good")
		end
	end)
	ctx.onEvent("bag", function()
		ctx.sound("good")
	end)
	for _, kind in { "levelUp", "bought" } do
		ctx.onEvent(kind, function()
			ctx.sound("level")
		end)
	end

	-- Pas, sauts et chutes des personnages : des effets comme les autres
	local function listen(character: Model)
		local function tune(instance: Instance)
			if instance:IsA("Sound") then
				instance.SoundGroup = groups.effects
			end
		end
		character.DescendantAdded:Connect(tune)
		for _, instance in character:GetDescendants() do
			tune(instance)
		end
	end
	local function watch(player: Player)
		player.CharacterAdded:Connect(listen)
		if player.Character then
			listen(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	task.spawn(playMusic, groups.music)
end

return Sons
