-- Fenêtre du rebirth : ce qu'on gagne, ce qu'on garde, ce qui repart de zéro.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economie = require(ReplicatedStorage.Shared.Economie)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Presses = require(ReplicatedStorage.Shared.Presses)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local Rebirth = {}

function Rebirth.start(ctx: any)
	local window = ctx.fenetres.create("RebirthFenetre", ctx.tr("ui_rebirth"), "rebirth", 560, 490, "purple")
	local rows = {}
	for i = 1, 3 do
		local card = Fenetres.card(window.face, UDim2.fromOffset(20, 14 + (i - 1) * 66), UDim2.fromOffset(520, 58))
		rows[i] = {
			card = card,
			icon = UI.icon(card, "star", UDim2.fromOffset(34, 29), 40),
			text = UI.text({ Position = UDim2.fromOffset(66, 12), Size = UDim2.new(1, -78, 0, 34), Max = 24, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Parent = card }),
		}
	end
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

	local function draw()
		local state = ctx.state
		if not state or not window.frame.Visible then
			return
		end
		local nextCount = state.rebirths + 1
		local cost = Economie.rebirthCost(Config, state.rebirths)
		rows[1].text.Text = ctx.tr("rebirth_gain", { math.floor(Config.Rebirth.bonus * nextCount * 100 + 0.5) })
		UI.setIcon(rows[1].icon, "cash")
		local family = Jouets.Families[nextCount + 1]
		rows[2].card.Visible = family ~= nil
		if family then
			UI.setIcon(rows[2].icon, family.icon)
			rows[2].text.Text = ctx.tr("rebirth_family", { #Config.Rarities })
		end
		rows[3].card.Visible = nextCount < #Presses
		UI.setIcon(rows[3].icon, "hammer")
		rows[3].text.Text = ctx.tr("rebirth_press")
		-- Les lignes absentes ne laissent pas de trou
		local y = 14
		for _, row in rows do
			if row.card.Visible then
				row.card.Position = UDim2.fromOffset(20, y)
				y += 66
			end
		end
		keeps.Text = "✓ " .. ctx.tr("rebirth_keeps")
		loses.Text = "× " .. ctx.tr("rebirth_loses")
		bar.set(state.money / cost, if state.money >= cost then "go" else "sel")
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
