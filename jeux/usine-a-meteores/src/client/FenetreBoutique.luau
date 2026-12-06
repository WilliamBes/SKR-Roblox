-- Boutique en Robux : un onglet pour les achats temporaires, un pour les game passes.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Regles = require(ReplicatedStorage.Shared.Regles)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local FenetreChances = require(script.Parent.FenetreChances)

local FenetreBoutique = {}

local WIDTH = 660
local ICONS: { [string]: string } = {
	Boost = "bolt",
	CashPack = "cashbag",
	MeteorShower = "meteor",
	DoubleCash = "coins",
	AutoCollect = "magnet",
	LuckyMeteors = "clover",
	FastWalk = "speed",
}

type Entry = { button: Fenetres.Action, isPass: boolean, available: boolean, price: string? }

-- Valeur de la Pluie de météores pour le joueur : minutes de revenu promises et argent estimé
local function showerDescription(tr: (string, { any }?) -> string, state): string
	local shower = Config.MeteorShower
	local rebirths, upgrades = state.rebirths or 0, state.upgrades or {}
	local _, total = Regles.shower(
		shower.count,
		shower.legendaries,
		Config.rarity("Légendaire").multiplier,
		Config.averageRarity(rebirths),
		Config.meteorValue(upgrades.MeteorValue or 0),
		shower.incomeMinutes,
		Config.estimatedIncome(upgrades, rebirths)
	)
	return tr("product_MeteorShower_desc", { shower.count, shower.legendaries, shower.incomeMinutes, Format.number(math.floor(total * (state.multiplier or 1))) })
end

-- getState : dernier état reçu du serveur (passes, rebirths, randomRestricted)
function FenetreBoutique.new(fenetres, tr: (string, { any }?) -> string, getState: () -> any)
	local player = Players.LocalPlayer
	local window = fenetres.create(tr("ui_shop"), WIDTH, 390, UI.Colors.gold)
	local entries: { [string]: Entry } = {}
	local showerLabel: TextLabel? = nil -- description de la Pluie de météores, mise à jour avec l’état du joueur

	local pages: { Frame } = {}
	local tabs: { Fenetres.Action } = {}
	local tabNames = { tr("ui_tab_boosts"), tr("ui_tab_passes") }
	local currentTab = 1
	local function show(index: number)
		currentTab = index
		for i, page in pages do
			page.Visible = i == index
			tabs[i].set(tabNames[i], if i == index then UI.Colors.orange else UI.Colors.grey)
			tabs[i].button.Visible = true
		end
	end

	local chances = FenetreChances.new(window.face, tr, getState, function()
		show(currentTab)
	end)

	-- Achat coupé pour ce joueur (tirages aléatoires payants, voir Config.RandomItems)
	local function blocked(key: string): boolean
		return Config.RandomItems.blocked[key] == true and getState().randomRestricted ~= false
	end

	local function paint(key: string)
		local entry = entries[key]
		if not entry.available then
			entry.button.set(tr("ui_soon"), UI.Colors.grey)
		elseif blocked(key) then
			entry.button.set(tr("ui_unavailable"), UI.Colors.grey)
		elseif entry.isPass and getState().passes[key] then
			entry.button.set(tr("ui_owned"), UI.Colors.grey)
		else
			entry.button.set(entry.price or tr("ui_buy"), UI.Colors.green)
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
			local hasOdds = Config.RandomItems.odds[key] == true
			local card = Fenetres.card(frame, UDim2.fromOffset(10 + (i - 1) * (width + 10), 0), UDim2.fromOffset(width, 292))
			UI.icon(card, ICONS[key] or "gifts", UDim2.new(0.5, 0, 0, 38), 62)
			UI.text({ Position = UDim2.fromOffset(8, 70), Size = UDim2.new(1, -16, 0, 28), Text = tr(prefix .. key), TextColor3 = UI.Colors.cash, Parent = card })
			local desc = UI.text({
				Position = UDim2.fromOffset(10, 104),
				Size = UDim2.new(1, -20, 0, if hasOdds then 78 else 114),
				Text = if key == "MeteorShower" then showerDescription(tr, getState()) else tr(prefix .. key .. "_desc"),
				TextWrapped = true,
				Parent = card,
			})
			UI.make("UITextSizeConstraint", { MaxTextSize = 22, Parent = desc })
			if key == "MeteorShower" then
				showerLabel = desc
			end
			-- Contour plus fin : le texte est petit
			local outline = desc:FindFirstChildOfClass("UIStroke") :: UIStroke
			outline.Thickness = 1.5

			if hasOdds then
				local odds = Fenetres.action(card, UDim2.fromOffset(10, 184), UDim2.new(1, -20, 0, 36), UI.Colors.blue, function()
					for j, other in pages do
						other.Visible = false
						tabs[j].button.Visible = false
					end
					chances.open(key, tr(prefix .. key))
				end)
				odds.button.Name = "Chances" .. key
				odds.set(tr("ui_odds"), UI.Colors.blue)
			end

			local available = item.id ~= 0
			local buy = Fenetres.action(card, UDim2.new(0, 10, 1, -60), UDim2.new(1, -20, 0, 46), UI.Colors.grey, function()
				if not available or blocked(key) then
					return
				end
				if isPass then
					if not getState().passes[key] then
						MarketplaceService:PromptGamePassPurchase(player, item.id)
					end
				else
					MarketplaceService:PromptProductPurchase(player, item.id)
				end
			end)
			buy.button.Name = "Acheter" .. key
			entries[key] = { button = buy, isPass = isPass, available = available, price = nil }
			paint(key)
			if available then
				-- Affiche le prix réel en Robux
				task.spawn(function()
					local ok, info = pcall(function()
						return MarketplaceService:GetProductInfo(item.id, if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product)
					end)
					if ok and info and info.PriceInRobux then
						entries[key].price = "R$ " .. info.PriceInRobux
						paint(key)
					end
				end)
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

	-- La boutique se rouvre toujours sur ses articles
	window.frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.frame.Visible then
			chances.close()
			show(currentTab)
		end
	end)

	return {
		window = window,
		refresh = function()
			for key in entries do
				paint(key)
			end
			if showerLabel then
				showerLabel.Text = showerDescription(tr, getState())
			end
			chances.refresh()
		end,
	}
end

return FenetreBoutique
