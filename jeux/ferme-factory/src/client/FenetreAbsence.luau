-- Au retour du joueur : ce que ses employés ont fait pendant son absence (voir HorsLigne), ce qui les a arrêtés et
-- comment aller plus loin la prochaine fois. S'ouvre une fois par absence ; la fermer prévient le serveur.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local FenetreAbsence = {}

local WIDTH, HEIGHT = 600, 356
local INNER = WIDTH - 44
local GAP = 10
local CARD = 150 -- largeur d'une carte au plus

type Cell = { frame: Frame, count: TextLabel }

-- Dessine la fenêtre. Renvoie de quoi y écrire la dernière absence
local function draw(window: Fenetres.Window, ctx: any): (any) -> ()
	local face = window.face
	local worked = UI.text({ Position = UDim2.fromOffset(24, 14), Size = UDim2.new(1, -48, 0, 26), Max = 19, TextColor3 = UI.Colors.ink, Text = "", Parent = face })

	local cells: { [string]: Cell } = {}
	for _, item in Config.ItemOrder do
		local frame = Fenetres.card(face, UDim2.fromOffset(22, 52), UDim2.fromOffset(CARD, 96))
		UI.emoji(frame, Config.Items[item].icon, UDim2.new(0.5, 0, 0, 34), 50)
		local count = UI.text({ Position = UDim2.fromOffset(6, 62), Size = UDim2.new(1, -12, 0, 28), Max = 22, TextColor3 = UI.Colors.ink, Text = "", Parent = frame })
		cells[item] = { frame = frame, count = count }
	end
	local reason = UI.note({ Position = UDim2.fromOffset(24, 160), Size = UDim2.new(1, -48, 0, 56), Max = 17, TextColor3 = UI.Colors.ink, Text = "", Parent = face })

	local ok = Fenetres.action(face, UDim2.new(0.5, -110, 0, 226), UDim2.fromOffset(220, 56), "go", function()
		ctx.fenetres.close()
	end, 22)
	ok.set(ctx.tr("away_ok"), "go")

	return function(state)
		local away = state.away
		if not away then
			return
		end
		worked.Text = ctx.tr("away_worked", { Format.duration(away.seconds) })

		local shown = {}
		for _, item in Config.ItemOrder do
			local n = away.produced[item] or 0
			cells[item].frame.Visible = n > 0
			if n > 0 then
				cells[item].count.Text = "+" .. Format.number(n)
				table.insert(shown, item)
			end
		end
		local width = math.min((INNER + GAP) / math.max(1, #shown), CARD + GAP)
		local left = (WIDTH - #shown * width + GAP) / 2
		for i, item in shown do
			cells[item].frame.Position = UDim2.fromOffset(left + (i - 1) * width, 52)
			cells[item].frame.Size = UDim2.fromOffset(width - GAP, 96)
		end

		if away.stop then
			reason.Text = ctx.tr("away_" .. away.stop)
		elseif away.capped then
			reason.Text = ctx.tr("away_cap", { Config.Offline.maxSeconds // 3600 })
		else
			reason.Text = ""
		end
	end
end

function FenetreAbsence.start(ctx: any)
	local fenetres = ctx.fenetres
	local window = fenetres.lazy("Absence", "away_title", "🌙", WIDTH, HEIGHT, "sel", draw)
	window.onClose = function()
		ctx.send("awaySeen")
	end
	local seen: number? = nil
	ctx.onState(function(state)
		local away = state.away
		if away and away.id ~= seen then
			seen = away.id
			fenetres.open(window)
		end
	end)
end

return FenetreAbsence
