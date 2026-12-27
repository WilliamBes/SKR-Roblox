-- Le livreur, dans le menu dès qu'il est engagé : sa règle de vente, ce qu'elle donne pour chaque produit au prix
-- du moment, sa dernière vente, et le véhicule qu'il conduit, avec le chemin du garage où en changer (voir Borne).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Garage = require(ReplicatedStorage.Shared.Garage)
local Livraison = require(ReplicatedStorage.Shared.Livraison)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Transport = require(ReplicatedStorage.Shared.Transport)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreLivreur = {}

local WIDTH, HEIGHT = 640, 446
local ARRIVED = 7 -- studs : à cette distance de la borne du garage, la flèche s'efface
local INNER = WIDTH - 44
local GAP = 10

type Cell = { frame: Frame, change: UI.Pill, word: TextLabel }

-- Dessine la fenêtre. Renvoie de quoi l'accorder à l'état du joueur
local function draw(window: Fenetres.Window, ctx: any): (any) -> ()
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

	-- Les prix du moment, et s'il vend ou attend. L'écart prend toute la largeur : il se lit même avec beaucoup de produits
	line("courier_now", 138)
	local cells: { [string]: Cell } = {}
	for _, item in Config.ItemOrder do
		local frame = Fenetres.card(face, UDim2.fromOffset(22, 168), UDim2.fromOffset(100, 92))
		UI.emoji(frame, Config.Items[item].icon, UDim2.fromOffset(32, 30), 44)
		local change = UI.pill({ Position = UDim2.fromOffset(10, 56), Size = UDim2.new(1, -20, 0, 28), Max = 18, Parent = frame }, "", "go")
		local word = UI.text({ Position = UDim2.fromOffset(57, 18), Size = UDim2.new(1, -65, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = "", Parent = frame })
		cells[item] = { frame = frame, change = change, word = word }
	end
	local last = UI.note({ Position = UDim2.fromOffset(24, 274), Size = UDim2.new(1, -48, 0, 24), Max = 17, TextColor3 = UI.Colors.ink, Text = "", Parent = face })

	-- Son véhicule, et le chemin de la borne
	local ride = Fenetres.card(face, UDim2.fromOffset(22, 304), UDim2.fromOffset(INNER, 66))
	local drawing = UI.emoji(UI.backdrop(ride, UDim2.fromOffset(8, 7), UDim2.fromOffset(84, 52), 12), "🚲", UDim2.fromScale(0.5, 0.5), 50)
	local name = UI.text({ Name = "Vehicule", Position = UDim2.fromOffset(106, 9), Size = UDim2.fromOffset(250, 25), Max = 20, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = ride })
	local measure = UI.vehicleStats(ride, 116, 47)
	local swap = UI.note({ Name = "Echange", Position = UDim2.fromOffset(212, 36), Size = UDim2.fromOffset(204, 22), Max = 14, TextColor3 = UI.Colors.poor, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = ride })
	local change = Fenetres.action(ride, UDim2.new(1, -168, 0, 10), UDim2.fromOffset(156, 46), "orange", function()
		local kiosk = Config.Farm.garage.kiosk
		ctx.showWay({ icon = "pickup", text = "way_garage", target = ctx.state.farm * Vector3.new(kiosk[1], 0.5, kiosk[2] - 4), near = ARRIVED })
	end, 20)
	change.set(ctx.tr("sign_garage"), "orange")
	change.button.Name = "Garage"

	return function(state)
		if not state.market then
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
			cell.change.set((if percent > 0 then "▲ +" elseif percent < 0 then "▼ " else "") .. percent .. "%", if percent > 0 then "go" elseif percent < 0 then "red" else "off")
			cell.word.Text = ctx.tr(if Livraison.sells(Config, state, state.market.factors, item) then "courier_sells" else "courier_waits")
		end
		last.Text = if state.courierSale then ctx.tr("courier_last", { Marche.money(state.courierSale) }) else ""
		local kind = Garage.driven(Config, state, "courier")
		UI.setEmoji(drawing, Config.Vehicles[kind].icon)
		name.Text = ctx.tr(if state.garage.now.courier == "" then "garage_service" else "name_" .. kind)
		measure(Config.Vehicles[kind])
		swap.Text = if state.garage.want.courier ~= state.garage.now.courier then ctx.tr("garage_wait") else ""
	end
end

function FenetreLivreur.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.lazy("Livreur", "name_courier", "triporteur", WIDTH, HEIGHT, "go", draw)
	local button = ctx.addButton("Livreur", "triporteur", "name_courier", "go", function()
		fenetres.toggle(window)
	end)
	button.Visible = false
	ctx.onState(function(state)
		button.Visible = state.owned.courier == true
	end)
end

return FenetreLivreur
