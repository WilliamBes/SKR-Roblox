-- Repères posés sur la ferme : le texte des boutons d'achat au sol, le logo et le niveau au-dessus de chaque
-- bâtiment. Le serveur marque les pièces (tags « BoutonAchat » et « Niveau »).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Progression = require(ReplicatedStorage.Shared.Progression)
local Semences = require(ReplicatedStorage.Shared.Semences)
local Flottant = require(script.Parent.Flottant)
local Panneaux = require(script.Parent.Panneaux)
local UI = require(script.Parent.Composants)

local Reperes = {}

local WIDTH = 250
local LOGO = 64 -- côté du logo d'un bâtiment
local LINES = 56 -- hauteur de ce qui s'écrit dessous : nom, niveau, barre d'expérience
local WHITE = Color3.new(1, 1, 1)
-- Dessin d'un achat qui n'est pas un bâtiment, par achat puis par catégorie
local ICONS = { keeper = "🐔", porter = "📦", courier = "triporteur", stall = "etal", employee = "👷", conveyor = "⚙️" }

local function iconOf(key: string): string
	return Config.BuildingIcons[key] or ICONS[key] or ICONS[Progression.button(Config, key).category]
end

-- Dessin, nom, description et prix, au-dessus d'un bouton au sol : seulement pour qui s'approche
-- Renvoie la fonction à appeler quand l'argent du joueur change
local function purchase(ctx: any, pad: any): (number) -> ()
	local outline = UI.Colors.outline
	local root = Flottant.new(pad, "Repere", WIDTH, 170, Config.Pads.labelAbove - 1.5, Config.Pads.labelReach).root
	UI.emoji(root, iconOf(pad:GetAttribute("Key")), UDim2.new(0.5, 0, 0, 30), 60)
	local name = UI.text({ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 29), Max = 24, Parent = root })
	local info = UI.note({ Position = UDim2.fromOffset(0, 91), Size = UDim2.new(1, 0, 0, 22), Max = 17, TextColor3 = WHITE, Outline = outline, Parent = root })
	local tag = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), BackgroundTransparency = 1, Parent = root })
	local face = UI.surface(tag, "go", 20)
	local price = UI.text({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 1, -16), Max = 22, Tone = "go", Parent = face })

	local money = 0
	local function write()
		local key = pad:GetAttribute("Key")
		name.Text = ctx.tr("name_" .. key)
		info.Text = ctx.tr("info_" .. key)
		local building = pad:GetAttribute("NeedBuilding")
		local text, tone, color = Marche.money(pad:GetAttribute("Price")), "go", UI.Colors.cash
		if pad:GetAttribute("Soon") then
			text, tone, color = ctx.tr("ui_soon"), "off", nil
		elseif building then
			text, tone, color = text .. " · " .. ctx.tr("ui_needLevel", { ctx.tr("name_" .. building), pad:GetAttribute("NeedLevel") }), "off", nil
		elseif money + 1e-9 < pad:GetAttribute("Price") then
			tone, color = "off", UI.Colors.poor
		end
		price.Text = text
		UI.recolor(tag, tone)
		UI.paint(price, color or UI.onTone(tone), UI.Tones[tone][4])
		tag.Size = UDim2.fromOffset(math.clamp((utf8.len(text) or #text) * 12 + 34, 100, WIDTH), 40)
	end
	pad.AttributeChanged:Connect(write)
	write()
	local forget = ctx.onLanguage(write)
	pad.Destroying:Once(forget)
	return function(newMoney: number)
		if newMoney ~= money then
			money = newMoney
			write()
		end
	end
end

-- Logo du bâtiment, dès une distance moyenne ; son nom, son niveau et sa barre d'expérience, seulement pour qui s'approche
local function level(ctx: any, anchor: any)
	local label = Flottant.new(anchor, "Repere", 290, LOGO + LINES, 0, Config.Pads.logoReach, false, Config.Pads.logoFull)
	local logo = UI.emoji(label.root, Config.BuildingLogos[anchor:GetAttribute("Building")], UDim2.new(0.5, 0, 1, -LOGO / 2), LOGO)
	local root = UI.make("CanvasGroup", { Position = UDim2.fromOffset(0, LOGO), Size = UDim2.fromOffset(290, LINES), BackgroundTransparency = 1, Parent = label.root })
	Flottant.approach(label, root, logo, UDim2.new(0.5, 0, 0, LOGO / 2 - 4), UDim2.new(0.5, 0, 1, -LOGO / 2), Config.Pads.levelReach, function()
		return anchor:GetAttribute("Approach") or anchor.Position
	end)
	local title = UI.text({ Size = UDim2.fromOffset(206, 31), Max = 25, TextXAlignment = Enum.TextXAlignment.Right, Parent = root })
	local tag = UI.pill({ Position = UDim2.fromOffset(216, 2), Size = UDim2.fromOffset(70, 27), Max = 16, Parent = root }, "", "go")
	local bar = UI.bar(root, UDim2.fromOffset(35, 38), UDim2.fromOffset(220, 14), "go", true)
	local function write()
		title.Text = ctx.tr("name_" .. anchor:GetAttribute("Building"))
		tag.set(ctx.tr("ui_level", { anchor:GetAttribute("Level") }))
		bar.set(anchor:GetAttribute("Progress") or 0)
	end
	anchor.AttributeChanged:Connect(write)
	write()
	anchor.Destroying:Once(ctx.onLanguage(write))
end

function Reperes.start(ctx: any)
	local function watch(tag: string, draw: (any) -> ())
		Panneaux.watch(tag, function(part)
			if part:IsA("BasePart") and not part:FindFirstChild("Repere") then
				draw(part)
			end
		end)
	end
	-- Le prix passe au rouge ou au vert dès que l'argent du joueur change
	local prices: { [Instance]: (number) -> () } = {}
	watch("BoutonAchat", function(pad)
		local update = purchase(ctx, pad)
		prices[pad] = update
		pad.Destroying:Once(function()
			prices[pad] = nil
		end)
		if ctx.state then
			update(ctx.state.money)
		end
	end)
	ctx.onState(function(state)
		for _, update in prices do
			update(state.money)
		end
	end)
	watch("Niveau", function(anchor)
		level(ctx, anchor)
	end)

	ctx.onEvent("levelUp", function(building: string, reached: number)
		-- Une nouvelle culture vaut mieux que des améliorations
		local crop = if building == "field" then Semences.opened(Config, reached - 1, reached) else nil
		local opened = if ctx.state then Progression.unlocked(Config, ctx.state, building, reached) else 0
		ctx.banner(Config.BuildingIcons[building], ctx.tr("msg_levelUp", { ctx.tr("name_" .. building), reached }), if crop then ctx.tr("crop_new", { ctx.tr("item_" .. crop) }) elseif opened > 0 then ctx.tr("level_unlocked", { opened }) else nil)
		-- Le niveau du personnage ouvre aussi la vente de véhicules
		if building == "player" and ctx.state then
			for _, kind in Garage.unlocked(Config, ctx.state, reached) do
				ctx.message(ctx.tr("msg_vehicleSale", { ctx.tr("name_" .. kind) }), "goal", Config.Vehicles[kind].icon)
			end
		end
	end)
	ctx.onEvent("bought", function(key: string)
		ctx.message(ctx.tr("msg_bought", { ctx.tr("name_" .. key) }), "build", iconOf(key))
	end)
end

return Reperes
