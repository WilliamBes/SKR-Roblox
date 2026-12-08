-- Interface du joueur : argent, améliorations, rebirth, boutique, annonces et effets.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Liens = require(ReplicatedStorage.Commun.Liens)
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local T = require(ReplicatedStorage.Shared.T)
local UI = require(script.Parent.Composants)
local Hud = require(script.Parent.Hud)
local PanneauAmeliorations = require(script.Parent.PanneauAmeliorations)
local Fenetres = require(script.Parent.Fenetres)
local FenetreBonus = require(script.Parent.FenetreBonus)
local FenetreBoutique = require(script.Parent.FenetreBoutique)
local FenetreFamiliers = require(script.Parent.FenetreFamiliers)
local FenetreRebirth = require(script.Parent.FenetreRebirth)
local FenetreReglages = require(script.Parent.FenetreReglages)
local Aimant = require(script.Parent.Aimant)
local Musique = require(script.Parent.Musique)
local MeteoresSpeciaux = require(script.Parent.MeteoresSpeciaux)
local BarreGeant = require(script.Parent.BarreGeant)
local AnimationOeuf = require(script.Parent.AnimationOeuf)

local player = Players.LocalPlayer

-- Traduit un texte dans la langue du joueur (détectée automatiquement par Roblox)
local function tr(key: string, args: { any }?): string
	return T:get(player.LocaleId, key, args)
end
local camera = workspace.CurrentCamera

local COLORS = {
	panel = Color3.fromRGB(28, 24, 40),
	panelLight = Color3.fromRGB(48, 42, 66),
	accent = Color3.fromRGB(255, 140, 40),
	green = Color3.fromRGB(70, 200, 110),
	grey = Color3.fromRGB(90, 90, 100),
	gold = Color3.fromRGB(255, 210, 60),
	text = Color3.new(1, 1, 1),
}

-- Volumes réglés par le joueur (menu Réglages), de 0 à 1 : « master » et un par son de Config.Sounds
local volumes: { [string]: number } = {}
local soundCache: { [string]: Sound } = {}
local function playSound(name: string)
	local info = Config.Sounds[name]
	if not info then
		return
	end
	local sound = soundCache[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.SoundId = info.id
		sound.Volume = info.volume or 0.5
		sound.PlaybackSpeed = info.pitch or 1
		sound.Parent = SoundService
		soundCache[name] = sound
	end
	sound.Volume = (info.volume or 0.5) * (volumes.master or 1) * (volumes[name] or 1)
	SoundService:PlayLocalSound(sound)
end

local state = {
	cash = 0,
	rebirths = 0,
	upgrades = {},
	boostRemaining = 0,
	multiplier = 1,
	passiveIncome = 0,
	passes = {},
	passesOff = {} :: { [string]: boolean }, -- passes coupés par le joueur
	speed = { boostRemaining = 0 },
	friendBonus = 0,
	randomRestricted = true, -- tant que le serveur n'a pas répondu
}
local boostEndsAt = 0

------------------------------------------------------------------------------
-- Petites fonctions pour construire l'interface
------------------------------------------------------------------------------
local make, corner, stroke = UI.make, UI.corner, UI.stroke

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or COLORS.text
	props.TextScaled = if props.TextScaled == nil then true else props.TextScaled
	return make("TextLabel", props, { make("UIStroke", { Thickness = 1.5, Transparency = 0.3 }) })
end

local function popIn(frame: GuiObject)
	local scale = frame:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = frame })
	scale.Scale = 0.8
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

------------------------------------------------------------------------------
-- Écran principal
------------------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "Interface",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Agrandit ou réduit tout selon la taille de l'écran (téléphone, tablette, PC)
local uiScale = make("UIScale", { Parent = gui })
local function rescale()
	local size = camera.ViewportSize
	uiScale.Scale = math.clamp(math.min(size.X / 1100, size.Y / 650), 0.55, 1.2)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

-- Argent en haut et boutons à gauche (construits dans Hud)
local hud = Hud.top(gui)
local side = Hud.side(gui)
local top = hud.frame
-- Boost et combo : posés sous l'argent, mais derrière les fenêtres (l'argent, lui, reste devant)
local underTop = make("Frame", {
	AnchorPoint = top.AnchorPoint,
	Position = top.Position,
	Size = top.Size,
	BackgroundTransparency = 1,
	ZIndex = 0,
	Parent = gui,
})
top:GetPropertyChangedSignal("Position"):Connect(function()
	underTop.Position = top.Position
end)
local boostLabel = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 6),
	Size = UDim2.fromOffset(300, 30),
	Text = "",
	TextColor3 = COLORS.accent,
	Visible = false,
	Parent = underTop,
})

-- Combo en cours, sous la boîte d'argent : le multiplicateur et une jauge du temps restant
local comboLabel = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 40),
	Size = UDim2.fromOffset(200, 30),
	Text = "",
	TextColor3 = COLORS.gold,
	Visible = false,
	Parent = underTop,
})
local comboBar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 2),
	Size = UDim2.fromOffset(120, 6),
	BackgroundColor3 = COLORS.gold,
	BorderSizePixel = 0,
	Parent = comboLabel,
}, { corner(3) })
local comboTween: Tween? = nil

