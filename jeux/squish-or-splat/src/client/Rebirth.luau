-- Fenêtre du rebirth : ce qu'on gagne, ce qu'on garde, ce qui repart de zéro.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Presses = require(ReplicatedStorage.Shared.Presses)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)
local Vitrine = require(script.Parent.Vitrine)

local Rebirth = {}

local PREVIEW = 104 -- hauteur de l'aperçu des jouets débloqués
local ROW = 66 -- hauteur d'une ligne
local SHOWN = { 1, 3, 5, 6, 8 } -- raretés montrées ; la dernière reste une silhouette

function Rebirth.start(ctx: any)
	local window = ctx.fenetres.create("RebirthFenetre", ctx.tr("ui_rebirth"), "rebirth", 560, 490 + ROW + PREVIEW, "purple")
	local rows = {}
	for i = 1, 4 do
		local card = Fenetres.card(window.face, UDim2.fromOffset(20, 14 + (i - 1) * ROW), UDim2.fromOffset(520, 58))
		rows[i] = {
			card = card,
			icon = UI.icon(card, "star", UDim2.fromOffset(34, 29), 40),
			text = UI.text({ Position = UDim2.fromOffset(66, 12), Size = UDim2.new(1, -78, 0, 34), Max = if i == 4 then 19 else 24, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card }),
		}
	end
	local preview = Fenetres.card(window.face, UDim2.fromOffset(20, 212 + ROW), UDim2.fromOffset(520, PREVIEW - 6))
	local previewed = 0
	local keeps = UI.note({ Position = UDim2.fromOffset(20, 214), Size = UDim2.fromOffset(520, 26), Max = 17, TextColor3 = UI.Colors.gain, Parent = window.face })
	local loses = UI.note({ Position = UDim2.fromOffset(20, 240), Size = UDim2.fromOffset(520, 26), Max = 17, TextColor3 = UI.Colors.poor, Parent = window.face })
	local bar = UI.bar(window.face, UDim2.fromOffset(30, 278), UDim2.fromOffset(500, 28), "sel")
	local progress = UI.text({ Position = UDim2.fromOffset(30, 281), Size = UDim2.fromOffset(500, 22), Max = 19, ZIndex = 5, Parent = window.face })
	local go = Fenetres.action(window.face, UDim2.fromOffset(110, 322), UDim2.fromOffset(340, 58), "red", function()
		ctx.send("rebirth")
	end, 32)
	go.button.Name = "FaireRebirth"
	local skip = Fenetres.action(window.face, UDim2.fromOffset(150, 388), UDim2.fromOffset(260, 32), "sel", function()
		ctx.buy("rebirth")
	end, 19)

	-- Sans nouvelle famille à montrer, tout remonte et la fenêtre raccourcit
	local function layout(shown: boolean)
		local shift = ROW + (if shown then PREVIEW else 0)
		preview.Visible = shown
		window.frame.Size = UDim2.fromOffset(560, 490 + shift)
		keeps.Position = UDim2.fromOffset(20, 214 + shift)
		loses.Position = UDim2.fromOffset(20, 240 + shift)
		bar.frame.Position = UDim2.fromOffset(30, 278 + shift)
		progress.Position = UDim2.fromOffset(30, 281 + shift)
		go.button.Position = UDim2.fromOffset(110, 322 + shift)
		skip.button.Position = UDim2.fromOffset(150, 388 + shift)
	end

	local function draw()
		local state = ctx.state
		if not state or not window.frame.Visible then
			return
		end
		local nextCount = state.rebirths + 1
		local cost = Economie.rebirthCost(Config, state.rebirths)
		rows[1].text.Text = ctx.tr("rebirth_gain", { 1 + Config.Rebirth.bonus * state.rebirths, 1 + Config.Rebirth.bonus * nextCount })
		UI.setIcon(rows[1].icon, "cash")
		local family = Jouets.Families[Config.FamiliesStart + nextCount]
		rows[2].card.Visible = family ~= nil
		layout(family ~= nil)
		if family then
			local index = Config.FamiliesStart + nextCount
			if previewed ~= index then
				previewed = index
				preview:ClearAllChildren()
				UI.corner(14).Parent = preview
				for i, rarity in SHOWN do
					Vitrine.show(preview, UDim2.fromOffset(8 + (i - 1) * 102, 2), UDim2.fromOffset(96, PREVIEW - 10), index, rarity, false, i == #SHOWN)
				end
			end
			UI.setIcon(rows[2].icon, family.icon)
			rows[2].text.Text = ctx.tr("rebirth_family", { Config.MaxRarity })
		end
		rows[3].card.Visible = nextCount < #Presses
		UI.setIcon(rows[3].icon, "hammer")
		rows[3].text.Text = ctx.tr("rebirth_press")
		-- Niveaux que ce rebirth ouvre
		local after = { rebirths = nextCount }
		UI.setIcon(rows[4].icon, "power")
		rows[4].text.Text = ctx.tr("rebirth_levels", { Economie.cap(Config, after, "power") + 1, Economie.cap(Config, after, "speed") + 1, Economie.cap(Config, after, "shelf") + 1 })
		-- Les lignes absentes ne laissent pas de trou
		local y = 14
		for _, row in rows do
			if row.card.Visible then
				row.card.Position = UDim2.fromOffset(20, y)
				y += ROW
			end
		end
		keeps.Text = "✓ " .. ctx.tr("rebirth_keeps")
		loses.Text = "× " .. ctx.tr("rebirth_loses")
		bar.set(Economie.rebirthProgress(cost, state.money), if state.money >= cost then "go" else "sel")
		progress.Text = ctx.money(math.min(state.money, cost)) .. " / " .. ctx.money(cost)
		go.set(ctx.tr("ui_rebirth") .. "!", if state.money >= cost then "red" else "off")
		skip.button.Visible = ctx.canBuy("rebirth") and state.money < cost
		skip.set(ctx.tr("shop_rebirth") .. "  " .. ctx.price("rebirth"), "sel")
	end
	function ctx.openRebirth()
		ctx.fenetres.toggle(window)
		draw()
	end
	ctx.onState(draw)
end

return Rebirth
