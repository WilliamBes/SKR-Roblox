-- Boutique en Robux : un onglet pour les achats temporaires, un pour les game passes.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local FenetreBoutique = {}

local WIDTH = 600
local EMOJIS: { [string]: string } = {
	Boost = "⚡",
	CashPack = "💰",
	MeteorShower = "☄️",
	DoubleCash = "✨",
	AutoCollect = "🧲",
	LuckyMeteors = "🍀",
}

function FenetreBoutique.new(fenetres, tr: (string, { any }?) -> string, isOwned: (string) -> boolean)
	local player = Players.LocalPlayer
	local window = fenetres.create(tr("ui_shop"), WIDTH, 390, UI.Colors.gold)
	local passButtons: { [string]: Fenetres.Action } = {}

	local pages: { Frame } = {}
	local tabs: { Fenetres.Action } = {}
	local tabNames = { tr("ui_tab_boosts"), tr("ui_tab_passes") }
	local function show(index: number)
		for i, page in pages do
			page.Visible = i == index
			tabs[i].set(tabNames[i], if i == index then UI.Colors.orange else UI.Colors.grey)
		end
	end

	local function page(keys: { string }, catalog, isPass: boolean)
		local frame = UI.make("Frame", {
			Position = UDim2.fromOffset(0, 92),
			Size = UDim2.new(1, 0, 1, -92),
			BackgroundTransparency = 1,
			Parent = window.face,
		})
		table.insert(pages, frame)
		local width = (WIDTH - 20 - 10 * (#keys - 1)) / #keys
		for i, key in keys do
			local item = catalog[key]
			local prefix = if isPass then "pass_" else "product_"
			local card = Fenetres.card(frame, UDim2.fromOffset(10 + (i - 1) * (width + 10), 0), UDim2.fromOffset(width, 280))
			UI.text({ Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 56), Text = EMOJIS[key] or "🎁", Parent = card })
			UI.text({ Position = UDim2.fromOffset(8, 70), Size = UDim2.new(1, -16, 0, 28), Text = tr(prefix .. key), TextColor3 = UI.Colors.cash, Parent = card })
			local desc = UI.text({
				Position = UDim2.fromOffset(10, 104),
				Size = UDim2.new(1, -20, 0, 102),
				Text = tr(prefix .. key .. "_desc"),
				TextWrapped = true,
				Parent = card,
			})
			UI.make("UITextSizeConstraint", { MaxTextSize = 22, Parent = desc })
			-- Contour plus fin : le texte est petit
			local outline = desc:FindFirstChildOfClass("UIStroke") :: UIStroke
			outline.Thickness = 1.5

			local available = item.id ~= 0
			local buy = Fenetres.action(card, UDim2.new(0, 10, 1, -60), UDim2.new(1, -20, 0, 46), UI.Colors.grey, function()
				if not available then
					return
				end
				if isPass then
					if not isOwned(key) then
						MarketplaceService:PromptGamePassPurchase(player, item.id)
					end
				else
					MarketplaceService:PromptProductPurchase(player, item.id)
				end
			end)
			buy.set(if available then tr("ui_buy") else tr("ui_soon"), if available then UI.Colors.green else UI.Colors.grey)
			if available then
				-- Affiche le prix réel en Robux
				task.spawn(function()
					local ok, info = pcall(function()
						return MarketplaceService:GetProductInfo(item.id, if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product)
					end)
					if ok and info and info.PriceInRobux and not (isPass and isOwned(key)) then
						buy.set("R$ " .. info.PriceInRobux, UI.Colors.green)
					end
				end)
			end
			if isPass then
				passButtons[key] = buy
			end
		end
	end
	page(Config.ProductOrder, Config.Products, false)
	page(Config.GamePassOrder, Config.GamePasses, true)

	for i = 1, 2 do
		tabs[i] = Fenetres.action(window.face, UDim2.fromOffset(WIDTH / 2 - 195 + (i - 1) * 200, 40), UDim2.fromOffset(190, 40), UI.Colors.grey, function()
			show(i)
		end)
		tabs[i].button.Name = "Onglet" .. i
	end
	show(1)

	return {
		window = window,
		refresh = function()
			for key, b in passButtons do
				if isOwned(key) then
					b.set(tr("ui_owned"), UI.Colors.grey)
				end
			end
		end,
	}
end

return FenetreBoutique