local function showCombo(multiplier: number)
	if comboTween then
		comboTween:Cancel()
	end
	comboLabel.Visible = multiplier > 1
	comboLabel.Text = tr("ui_combo", { string.format("%.2f", multiplier) })
	comboBar.Size = UDim2.fromOffset(120, 6)
	local tween = TweenService:Create(comboBar, TweenInfo.new(Config.Combo.window, Enum.EasingStyle.Linear), {
		Size = UDim2.fromOffset(0, 6),
	})
	tween.Completed:Connect(function(playbackState)
		if playbackState == Enum.PlaybackState.Completed then
			comboLabel.Visible = false
		end
	end)
	comboTween = tween
	tween:Play()
end

-- Panneau des améliorations à droite
local refresh -- défini plus bas
local openRebirth: () -> () -- défini avec les fenêtres
local upgradeNames = {}
for _, key in Config.UpgradeOrder do
	upgradeNames[key] = tr("upgrade_" .. key)
end
local upgrades = PanneauAmeliorations.new(
	gui,
	{ title = tr("ui_upgrades"), max = tr("ui_max"), names = upgradeNames },
	function(key: string, amount: number | string)
		remotes.Action:FireServer("upgrade", key, amount)
		playSound("buy")
	end,
	function()
		openRebirth()
	end
)
upgrades.onAmountChanged(function()
	refresh()
end)

-- Fenêtres et boutique
local fenetres = Fenetres.new(gui)
local rebirthWindow = FenetreRebirth.new(fenetres, tr, function()
	remotes.Action:FireServer("rebirth")
end)
function openRebirth()
	fenetres.toggle(rebirthWindow.window)
end
top.ZIndex = 7 -- l'argent reste lisible au-dessus des fenêtres
local shop = FenetreBoutique.new(fenetres, tr, function()
	return state
end)
side.big(1, "shop", tr("ui_shop"), UI.Colors.gold, function()
	fenetres.toggle(shop.window)
end)
local bonus = FenetreBonus.new(fenetres, tr)
hud.multiplierButton.Activated:Connect(function()
	fenetres.toggle(bonus.window)
end)

-- Teinte de l'écran selon le monde du joueur
local worldSky = make("ColorCorrectionEffect", { Name = "Monde", Parent = game:GetService("Lighting") })

------------------------------------------------------------------------------
-- Mise à jour de l'affichage
------------------------------------------------------------------------------
function refresh()
	hud.cash.Text = Format.number(state.cash) .. " $"
	hud.multiplier.Text = "x" .. string.format("%g", math.floor(state.multiplier * 100) / 100)
	local info = {}
	if state.passiveIncome > 0 then
		table.insert(info, tr("ui_income", { Format.number(state.passiveIncome) }))
	end
	if state.friendBonus > 0 then
		table.insert(info, tr("ui_friend_bonus", { math.floor(state.friendBonus * 100 + 0.5) }))
	end
	hud.setInfo(table.concat(info, "  ·  "))

	local worldIndex = Config.worldIndex(state.rebirths)
	local worldName = tr("world_" .. Config.Worlds[worldIndex].key)
	local nextWorld = Config.Worlds[worldIndex + 1]
	worldSky.TintColor = Config.Worlds[worldIndex].tint
	if nextWorld then
		hud.world.Text = tr("ui_world_next", { worldName, nextWorld.rebirths })
	else
		hud.world.Text = tr("ui_world", { worldName })
	end

	local buyAmount = upgrades.amount()
	for _, key in Config.UpgradeOrder do
		local level = state.upgrades[key] or 0
		local levelText = tr("ui_level_only", { level })
		if key == "Magnet" then
			-- La portée en studs, pour savoir ce que chaque niveau apporte
			levelText ..= " · " .. UI.emoji("magnet") .. string.format("%.1f", Config.magnetRadius(level))
		end
		if level >= Config.Upgrades[key].max then
			upgrades.setUpgrade(key, levelText, tr("ui_max"), false)
		else
			local count, cost = Config.upgradeBulk(key, level, state.cash, buyAmount, state.rebirths)
			if count == 0 then
				-- « Max » sans assez d'argent : montre le prix du prochain niveau
				count, cost = 1, Config.upgradeCost(key, level, state.rebirths)
			end
			local price = Format.number(cost) .. " $"
			upgrades.setUpgrade(key, levelText, if buyAmount == 1 then price else "x" .. count .. "\n" .. price, state.cash >= cost)
		end
	end

	local rebirthCost = Config.rebirthCost(state.rebirths)
	local nextBonus = Config.rebirthMultiplier(state.rebirths + 1)
	upgrades.setRebirth(
		tr("ui_rebirth_title", { tostring(nextBonus) }),
		math.clamp(state.cash / rebirthCost, 0, 1),
		Format.number(math.min(state.cash, rebirthCost)) .. " / " .. Format.number(rebirthCost) .. " $",
		state.cash >= rebirthCost
	)

	shop.refresh()
	bonus.refresh(state)
	rebirthWindow.refresh(state)
