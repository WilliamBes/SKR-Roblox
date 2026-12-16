-- Repères posés sur la ferme : le texte des boutons d'achat au sol et le niveau au-dessus de chaque
-- bâtiment. Le serveur marque les pièces (tags « BoutonAchat » et « Niveau »).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Panneaux = require(script.Parent.Panneaux)
local UI = require(script.Parent.Composants)

local Reperes = {}

local CATEGORY = Color3.fromRGB(255, 220, 70)
local PRICE = Color3.fromRGB(140, 255, 150)
local TOO_EXPENSIVE = Color3.fromRGB(255, 92, 80) -- ce qu'on ne peut pas acheter maintenant
local WHITE = Color3.new(1, 1, 1)

-- Taille en studs : le texte grossit quand on s'approche
local function billboard(part: Instance, width: number, height: number, above: number, far: number): BillboardGui
	return UI.make("BillboardGui", {
		Name = "Repere",
		Size = UDim2.fromScale(width, height),
		StudsOffsetWorldSpace = Vector3.new(0, above, 0),
		MaxDistance = far,
		AlwaysOnTop = true,
		Parent = part,
	})
end

-- Catégorie, nom, description et prix, au-dessus d'un bouton au sol
-- Renvoie la fonction à appeler quand l'argent du joueur change
local function purchase(ctx: any, pad: any): (number) -> ()
	local size = Config.Pads.label
	local gui = billboard(pad, size.width, size.height, size.above, 90)
	local function line(y: number, height: number, color: Color3): TextLabel
		return UI.text({ Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, height), Text = "", TextColor3 = color, Parent = gui })
	end
	local category = line(0, 0.17, CATEGORY)
	local name = line(0.17, 0.33, UI.Colors.cream)
	local info = line(0.5, 0.21, WHITE)
	local price = line(0.72, 0.28, PRICE)

	local money = 0
	local function write()
		local key = pad:GetAttribute("Key")
		category.Text = string.upper(ctx.tr("cat_" .. pad:GetAttribute("Category")))
		name.Text = ctx.tr("name_" .. key)
		info.Text = ctx.tr("info_" .. key)
		local amount = Marche.money(pad:GetAttribute("Price"))
		local building = pad:GetAttribute("NeedBuilding")
		if pad:GetAttribute("Soon") then
			price.Text = amount .. "  🔨 " .. ctx.tr("ui_soon")
			price.TextColor3 = CATEGORY
		elseif building then
			price.Text = amount .. "  🔒 " .. ctx.tr("ui_needLevel", { ctx.tr("name_" .. building), pad:GetAttribute("NeedLevel") })
			price.TextColor3 = TOO_EXPENSIVE
		else
			price.Text = amount
			price.TextColor3 = if money + 1e-9 >= pad:GetAttribute("Price") then PRICE else TOO_EXPENSIVE
		end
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

-- Nom du bâtiment, niveau et barre d'expérience
local function level(ctx: any, anchor: any)
	local gui = billboard(anchor, 12, 3.2, 0, 140)
	local title = UI.text({ Size = UDim2.fromScale(1, 0.64), Text = "", TextColor3 = UI.Colors.cream, Parent = gui })
	local bar = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.fromScale(0.62, 0.22),
		BackgroundColor3 = UI.Colors.chip,
		Parent = gui,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local fill = UI.make("Frame", {
		BackgroundColor3 = UI.Colors.green,
		Parent = bar,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })

	local function write()
		title.Text = ctx.tr("name_" .. anchor:GetAttribute("Building")) .. " · " .. ctx.tr("ui_level", { anchor:GetAttribute("Level") })
		fill.Size = UDim2.fromScale(anchor:GetAttribute("Progress") or 0, 1)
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
		ctx.message(ctx.tr("msg_levelUp", { ctx.tr("name_" .. building), reached }), "good")
	end)
	ctx.onEvent("bought", function(key: string)
		ctx.message(ctx.tr("msg_bought", { ctx.tr("name_" .. key) }), "good")
	end)
end

return Reperes
