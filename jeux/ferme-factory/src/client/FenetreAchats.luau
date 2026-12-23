-- La boutique en Robux, dans le menu : passes permanents à gauche, boosts à droite. Elle ne s'ouvre jamais seule. Le prix
-- vient de Roblox ; un article qui n'est pas en vente reste caché, et le bouton aussi quand il n'y a rien à vendre.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Achats = require(ReplicatedStorage.Shared.Achats)
local Config = require(ReplicatedStorage.Shared.Config)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreAchats = {}

local WIDTH, HEIGHT = 760, 440
local COLUMN = 350
local ROW = 74
local ROBUX = utf8.char(0xE002) -- symbole du Robux dans les polices de Roblox

type Item = { card: Frame, buy: Fenetres.Action, price: number?, pass: string? }

-- Le prix si l'article est en vente, sinon nil. Dans Studio, un article pas encore créé montre son prix conseillé.
local function priceOf(item: any, kind: Enum.InfoType): number?
	if item.id == 0 then
		return if RunService:IsStudio() then item.price else nil
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(item.id, kind)
	end)
	return if ok and info.IsForSale then info.PriceInRobux else nil
end

function FenetreAchats.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.create("Achats", ctx.tr("robux_title"), "⚡", WIDTH, HEIGHT, "purple")
	local face = window.face
	local button = ctx.addButton("Achats", "⚡", "robux_title", "purple", function()
		fenetres.toggle(window)
	end)
	button.Visible = false
	UI.note({ Position = UDim2.new(0, 20, 1, -34), Size = UDim2.new(1, -40, 0, 22), Max = 16, TextColor3 = UI.Colors.ink, Text = ctx.tr("shop_hint"), Parent = face })

	local items: { Item } = {}
	local function refresh()
		for _, item in items do
			local mine = item.pass ~= nil and ctx.state ~= nil and Achats.has(ctx.state, item.pass)
			if mine then
				item.buy.set(ctx.tr("shop_owned"), "card")
			else
				item.buy.set(ROBUX .. " " .. (item.price or "…"), "go")
			end
		end
	end

	-- Une colonne : son titre et ses cartes, rangées quand leur prix arrive
	local function column(x: number, title: string, order: { string }, list: any, kind: Enum.InfoType, prefix: string, isPass: boolean, note: string?)
		UI.text({ Position = UDim2.fromOffset(x + 4, 10), Size = UDim2.fromOffset(COLUMN - 8, 26), Max = 21, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr(title), Parent = face })
		local shown = 0
		for _, key in order do
			local info = list[key]
			local card = Fenetres.card(face, UDim2.fromOffset(x, 0), UDim2.fromOffset(COLUMN, ROW - 8))
			card.Visible = false
			UI.emoji(card, info.icon, UDim2.new(0, 34, 0.5, 0), 44)
			UI.text({ Position = UDim2.fromOffset(64, 6), Size = UDim2.fromOffset(170, 22), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr(prefix .. key), Parent = card })
			local minutes = if info.seconds then { info.seconds / 60 } else nil
			UI.note({ Position = UDim2.fromOffset(64, 28), Size = UDim2.fromOffset(170, 34), Max = 14, TextWrapped = true, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr(prefix .. key .. "_text", minutes), Parent = card })
			local item: Item
			local buy = Fenetres.action(card, UDim2.new(1, -108, 0.5, -20), UDim2.fromOffset(98, 38), "go", function()
				if info.id == 0 or (item.pass and Achats.has(ctx.state, item.pass)) then
					return
				end
				if isPass then
					MarketplaceService:PromptGamePassPurchase(ctx.player, info.id)
				else
					MarketplaceService:PromptProductPurchase(ctx.player, info.id)
				end
			end, 18)
			buy.button.Name = "Acheter_" .. key
			item = { card = card, buy = buy, pass = if isPass then key else nil }
			table.insert(items, item)
			task.spawn(function()
				item.price = priceOf(info, kind)
				if item.price then
					card.Position = UDim2.fromOffset(x, 42 + shown * ROW)
					card.Visible = true
					shown += 1
					button.Visible = true
					refresh()
				end
			end)
		end
		if note then
			UI.note({ Position = UDim2.fromOffset(x, 42 + #order * ROW), Size = UDim2.fromOffset(COLUMN, 22), Max = 15, TextColor3 = UI.Colors.ink, Text = ctx.tr(note), Parent = face })
		end
	end
	column(20, "shop_passes", Config.PassOrder, Config.Passes, Enum.InfoType.GamePass, "pass_", true)
	column(20 + COLUMN + 20, "shop_boosts", Config.ProductOrder, Config.Products, Enum.InfoType.Product, "boost_", false, "boost_time")
	ctx.onState(refresh)
end

return FenetreAchats