end

local lastMagnetLevel: number? = nil
remotes.State.OnClientEvent:Connect(function(newState)
	state = newState
	boostEndsAt = os.clock() + (newState.boostRemaining or 0)
	refresh()
	-- Aimant amélioré : le disque montre la nouvelle portée (pas au premier état reçu)
	local magnetLevel = newState.upgrades.Magnet or 0
	if lastMagnetLevel and magnetLevel > lastMagnetLevel then
		Aimant.show(Config.magnetRadius(magnetLevel), Config.Magnet.showSeconds)
	end
	lastMagnetLevel = magnetLevel
end)

task.spawn(function()
	while true do
		local remaining = boostEndsAt - os.clock()
		boostLabel.Visible = remaining > 0
		if remaining > 0 then
			boostLabel.Text = tr("ui_boost", { Config.Boost.multiplier, Format.time(remaining) })
		end
		task.wait(0.5)
	end
end)

-- Tempête : compte à rebours et ciel teinté (le serveur publie les heures de début et de fin)
local stormSky = make("ColorCorrectionEffect", { Name = "Tempete", Parent = game:GetService("Lighting") })
task.spawn(function()
	local wasActive = false
	while true do
		local now = workspace:GetServerTimeNow()
		local left = (ReplicatedStorage:GetAttribute("StormEndsAt") or 0) - now
		local active = left > 0
		if active then
			hud.storm.Text = tr("ui_storm_active", { Format.time(left) })
			hud.storm.TextColor3 = COLORS.gold
		else
			hud.storm.Text = tr("ui_storm_in", { Format.time(math.max(0, (ReplicatedStorage:GetAttribute("StormNextAt") or now) - now)) })
			hud.storm.TextColor3 = COLORS.text
		end
		if active ~= wasActive then
			wasActive = active
			TweenService:Create(stormSky, TweenInfo.new(2), {
				TintColor = if active then Color3.fromRGB(255, 190, 170) else Color3.new(1, 1, 1),
				Saturation = if active then 0.25 else 0,
			}):Play()
		end
		task.wait(0.5)
	end
end)

------------------------------------------------------------------------------
-- Effets : « +X $ » flottant, impacts, annonces
------------------------------------------------------------------------------
local RARITY_COLORS, RARITY_RINGS = {}, {}
for _, r in Config.Rarities do
	RARITY_COLORS[r.key] = r.color
	RARITY_RINGS[r.key] = r.ring
end

local effectsFolder = make("Folder", { Name = "EffetsLocaux", Parent = workspace })

remotes.Collected.OnClientEvent:Connect(function(amount: number, position: Vector3, rarity: string, combo: number)
	showCombo(combo)
	local anchor = make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Transparency = 1,
		Size = Vector3.one,
		Position = position,
		Parent = effectsFolder,
	})
	local billboard = make("BillboardGui", {
		Size = UDim2.fromOffset(200, 50),
		AlwaysOnTop = true,
		Parent = anchor,
	})
	local text = label({
		Size = UDim2.fromScale(1, 1),
		Text = "+" .. Format.number(amount) .. " $",
		TextColor3 = RARITY_COLORS[rarity] or COLORS.gold,
		Parent = billboard,
	})
	TweenService:Create(anchor, TweenInfo.new(1), { Position = position + Vector3.new(0, 6, 0) }):Play()
	TweenService:Create(text, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.1)
	playSound("collect")
end)

remotes.Impact.OnClientEvent:Connect(function(position: Vector3, rarity: string)
	local ring = make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.Neon,
		Color = RARITY_COLORS[rarity] or COLORS.accent,
		Size = Vector3.new(0.3, 2, 2),
		CFrame = CFrame.new(position.X, position.Y - 1.5, position.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Parent = effectsFolder,
	})
	local big = RARITY_RINGS[rarity]
	TweenService:Create(ring, TweenInfo.new(0.5), { Size = Vector3.new(0.3, big, big), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.6)
	local character0 = player.Character
	local root0 = character0 and character0:FindFirstChild("HumanoidRootPart")
	if root0 and (root0.Position - position).Magnitude < 60 then
		playSound("impact")
	end

	-- Petite secousse de caméra si l'impact est proche
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and (root.Position - position).Magnitude < 40 and rarity ~= "Commun" then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			task.spawn(function()
				for _ = 1, 6 do
					humanoid.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * 0.8
					task.wait(0.03)
				end
				humanoid.CameraOffset = Vector3.zero
			end)
		end
	end
end)

