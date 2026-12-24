-- L'index, dans le menu : chaque objet du jeu dans chaque rareté. Une ombre et « ?? » tant que la ferme ne l'a pas obtenu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cadeaux = require(ReplicatedStorage.Shared.Cadeaux)
local Config = require(ReplicatedStorage.Shared.Config)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreIndex = {}

local WIDTH, HEIGHT = 660, 440
local LEFT, TOP = 22, 44
local HEAD = 96 -- largeur de la colonne des raretés
local TONES = { "go", "info", "sel" }

-- Dessine la fenêtre. Renvoie de quoi l'accorder à l'état du joueur
local function draw(window: Fenetres.Window, ctx: any): (any) -> ()
	local face = window.face
	local count = UI.text({ Position = UDim2.fromOffset(24, 10), Size = UDim2.new(1, -48, 0, 26), Max = 19, TextColor3 = UI.Colors.ink, Text = "", Parent = face })
	local width = (WIDTH - LEFT * 2 - HEAD + 8) / #Config.ItemOrder
	local height = 100
	local cells: { [string]: { { card: Frame, icon: Frame, mystery: TextLabel, name: TextLabel, price: UI.Pill } } } = {}
	local rarities: { UI.Pill } = {}
	for rarity = 1, #Config.Rarities do
		local y = TOP + (rarity - 1) * (height + 8)
		rarities[rarity] = UI.pill({ Position = UDim2.fromOffset(LEFT, y + height / 2 - 16), Size = UDim2.fromOffset(HEAD - 10, 32), Max = 14, Parent = face }, "", TONES[rarity])
		for i, item in Config.ItemOrder do
			local card = Fenetres.card(face, UDim2.fromOffset(LEFT + HEAD + (i - 1) * width, y), UDim2.fromOffset(width - 8, height))
			cells[item] = cells[item] or {}
			cells[item][rarity] = {
				card = card,
				icon = UI.emoji(card, Config.Items[item].icon, UDim2.new(0.5, 0, 0, 34), 46),
				mystery = UI.text({ Position = UDim2.new(0.5, -20, 0, 20), Size = UDim2.fromOffset(40, 30), Max = 26, ZIndex = 9, Text = "?", Parent = card }),
				name = UI.text({ Position = UDim2.fromOffset(4, 58), Size = UDim2.new(1, -8, 0, 18), Max = 15, TextColor3 = UI.Colors.ink, Text = "??", Parent = card }),
				price = UI.pill({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 76), Size = UDim2.fromOffset(80, 20), Max = 13, Parent = card }, "", "dark", UI.Colors.cash),
			}
		end
	end

	return function(state)
		local found, total = 0, 0
		for rarity, pill in rarities do
			pill.set(ctx.tr("rarity_" .. Config.Rarities[rarity].key))
		end
		for item, list in cells do
			for rarity, cell in list do
				local known = Cadeaux.known(state, item, rarity)
				total += 1
				found += if known then 1 else 0
				UI.setEmoji(cell.icon, Config.Items[item].icon, if known then nil else UI.Colors.trackEdge)
				cell.mystery.Visible = not known
				cell.name.Text = if known then ctx.tr("item_" .. item) else "??"
				cell.price.frame.Visible = known
				cell.price.set(Marche.money(Config.Items[item].price * Config.Rarities[rarity].price))
				cell.card.BackgroundColor3 = if known then UI.Tones[TONES[rarity]][1]:Lerp(Color3.new(1, 1, 1), 0.65) else UI.Tones.card[2]
			end
		end
		count.Text = ctx.tr("index_count", { found, total })
	end
end

function FenetreIndex.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.lazy("Index", "index_title", "📖", WIDTH, HEIGHT, "info", draw)
	ctx.addButton("Index", "📖", "index_title", "info", function()
		fenetres.toggle(window)
	end)
	ctx.onEvent("discovered", function(item: string, rarity: number)
		ctx.message(ctx.tr("msg_discovered", { ctx.tr("item_" .. item), ctx.tr("rarity_" .. Config.Rarities[rarity].key) }), "gift", Config.Items[item].icon)
	end)
end

return FenetreIndex
