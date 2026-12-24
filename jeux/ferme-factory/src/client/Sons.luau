-- Les sons du jeu : effets (clics, gestes, gains, bruits de pas), musique et ambiance (oiseaux, vent, poules, pluie). Chaque famille a son
-- groupe, dont le volume suit les curseurs du menu Réglages.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Relief = require(ReplicatedStorage.Shared.Relief)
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

-- La radio : les morceaux passent dans l'ordre, puis recommencent, et chacun s'éteint pendant que le suivant monte. Le premier est
-- tiré au sort, pour ne pas toujours commencer par le même. Renvoie de quoi passer au suivant.
local function radio(target: SoundGroup): () -> ()
	local settings = Config.Music
	local hurried = false

	-- Le morceau suivant se charge pendant que l'autre joue : pas de blanc entre les deux
	local function load(rank: number): Sound
		local sound = Instance.new("Sound")
		sound.Name = "Radio"
		sound.SoundId = "rbxassetid://" .. settings.tracks[rank].id
		sound.Volume = 0
		sound.SoundGroup = target
		sound.Parent = SoundService
		task.spawn(function()
			ContentProvider:PreloadAsync({ sound })
		end)
		return sound
	end
	-- Amène le son à ce volume. Sinus d'un côté, cosinus de l'autre : sa force reste la même pendant tout le fondu. À chaque
	-- battement et non par TweenService, qui s'arrête quand la fenêtre du jeu est réduite
	local gliding: { [Sound]: RBXScriptConnection } = {}
	local function glide(sound: Sound, volume: number, seconds: number, after: (() -> ())?)
		if gliding[sound] then
			gliding[sound]:Disconnect()
		end
		local from, done = sound.Volume, 0
		gliding[sound] = RunService.Heartbeat:Connect(function(dt)
			done = math.min(1, done + dt / seconds)
			local part = if volume > from then math.sin(done * math.pi / 2) else 1 - math.cos(done * math.pi / 2)
			sound.Volume = from + (volume - from) * part
			if done == 1 then
				gliding[sound]:Disconnect()
				gliding[sound] = nil
				if after then
					after()
				end
			end
		end)
	end

	task.spawn(function()
		local rank = Random.new():NextInteger(1, #settings.tracks)
		local ready = load(rank)
		local fade = settings.fade
		while true do
			local sound, track = ready, settings.tracks[rank]
			rank = rank % #settings.tracks + 1
			ready = load(rank)
			sound:Play()
			local waited = 0
			while not sound.IsLoaded and waited < LOAD_TIMEOUT do
				waited += task.wait(0.5)
			end
			if sound.IsLoaded then
				glide(sound, settings.volume * track.level, fade)
				hurried = false
				repeat
					task.wait(0.1)
				until hurried or not sound.IsPlaying or sound.TimePosition >= track.seconds
			end
			fade = if hurried then settings.skip else settings.fade
			glide(sound, 0, fade, function()
				sound:Destroy()
			end)
		end
	end)
	return function()
		hurried = true
	end
end

-- Un fond en boucle, à l'endroit donné
local function loop(name: string, info: any, target: SoundGroup, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. info.id
	sound.Volume = info.volume
	sound.PlaybackSpeed = info.pitch or 1
	sound.Looped = true
	sound.SoundGroup = target
	sound.Parent = parent
	return sound
end

-- Un bruit qui vient d'une pièce du monde : on ne l'entend que de près
local function near(name: string, info: any, target: SoundGroup, part: BasePart): Sound
	local sound = loop(name, info, target, part)
	sound.RollOffMode = Enum.RollOffMode.Linear
	sound.RollOffMinDistance = info.near
	sound.RollOffMaxDistance = info.range
	return sound
end

-- Oiseaux et vent partout, poules près des poulaillers, eau près de la fontaine, des cascades et de la rivière, et la pluie
-- quand elle tombe
local function playAmbience(target: SoundGroup)
	local settings = Config.Ambience
	local birds = loop("Oiseaux", settings.birds, target, SoundService)
	local wind = loop("Vent", settings.wind, target, SoundService)
	local rain = loop("BruitPluie", settings.rain, target, SoundService)
	rain.Volume = 0
	birds:Play()
	wind:Play()
	local info = TweenInfo.new(settings.fade)
	local function weather()
		local wet = workspace:GetAttribute("Pluie") == true
		if wet then
			rain:Play()
		end
		TweenService:Create(rain, info, { Volume = if wet then settings.rain.volume else 0 }):Play()
		TweenService:Create(birds, info, { Volume = settings.birds.volume * (if wet then settings.hush else 1) }):Play()
	end
	workspace:GetAttributeChangedSignal("Pluie"):Connect(weather)
	if workspace:GetAttribute("Pluie") then
		weather()
	end

	for tag, voice in { Caquet = settings.hens, Fontaine = settings.fountain, Cascade = settings.falls } do
		local function place(source: Instance)
			local part = if source:IsA("BasePart") then source else source:FindFirstChildWhichIsA("BasePart", true) or source:WaitForChild("Part", 5)
			if part then
				near(tag, voice, target, part):Play()
			end
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(place)
		for _, source in CollectionService:GetTagged(tag) do
			task.spawn(place, source)
		end
	end

	-- La rivière fait le tour de la carte : elle s'entend d'autant plus qu'on approche de sa rive
	local river = loop("Riviere", settings.river, target, SoundService)
	river.Volume = 0
	river:Play()
	task.spawn(function()
		local before = 0
		while true do
			local at = workspace.CurrentCamera.Focus.Position
			local volume = settings.river.volume * math.clamp(1 - Relief.terre(Config, at.X, at.Z) / settings.river.range, 0, 1)
			if math.abs(volume - before) > 0.003 then
				before = volume
				TweenService:Create(river, TweenInfo.new(0.5), { Volume = volume }):Play()
			end
			task.wait(0.5)
		end
	end)
end

function Sons.start(ctx: any)
	local groups = { music = group("Musique"), effects = group("Effets"), ambience = group("Ambiance") }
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

	-- info : une entrée de Config.Ambience ; part : d'où vient le bruit. Il reste à le lancer
	function ctx.near(name: string, info: any, part: BasePart): Sound
		return near(name, info, groups.ambience, part)
	end

	UI.onPress(function()
		ctx.sound("click")
	end)
	-- Bruit de l'outil que le serveur vient d'accepter
	ctx.onEvent("gesture", function(tool: string)
		ctx.sound(tool)
	end)
	-- Caisse prise ou posée
	local crates: number? = nil
	ctx.onState(function(state)
		if crates and crates ~= #state.carried then
			ctx.sound("crate")
		end
		crates = #state.carried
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
	for _, kind in { "levelUp", "bought", "vehicleBought" } do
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

	-- Passe au morceau suivant
	ctx.nextTrack = radio(groups.music)
	task.spawn(playAmbience, groups.ambience)
end

return Sons
