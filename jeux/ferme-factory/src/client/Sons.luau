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
local FADE = 0.06 -- secondes où un extrait s'éteint, au lieu d'être coupé net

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

-- Un son, à l'endroit donné. id : son adresse ; info : voir Config.Sounds
local function make(name: string, id: string, info: any, target: SoundGroup, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Volume = info.volume
	sound.PlaybackSpeed = info.pitch or 1
	if info.span then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(info.span[1], info.span[2])
	end
	sound.SoundGroup = target
	sound.Parent = parent
	return sound
end

-- Un fond en boucle, ou un bruit qui n'est joué qu'une fois (once)
local function loop(name: string, info: any, target: SoundGroup, parent: Instance): Sound
	local sound = make(name, "rbxassetid://" .. info.id, info, target, parent)
	sound.Looped = not info.once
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

-- Partout : vent, oiseaux le jour, grillons la nuit, la pluie quand elle tombe, la rivière près de sa rive, et le coq au lever
-- du jour. Autour de leur source : poules, fontaine, cascades, ruches, four de la boulangerie et meule du moulin
local function playAmbience(ctx: any, target: SoundGroup)
	local settings = Config.Ambience
	loop("Vent", settings.wind, target, SoundService):Play()
	-- Ceux-ci rejoignent doucement le volume qui convient ; muets, ils s'arrêtent
	local grounds: { [string]: { sound: Sound, level: number } } = {}
	for key, name in { birds = "Oiseaux", crickets = "Grillons", rain = "BruitPluie", river = "Riviere" } do
		grounds[key] = { sound = loop(name, settings[key], target, SoundService), level = 0 }
	end
	local dark = false
	task.spawn(function()
		while true do
			local seconds = task.wait(0.1)
			if ctx.night > 0.9 then
				dark = true
			elseif dark and ctx.night < 0.5 then
				dark = false
				ctx.sound("rooster")
			end
			local wet = workspace:GetAttribute("Pluie") == true
			local calm = if wet then settings.hush else 1
			local at = workspace.CurrentCamera.Focus.Position
			local wanted: { [string]: number } = {
				birds = calm * (1 + (settings.night - 1) * ctx.night),
				crickets = calm * ctx.night,
				rain = if wet then 1 else 0,
				-- Elle fait le tour de la carte : on l'entend d'autant plus qu'on approche de sa rive
				river = math.clamp(1 - Relief.terre(Config, at.X, at.Z) / settings.river.range, 0, 1),
			}
			for key, ground in grounds do
				local step = seconds / settings.fade
				local level = ground.level + math.clamp(wanted[key] - ground.level, -step, step)
				if level ~= ground.level then
					ground.level = level
					ground.sound.Volume = level * settings[key].volume
					ground.sound.Playing = level > 0
				end
			end
		end
	end)

	for tag, voice in { Caquet = settings.hens, Fontaine = settings.fountain, Cascade = settings.falls, Ruche = settings.bees, Four = settings.oven, Meule = settings.mill } do
		local function place(source: Instance)
			-- L'étiquette arrive souvent avant les pièces du modèle : on les attend
			for _ = 1, 50 do
				local part = if source:IsA("BasePart") then source else source:FindFirstChildWhichIsA("BasePart", true)
				if part then
					near(tag, voice, target, part):Play()
					return
				end
				task.wait(0.1)
			end
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(place)
		for _, source in CollectionService:GetTagged(tag) do
			task.spawn(place, source)
		end
	end
end

function Sons.start(ctx: any)
	local groups = { music = group("Musique"), effects = group("Effets"), ambience = group("Ambiance") }
	ctx.onSettings(function(settings)
		for channel, target in groups do
			target.Volume = if ctx.settingsReady then settings.master * settings[channel] else 0
		end
	end)

	-- Les prises d'un son, chacune dans son objet : la suivante ne coupe pas celle d'avant. turn : la dernière jouée ; fades : de
	-- quoi éteindre celles qui sont des extraits
	type Voice = { takes: { Sound }, turn: number, fades: { [Sound]: Tween } }
	local voices: { [string]: Voice } = {}
	local last: { [string]: number } = {}
	local function voiceOf(name: string): Voice
		local voice = voices[name]
		if not voice then
			local info = Config.Sounds[name]
			voice = { takes = {}, turn = 0, fades = {} }
			for i, take in info.takes or { info } do
				voice.takes[i] = make(name, take.id, take, groups.effects, SoundService)
			end
			voices[name] = voice
		end
		return voice
	end
	-- name : clé de Config.Sounds ; part : pour un son qui monte (rise), où on en est de la série, de 0 à 1
	function ctx.sound(name: string, part: number?)
		local info = Config.Sounds[name]
		local now = os.clock()
		if now - (last[name] or 0) < info.gap then
			return
		end
		last[name] = now
		local voice = voiceOf(name)
		voice.turn = voice.turn % #voice.takes + 1
		local sound, take = voice.takes[voice.turn], (info.takes or { info })[voice.turn]
		if info.rise then
			sound.PlaybackSpeed = info.rise[1] + (info.rise[2] - info.rise[1]) * (part or 0)
		end
		if take.span then
			if voice.fades[sound] then
				voice.fades[sound]:Cancel()
			end
			sound.Volume = take.volume
			local seconds = (take.span[2] - take.span[1]) / sound.PlaybackSpeed
			local fade = TweenService:Create(sound, TweenInfo.new(FADE, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, seconds - FADE), { Volume = 0 })
			voice.fades[sound] = fade
			fade:Play()
		end
		sound:Play()
	end
	-- Ceux d'une vente sont chargés d'avance : la première compte autant que les autres
	task.spawn(function()
		local first: { Instance } = {}
		for _, name in { "sale", "till", "coin" } do
			for _, sound in voiceOf(name).takes do
				table.insert(first, sound)
			end
		end
		ContentProvider:PreloadAsync(first)
	end)

	-- info : comme dans Config.Ambience ; part : d'où vient le bruit ; channel : la famille du son, sinon l'ambiance. Il reste à
	-- le lancer
	function ctx.near(name: string, info: any, part: BasePart, channel: string?): Sound
		return near(name, info, (groups :: any)[channel or "ambience"], part)
	end

	UI.onPress(function()
		ctx.sound("click")
	end)
	-- Bruit de l'outil que le serveur vient d'accepter
	ctx.onEvent("gesture", function(tool: string)
		ctx.sound(tool)
	end)
	-- Caisse prise, posée ou complétée
	local crates: number?, objects = nil, 0
	ctx.onState(function(state)
		local held = 0
		for _, crate in state.carried do
			held += crate.n
		end
		if crates and (crates ~= #state.carried or held > objects) then
			ctx.sound("crate")
		end
		crates, objects = #state.carried, held
	end)
	local chain, reapedAt = 0, 0
	ctx.onEvent("harvest", function(labels: { { at: Vector3 } }, byHand: boolean?, golden: number?)
		local info = Config.Sounds.harvest
		if golden then
			ctx.sound("golden")
		end
		if byHand then
			local now = os.clock()
			chain = if now - reapedAt > info.rest then 0 else math.min(chain + 1, info.chain)
			reapedAt = now
			ctx.sound("harvest", chain / info.chain)
		elseif labels[1] and (labels[1].at - workspace.CurrentCamera.CFrame.Position).Magnitude < info.near then
			ctx.sound("harvest")
		end
	end)
	ctx.onEvent("notify", function(key: string, _, tone)
		if key == "msg_sold" then
			ctx.sound("sale")
			ctx.sound("till")
		elseif tone == "good" then
			ctx.sound("good")
		end
	end)
	ctx.onEvent("bag", function()
		ctx.sound("good")
	end)
	for _, kind in { "levelUp", "bought", "vehicleBought", "weather" } do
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
	task.spawn(playAmbience, ctx, groups.ambience)
end

return Sons
