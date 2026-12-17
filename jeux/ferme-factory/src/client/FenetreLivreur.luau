-- Le livreur, dans le menu dès qu'il est engagé : sa règle de vente, ce qu'elle donne pour chaque produit au prix
-- du moment, et sa dernière vente.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Livraison = require(ReplicatedStorage.Shared.Livraison)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreLivreur = {}

local WIDTH, HEIGHT = 640, 372
local INNER = WIDTH - 44
local GAP = 10

type Cell = { frame: Frame, change: UI.Pill, word: TextLabel }

function FenetreLivreur.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.create("Livreur", ctx.tr("name_courier"), "triporteur", WIDTH, HEIGHT, "go")
	local face = window.face
	local function line(key: string, y: number)
		UI.text({ Position = UDim2.fromOffset(24, y), Size = UDim2.new(1, -48, 0, 24), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr(key), Parent = face })
	end
	UI.note({ Position = UDim2.fromOffset(24, 12), Size = UDim2.new(1, -48, 0, 22), Max = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = ctx.tr("courier_hint"), Parent = face })

	-- Un bouton par règle ; state ne change qu'une fois la demande acceptée
	line("courier_rule", 42)
	local rules: { [number]: Fenetres.Action } = {}
	local each = (INNER + GAP) / #Config.CourierRules
	for i, above in Config.CourierRules do
		rules[above] = Fenetres.action(face, UDim2.fromOffset(22 + (i - 1) * each, 72), UDim2.fromOffset(each - GAP, 50), "card", function()
			ctx.send("courier", above)
		end, 18)
		rules[above].button.Name = "Regle" .. i
	end

	-- Les prix du moment, et s'il vend ou attend
	line("courier_now", 138)
	local cells: { [string]: Cell } = {}
	for _, item in Config.ItemOrder do
		local frame = Fenetres.card(face, UDim2.fromOffset(22, 168), UDim2.fromOffset(100, 92))
		UI.emoji(frame, Config.Items[item].icon, UDim2.fromOffset(40, 46), 52)
		local change = UI.pill({ Position = UDim2.fromOffset(74, 14), Size = UDim2.new(1, -86, 0, 30), Max = 18, Parent = frame }, "", "go")
		local word = UI.text({ Position = UDim2.fromOffset(74, 52), Size = UDim2.new(1, -86, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = "", Parent = frame })
		cells[item] = { frame = frame, change = change, word = word }
	end
	local last = UI.note({ Position = UDim2.fromOffset(24, 274), Size = UDim2.new(1, -48, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = "", Parent = face })

	local button = ctx.addButton("Livreur", "triporteur", "name_courier", "go", function()
		fenetres.toggle(window)
	end)
	button.Visible = false

	ctx.onState(function(state)
		button.Visible = state.owned.courier == true
		if not button.Visible or not state.market then
			return
		end
		local chosen = Livraison.above(state)
		for above, rule in rules do
			local text = if above == 0 then ctx.tr("courier_all") else ctx.tr("courier_above", { math.floor((above - 1) * 100 + 0.5) })
			rule.set(text, if above == chosen then "sel" else "card")
		end
		local shown = {}
		for _, item in Config.ItemOrder do
			cells[item].frame.Visible = Transport.produced(Config, state, item)
			if cells[item].frame.Visible then
				table.insert(shown, item)
			end
		end
		local width = math.min((INNER + GAP) / math.max(1, #shown), 220)
		local left = (WIDTH - #shown * width + GAP) / 2
		for i, item in shown do
			local cell = cells[item]
			cell.frame.Position = UDim2.fromOffset(left + (i - 1) * width, 168)
			cell.frame.Size = UDim2.fromOffset(width - GAP, 92)
			local factor = state.market.factors[item] or 1
			local percent = math.floor((factor - 1) * 100 + 0.5)
			cell.change.set((if percent >= 0 then "▲ +" else "▼ ") .. percent .. "%", if percent >= 0 then "go" else "red")
			cell.word.Text = ctx.tr(if Livraison.sells(Config, state, state.market.factors, item) then "courier_sells" else "courier_waits")
		end
		last.Text = if state.courierSale then ctx.tr("courier_last", { Marche.money(state.courierSale) }) else ""
	end)
end

return FenetreLivreur