local banner = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 210),
	Size = UDim2.fromOffset(700, 50),
	Text = "",
	Visible = false,
	Parent = gui,
})
-- Jamais plus large que l'écran (téléphone tenu à la verticale)
local function fitBanner()
	banner.Size = UDim2.fromOffset(math.min(700, (camera.ViewportSize.X - 16) / uiScale.Scale), 50)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	task.defer(fitBanner) -- après la mise à jour de l'échelle
end)
fitBanner()
local bannerToken = 0
remotes.Announce.OnClientEvent:Connect(function(key: string, args: { any }, kind: string)
	bannerToken += 1
	local token = bannerToken
	banner.Text = tr(key, args)
	banner.TextColor3 = kind == "legendary" and COLORS.gold or Color3.fromRGB(200, 150, 255)
	banner.Visible = true
	popIn(banner)
	task.delay(4, function()
		if bannerToken == token then
			banner.Visible = false
		end
	end)
end)


------------------------------------------------------------------------------
-- Notifications (en bas de l'écran)
------------------------------------------------------------------------------
local toastHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -118), -- juste au-dessus de l'objectif en cours
	Size = UDim2.fromOffset(600, 200),
	BackgroundTransparency = 1,
	ZIndex = 10, -- par-dessus les fenêtres
	Parent = gui,
}, {
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 10),
	}),
})

local TOAST_COLORS = {
	reward = UI.Colors.green,
	error = Color3.fromRGB(230, 60, 75),
	info = UI.Colors.panel,
}

local shownToasts: { Frame } = {}

local function toast(message: string, kind: string)
	local frame = make("Frame", { Size = UDim2.fromOffset(520, 46), BackgroundTransparency = 1, Parent = toastHolder })
	local face = UI.surface(frame, TOAST_COLORS[kind] or TOAST_COLORS.info, 20)
	UI.text({ Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 1, -14), Text = message, Parent = face })
	popIn(frame)
	-- En rafale, les plus anciennes disparaissent pour ne pas couvrir l'écran
	table.insert(shownToasts, frame)
	if #shownToasts > Config.Toasts.max then
		local oldest = table.remove(shownToasts, 1) :: Frame
		oldest:Destroy()
	end
	task.delay(Config.Toasts.seconds, function()
		local index = table.find(shownToasts, frame)
		if index then
			table.remove(shownToasts, index)
			frame:Destroy()
		end
	end)
	if kind == "reward" then
		playSound("reward")
	end
end
remotes.Notify.OnClientEvent:Connect(function(key: string, args: { any }, kind: string)
	toast(tr(key, args), kind)
end)

------------------------------------------------------------------------------
-- Objectif en cours (en bas au centre : le haut à gauche est pris par le chat Roblox)
------------------------------------------------------------------------------
local function questDescription(quest): string
	if quest.type == "collect" then
		return tr(quest.number == 1 and "quest_walk" or "quest_collect", { quest.target })
	elseif quest.type == "upgrade" then
		local name = tr("upgrade_" .. quest.key)
		if quest.key == "Refinery" and quest.target == 1 then
			return tr("quest_build_refinery")
		elseif quest.target == 1 then
			return tr("quest_upgrade", { name })
		end
		return tr("quest_upgrade_level", { name, quest.target })
	elseif quest.type == "earned" then
		return tr("quest_earned", { Format.number(quest.target) })
	elseif quest.type == "hatch" then
		return tr("quest_hatch")
	end
	return tr("quest_rebirth")
end

local questFrame = make("Frame", {
	Name = "Objectif",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(340, 96),
	ZIndex = 0, -- les fenêtres passent par-dessus
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
local questFace = UI.surface(questFrame, UI.Colors.panel, 22, 0.85)
local questTitle = UI.text({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 24), Text = "", TextColor3 = Color3.fromRGB(150, 255, 170), Parent = questFace })
local questText = UI.text({ Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 28), Text = "", Parent = questFace })
local barBack = make("Frame", { Position = UDim2.fromOffset(14, 66), Size = UDim2.new(1, -28, 0, 22), BackgroundColor3 = UI.Colors.dark, ZIndex = 2, Parent = questFace }, { corner(11) })
local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.Colors.green, Parent = barBack }, { corner(11) })
local barText = UI.text({ Position = UDim2.fromOffset(4, 2), Size = UDim2.new(1, -8, 1, -4), Text = "", Parent = barBack })

-- Flèche lumineuse vers le météore le plus proche pendant le premier objectif
local beam = make("Beam", {
	Color = ColorSequence.new(COLORS.gold),
	Width0 = 0.6,
	Width1 = 0.6,
	FaceCamera = true,
	LightEmission = 1,
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	TextureMode = Enum.TextureMode.Static,
	TextureSpeed = 2,
	Enabled = false,
	Parent = workspace.Terrain,
})
local beamStart = make("Attachment", { Parent = workspace.Terrain })
local beamEnd = make("Attachment", { Parent = workspace.Terrain })
beam.Attachment0 = beamStart
beam.Attachment1 = beamEnd

local currentQuest = nil
local currentPlot: Model? = nil

task.spawn(function()
	while true do
		task.wait(0.2)
		local active = false
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local meteors = currentPlot and currentPlot:FindFirstChild("Meteores")
		if currentQuest and currentQuest.type == "collect" and currentQuest.number == 1 and root and meteors then
			local best, bestDistance = nil, math.huge
			for _, meteor in meteors:GetChildren() do
				if meteor:IsA("BasePart") and meteor:GetAttribute("Landed") then
					local d = (meteor.Position - root.Position).Magnitude
					if d < bestDistance then
						best, bestDistance = meteor, d
					end
				end
			end
			if best then
				active = true
				beamStart.WorldPosition = root.Position - Vector3.new(0, 2, 0)
				beamEnd.WorldPosition = best.Position
			end
		end
		beam.Enabled = active
	end
end)

-- Fait clignoter le bouton d'amélioration demandé par l'objectif
local pulse = 0
task.spawn(function()
	while true do
		task.wait(0.05)
		pulse += 0.05
		for _, key in Config.UpgradeOrder do
			local highlighted = currentQuest and currentQuest.type == "upgrade" and currentQuest.key == key
			upgrades.highlight(key, if highlighted then 4 + math.sin(pulse * 6) * 2 else nil)
		end
	end
end)

------------------------------------------------------------------------------
-- Boutons à gauche : Boutique, Cadeaux, Codes
------------------------------------------------------------------------------
-- Cadeaux
local gifts = fenetres.create(tr("ui_gifts_title"), 600, 320, UI.Colors.green)

local giftButton = side.big(3, "gifts", tr("ui_gifts"), UI.Colors.green, function()
	fenetres.toggle(gifts)
end)
local giftBadge = label({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -4, 0, 4),
	Size = UDim2.fromOffset(30, 30),
	BackgroundTransparency = 0,
	BackgroundColor3 = Color3.fromRGB(230, 40, 60),
	Text = "",
	Visible = false,
	ZIndex = 4,
	Parent = giftButton,
})
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = giftBadge })

local giftCells = {}
local giftPreviews = {} -- aperçu du gain de chaque cadeau, mis à jour avec l'état du joueur
local giftsClaimed = {}
local sessionBase = os.clock()
for i, gift in Config.Gifts do
	local width = (580 - 8 * (#Config.Gifts - 1)) / #Config.Gifts
	local card = Fenetres.card(gifts.face, UDim2.fromOffset(10 + (i - 1) * (width + 8), 50), UDim2.fromOffset(width, 250))
	local icon = UI.icon(card, "gifts", UDim2.new(0.5, 0, 0, 46), 76)
	UI.text({ Position = UDim2.fromOffset(6, 88), Size = UDim2.new(1, -12, 0, 26), Text = tr("ui_minutes", { gift.minutes }), Parent = card })
	local reward = UI.text({ Position = UDim2.fromOffset(4, 118), Size = UDim2.new(1, -8, 0, 30), Text = "", TextColor3 = UI.Colors.cash, Parent = card })
	if gift.boostSeconds then
		UI.text({ Position = UDim2.fromOffset(4, 152), Size = UDim2.new(1, -8, 0, 22), Text = "⚡x" .. Config.Boost.multiplier .. " " .. Format.time(gift.boostSeconds), Parent = card })
	end
	giftPreviews[i] = { card = card, icon = icon, reward = reward, egg = nil :: string? }
	giftCells[i] = Fenetres.action(card, UDim2.new(0, 6, 1, -62), UDim2.new(1, -12, 0, 48), UI.Colors.grey, function()
		remotes.Action:FireServer("claimGift", i)
	end)
end

task.spawn(function()
	while true do
		local elapsed = os.clock() - sessionBase
		local ready = 0
		for i, gift in Config.Gifts do
			local b = giftCells[i]
			local remaining = gift.minutes * 60 - elapsed
			if giftsClaimed[i] then
				b.set(tr("ui_opened"), UI.Colors.grey)
			elseif remaining <= 0 then
				b.set(tr("ui_open"), UI.Colors.green)
				ready += 1
			else
				b.set(Format.time(remaining), UI.Colors.grey)
			end
		end
		giftBadge.Visible = ready > 0
		giftBadge.Text = tostring(ready)
		task.wait(0.5)
	end
end)

-- Codes
-- Avec un lien Discord (Liens.discord), la fenêtre est plus haute : champ à copier sous le bouton
local hasDiscord = Liens.discord ~= ""
local codes = fenetres.create(tr("ui_codes"), 420, if hasDiscord then 300 else 210, UI.Colors.orange)
local codeBox = make("TextBox", {
	Position = UDim2.fromOffset(20, 50),
	Size = UDim2.new(1, -40, 0, 56),
	BackgroundColor3 = UI.Colors.chip,
	TextColor3 = COLORS.text,
	PlaceholderText = tr("ui_code_placeholder"),
	Font = Enum.Font.FredokaOne,
	TextScaled = true,
	ClearTextOnFocus = false,
	Text = "",
	ZIndex = 2,
	Parent = codes.face,
}, { corner(16), stroke(UI.Colors.dark, 3) })
local redeem = Fenetres.action(codes.face, if hasDiscord then UDim2.fromOffset(20, 116) else UDim2.new(0, 20, 1, -80), UDim2.new(1, -40, 0, 56), UI.Colors.green, function()
	if codeBox.Text ~= "" then
		remotes.Action:FireServer("code", codeBox.Text)
		codeBox.Text = ""
	end
end)
redeem.set(tr("ui_redeem"), UI.Colors.green)
if hasDiscord then
	UI.text({ Position = UDim2.fromOffset(20, 188), Size = UDim2.new(1, -40, 0, 30), Text = tr("ui_discord_text"), TextWrapped = true, Parent = codes.face })
	-- Lecture seule : le joueur sélectionne le lien pour le copier (Roblox ne sait pas ouvrir de lien)
	make("TextBox", {
		Name = "LienDiscord",
		Position = UDim2.fromOffset(20, 224),
		Size = UDim2.new(1, -40, 0, 48),
		BackgroundColor3 = UI.Colors.chip,
		TextColor3 = UI.Colors.cash,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
		TextEditable = false,
		ClearTextOnFocus = false,
		Text = Liens.discord,
		ZIndex = 2,
		Parent = codes.face,
	}, { corner(16), stroke(UI.Colors.dark, 3) })
end
side.small(1, tr("ui_codes"), UI.Colors.orange, function()
	fenetres.toggle(codes)
end)

-- Familiers
local lastExpeditionSlots: number? = nil
local petsWindow = FenetreFamiliers.new(fenetres, tr, function(action: string, key: any?, amount: any?)
	remotes.Action:FireServer(action, key, amount)
end, function()
	toast(tr("exp_ready"), "reward")
end)
local petsButton = side.big(2, "pets", tr("ui_pets"), UI.Colors.purple, function()
	fenetres.toggle(petsWindow.window)
end)

-- Fait clignoter le bouton Familiers pendant l'objectif du premier œuf
local petsOutline = (petsButton:FindFirstChild("Face") :: Frame):FindFirstChildOfClass("UIStroke") :: UIStroke
task.spawn(function()
	while true do
		task.wait(0.05)
		local highlighted = currentQuest ~= nil and currentQuest.type == "hatch"
		petsOutline.Color = if highlighted then UI.Colors.gold else UI.Colors.dark
		petsOutline.Thickness = if highlighted then 4 + math.sin(os.clock() * 6) * 2 else 3
	end
end)

remotes.WorldUnlocked.OnClientEvent:Connect(function(worldKey: string)
	toast(tr("msg_world_unlocked", { tr("world_" .. worldKey) }), "reward")
end)

local hatching = AnimationOeuf.new(gui, tr, playSound)
-- Plusieurs œufs ouverts d'un coup arrivent en rafale : on les regroupe en une seule animation
local hatchedPets: { string } = {}
remotes.Hatched.OnClientEvent:Connect(function(petKey: string, eggKey: string)
	table.insert(hatchedPets, petKey)
	if #hatchedPets == 1 then
		task.delay(0.15, function()
			local pets = hatchedPets
			hatchedPets = {}
			hatching.play(eggKey, pets)
		end)
	end
end)

-- Inviter des amis (fenêtre d'invitation de Roblox)
side.small(2, tr("ui_invite"), UI.Colors.blue, function()
	local ok, canInvite = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and canInvite then
		local options = Instance.new("ExperienceInviteOptions")
		options.PromptMessage = tr("ui_invite_prompt", { Config.Invite.inviter.incomeMinutes, Config.Invite.maxPerDay, math.floor(Config.Friends.bonusPerFriend * 100 + 0.5) })
		pcall(function()
			SocialService:PromptGameInvite(player, options)
		end)
	end
end)

-- Index des familiers et des météores, depuis l'écran principal
side.small(3, tr("ui_index"), UI.Colors.gold, function()
	fenetres.toggle(petsWindow.index.window)
end)

-- Retour à l'usine
side.small(5, UI.emoji("home"), UI.Colors.green, function()
	remotes.Action:FireServer("goHome")
end)

-- Pass Vitesse : le bouton n'apparaît que si le joueur le possède, et active ou coupe la vitesse x2
local speedButton = side.small(6, UI.emoji("speed"), UI.Colors.green, function()
	local on = state.passesOff.FastWalk == true
	remotes.Action:FireServer("setPass", "FastWalk", on)
	toast(tr("msg_speed_state", { Config.Speed.passMultiplier, if on then "ON" else "OFF" }), "info")
end)
speedButton.Visible = false

-- Réglages : volumes des sons, vitesse et remise à zéro
local settings = FenetreReglages.new(fenetres, tr, function(action: string, key: any?, amount: any?)
	remotes.Action:FireServer(action, key, amount)
end, function(key: string, value: number)
	volumes[key] = value
	Musique.setVolumes(volumes.master or 1, volumes.music or 1)
end)
Musique.start()
MeteoresSpeciaux.start()
side.small(4, UI.emoji("settings"), UI.Colors.blue, function()
	fenetres.toggle(settings.window)
end)

remotes.State.OnClientEvent:Connect(function(newState)
	speedButton.Visible = newState.passes ~= nil and newState.passes.FastWalk == true
	UI.recolor(speedButton, if newState.passesOff.FastWalk then UI.Colors.grey else UI.Colors.green)
	settings.refresh(newState)
end)

------------------------------------------------------------------------------
-- Récompense quotidienne (s'ouvre toute seule)
------------------------------------------------------------------------------
local daily = fenetres.create(tr("ui_daily_title"), 420, 350, UI.Colors.gold)
UI.icon(daily.face, "gifts", UDim2.new(0.5, 0, 0, 74), 80)
local dailyText = UI.text({ Position = UDim2.fromOffset(20, 116), Size = UDim2.new(1, -40, 0, 130), Text = "", TextWrapped = true, Parent = daily.face })
local claim = Fenetres.action(daily.face, UDim2.new(0, 20, 1, -80), UDim2.new(1, -40, 0, 58), UI.Colors.green, function()
	remotes.Action:FireServer("claimDaily")
	fenetres.close()
end)
claim.set(tr("ui_claim"), UI.Colors.green)
local dailyShown = false

-- Gains hors ligne : ajoutés à la récompense quotidienne, sinon dans leur propre fenêtre
local offline = fenetres.create(tr("ui_offline_title"), 420, 300, UI.Colors.blue)
UI.icon(offline.face, "cashbag", UDim2.new(0.5, 0, 0, 74), 80)
local offlineText = UI.text({ Position = UDim2.fromOffset(20, 116), Size = UDim2.new(1, -40, 0, 80), Text = "", TextWrapped = true, Parent = offline.face })
local offlineOk = Fenetres.action(offline.face, UDim2.new(0, 20, 1, -80), UDim2.new(1, -40, 0, 58), UI.Colors.green, function()
	fenetres.close()
end)
offlineOk.set("OK", UI.Colors.green)
local offlineShown = false

------------------------------------------------------------------------------
-- Mise à jour avec l'état du serveur
------------------------------------------------------------------------------
remotes.State.OnClientEvent:Connect(function(newState)
	currentPlot = newState.plotModel
	currentQuest = newState.quest
	petsWindow.refresh(newState)
	local expeditionSlots = if newState.expedition then newState.expedition.slots else 0
	if lastExpeditionSlots and expeditionSlots > lastExpeditionSlots then
		toast(tr("exp_slot_new"), "reward")
	end
	lastExpeditionSlots = expeditionSlots

	local quest = newState.quest
	local dailyQuest = if quest then nil else newState.dailyQuest
	local shown = quest or dailyQuest
	questFrame.Visible = shown ~= nil
	if shown then
		if quest then
			if quest.speedSeconds then
				questTitle.Text = tr("ui_quest_speed", { quest.number, quest.total, Config.Speed.boostMultiplier, Format.time(quest.speedSeconds) })
			else
				questTitle.Text = tr("ui_quest", { quest.number, quest.total, Format.number(quest.reward) })
			end
			questText.Text = questDescription(quest)
		else
			questTitle.Text = tr("ui_dailyquest", { dailyQuest.number, dailyQuest.total, Format.number(dailyQuest.reward) })
			questText.Text = tr("dailyquest_" .. dailyQuest.type, { dailyQuest.target })
		end
		local ratio = math.clamp(shown.progress / shown.target, 0, 1)
		TweenService:Create(barFill, TweenInfo.new(0.2), { Size = UDim2.fromScale(ratio, 1) }):Play()
		barText.Text = Format.number(shown.progress) .. " / " .. Format.number(shown.target)
	end

	giftsClaimed = newState.giftsClaimed or {}
	-- Aperçu des gains : argent selon le revenu actuel, ou icône du meilleur œuf débloqué
	for i, gift in Config.Gifts do
		local preview = giftPreviews[i]
		if gift.eggs then
			local eggKey = Config.bestEgg(newState.rebirths)
			if preview.egg ~= eggKey then
				preview.egg = eggKey
				preview.icon:Destroy()
				preview.icon = Fenetres.eggIcon(preview.card, eggKey, UDim2.new(0.5, 0, 0, 46), 76)
				preview.reward.Text = "x" .. gift.eggs .. " 🥚"
			end
		else
			preview.reward.Text = "+" .. Format.number(Config.incomeReward(newState, gift.incomeMinutes, Config.GiftMinimum)) .. " $"
		end
	end
	sessionBase = os.clock() - (newState.sessionElapsed or 0)

	local away = if newState.offlineGain and not offlineShown
		then tr("ui_offline_text", { Format.number(newState.offlineGain) })
		else nil
	offlineShown = offlineShown or away ~= nil

	local offer = newState.daily
	if offer and offer.claimable and not dailyShown then
		dailyShown = true
		local text = tr("ui_daily_text", { offer.streak, Format.number(offer.reward) })
		if offer.bonus > 0 then
			text ..= "\n" .. tr("ui_daily_bonus", { Format.number(offer.bonus) })
		elseif offer.nextBonusDay > 0 then
			text ..= "\n" .. tr("ui_daily_next", { offer.nextBonusDay })
		end
		if offer.saved then
			text ..= "\n" .. tr("ui_daily_saved")
		elseif offer.grace > 0 then
			text ..= "\n" .. tr("ui_daily_grace")
		end
		dailyText.Text = if away then text .. "\n" .. away else text
		fenetres.toggle(daily)
	elseif away then
		offlineText.Text = away
		fenetres.toggle(offline)
	end
end)


------------------------------------------------------------------------------
-- Textes du monde 3D (panneaux des usines, classements) traduits dans ta langue
------------------------------------------------------------------------------
local CollectionService = game:GetService("CollectionService")
------------------------------------------------------------------------------
-- Météore géant : barre de vie et retour à chaque coup (le serveur compte les coups)
------------------------------------------------------------------------------
local function bindGiant(meteor: Instance)
	BarreGeant.bind(meteor, tr("ui_giant"), uiScale.Scale, function()
		playSound("collect")
	end)
end
CollectionService:GetInstanceAddedSignal("MeteoreGeant"):Connect(bindGiant)
for _, meteor in CollectionService:GetTagged("MeteoreGeant") do
	task.spawn(bindGiant, meteor)
end


local function bindPlotLabel(textLabel: Instance)
	if not textLabel:IsA("TextLabel") then
		return
	end
	local function update()
		local owner = textLabel:GetAttribute("Owner")
		textLabel.Text = if owner and owner ~= "" then tr("world_plot_owner", { owner }) else tr("world_plot_free")
	end
	textLabel:GetAttributeChangedSignal("Owner"):Connect(update)
	update()
end

local function bindTranslatedLabel(textLabel: Instance)
	if not textLabel:IsA("TextLabel") then
		return
	end
	local function update()
		local key = textLabel:GetAttribute("TextKey")
		textLabel.Text = if key and key ~= "" then tr(key) else ""
	end
	textLabel:GetAttributeChangedSignal("TextKey"):Connect(update)
	update()
end

CollectionService:GetInstanceAddedSignal("PlotLabel"):Connect(bindPlotLabel)
for _, instance in CollectionService:GetTagged("PlotLabel") do
	bindPlotLabel(instance)
end
CollectionService:GetInstanceAddedSignal("TranslatedLabel"):Connect(bindTranslatedLabel)
for _, instance in CollectionService:GetTagged("TranslatedLabel") do
	bindTranslatedLabel(instance)
end

------------------------------------------------------------------------------
-- Écrans tactiles : laisse libres le joystick (en bas à gauche) et le saut (en bas à droite)
------------------------------------------------------------------------------
if UserInputService.TouchEnabled then
	-- Panneau des améliorations compact : sans titre
	upgrades.layout(true)
	upgrades.frame.AnchorPoint = Vector2.new(1, 1)
	-- Notifications tout en bas, pour ne pas cacher les boutons des fenêtres
	toastHolder.Position = UDim2.new(0.5, 0, 1, -6)

	side.column.AnchorPoint = Vector2.new(0, 1)
	side.forTouch()
	local sideScale = make("UIScale", { Parent = side.column })

	local function layoutAboveControls()
		-- Hauteur occupée par les contrôles tactiles de Roblox (plus grands sur tablette)
		local size = camera.ViewportSize
		local controls = if math.min(size.X, size.Y) <= 500 then 90 else 210
		-- Divisé par l'échelle, car UIScale multiplie aussi les positions en pixels
		local bottom = -(controls + 6) / uiScale.Scale
		upgrades.frame.Position = UDim2.new(1, -10, 1, bottom)
		-- La boîte d'argent monte dans la barre du haut pour dégager la vue, sauf si les boutons
		-- de Roblox, à gauche, la recouvriraient (écran étroit tenu à la verticale)
		local pillLeft = (gui.AbsoluteSize.X - hud.pill.Size.X.Offset * uiScale.Scale) / 2
		local inTopbar = pillLeft >= GuiService.TopbarInset.Min.X
		top.Position = UDim2.new(0.5, 0, 0, if inTopbar then (4 - GuiService:GetGuiInset().Y) / uiScale.Scale else 10)
		side.column.Position = UDim2.new(0, 10, 1, bottom)
		-- Écran très bas : la colonne rétrécit pour rester sous les boutons de Roblox
		local available = gui.AbsoluteSize.Y - controls - 6
		sideScale.Scale = math.min(1, available / (side.column.Size.Y.Offset * uiScale.Scale))
	end
	local function relayout()
		task.defer(layoutAboveControls) -- après la mise à jour de l'échelle
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(relayout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(relayout)
	layoutAboveControls()
end

refresh()
