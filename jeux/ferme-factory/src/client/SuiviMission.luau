-- La mission suivie, en haut de l'écran une fois le tutoriel fini : quoi faire maintenant, et ce qui manque. La toucher ouvre le menu
-- Progression ; le chapitre fini, elle devient verte et ouvre sa petite fête. client/GuideTutoriel, qui partage cette place,
-- dit à chaque image si elle est libre (ctx.showMission).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapitres = require(ReplicatedStorage.Shared.Chapitres)
local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local FenetreProgression = require(script.Parent.FenetreProgression)
local MagasinVehicules = require(script.Parent.MagasinVehicules)
local UI = require(script.Parent.Composants)

local SuiviMission = {}

local WIDTH, HEIGHT = 420, 70
local LEFT = 78 -- où commence le texte, après le médaillon
local NEAR = 5 -- studs : la flèche s'efface une fois le joueur sur la pastille

function SuiviMission.start(ctx: any)
	local button, face = UI.bubbleButton({ Name = "MissionSuivie", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(WIDTH, HEIGHT), Visible = false, Parent = ctx.gui }, "sel", 22, function()
		if Chapitres.complete(Config, ctx.state) then
			ctx.celebrate()
		else
			ctx.openProgress()
		end
	end)
	local badge = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 26, 0.5, 0),
		Size = UDim2.fromOffset(80, 80),
		BackgroundColor3 = UI.Colors.cream,
		ZIndex = 3,
		Parent = face,
	}, { UI.corner(40) })
	local rim = UI.stroke(UI.Tones.sel[3], 2.5)
	rim.Parent = badge
	local icon = UI.emoji(badge, "🌾", UDim2.fromScale(0.5, 0.5), 54, 4)
	local title = UI.text({ Position = UDim2.fromOffset(LEFT, 8), Size = UDim2.new(1, -LEFT - 42, 0, 26), Max = 20, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Tone = "sel", Parent = face })
	local arrow = UI.glyph(face, "right", UDim2.new(1, -22, 0, 21), 20, UI.Tones.sel[4])
	local level = UI.pill({ Position = UDim2.fromOffset(LEFT, 38), Size = UDim2.fromOffset(150, 23), Max = 15, ZIndex = 3, Parent = face }, "", "card")
	local price = UI.pill({ Size = UDim2.fromOffset(112, 23), Max = 15, ZIndex = 3, Parent = face }, "", "dark")
	local bar = UI.bar(face, UDim2.fromOffset(LEFT, 43), UDim2.fromOffset(150, 14), "go")
	local count = UI.text({ Position = UDim2.fromOffset(LEFT + 158, 39), Size = UDim2.fromOffset(100, 21), Max = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Tone = "sel", Parent = face })
	local chapter = UI.text({ Position = UDim2.new(1, -62, 0, 40), Size = UDim2.fromOffset(48, 20), Max = 16, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UI.Tones.sel[4], Text = "", Parent = face })
	local twinkle = UI.twinkle(button, 22)

	local active = false -- reste-t-il quelque chose à suivre ?
	ctx.onState(function(state)
		local current = Chapitres.current(Config, state)
		active = current ~= nil
		if not current then
			button.Visible = false
			return
		end
		local ready = Chapitres.complete(Config, state)
		local goal, now = Chapitres.followed(Config, state)
		UI.recolor(button, if ready then "go" else "sel")
		rim.Color = UI.Tones[if ready then "go" else "sel"][3]
		twinkle(ready)
		local buys = goal ~= nil and goal.counter == nil
		arrow.Visible, chapter.Visible = not ready, not ready
		level.frame.Visible = now ~= nil and now.need ~= nil
		price.frame.Visible = now ~= nil and buys and now.price ~= nil
		bar.frame.Visible = now ~= nil and not buys
		count.Visible = ready or (now ~= nil and not buys)
		count.Position = UDim2.fromOffset(if ready then LEFT else LEFT + 158, 39)
		count.Size = UDim2.fromOffset(if ready then 220 else 100, 21)
		if ready or not now then
			UI.setEmoji(icon, "🎁")
			title.Text = ctx.tr("prog_done")
			count.Text = ctx.tr("rewards_claim")
			return
		end
		UI.setEmoji(icon, Chapitres.icon(Config, goal))
		title.Text = ctx.tr(Chapitres.text(goal))
		local done, total = Chapitres.count(Config, state, current)
		chapter.Text = done .. " / " .. total
		if now.need then
			level.set("⭐ " .. ctx.tr("name_" .. now.need[1]) .. "  " .. now.need[2] .. " / " .. now.need[3], "card")
		end
		if now.price then
			price.frame.Position = UDim2.fromOffset(if now.need then LEFT + 158 else LEFT, 38)
			FenetreProgression.price(price, state, now.price)
		end
		bar.set(now.value / now.target)
		count.Text = Format.number(now.value) .. " / " .. Format.number(now.target)
	end)

	-- La place est-elle libre ? drop : ce qui la fait descendre sur un écran étroit. Renvoie vrai si la carte s'y montre
	function ctx.showMission(free: boolean, drop: number): boolean
		local shown = free and active
		button.Visible = shown
		button.Position = UDim2.new(0.5, 10, 0, 14 + drop)
		return shown
	end

	-- Mène le joueur là où se fait l'achat d'une mission
	function ctx.goTo(goal: any)
		ctx.fenetres.close()
		if goal.vehicle then
			MagasinVehicules.montrer(ctx)
			return
		end
		local place = if goal.owned then Config.Farm.buttons[goal.owned] elseif goal.building == "player" then Config.Farm.character else Config.Farm.buildings[goal.building].panel
		if ctx.showWay and ctx.state.farm then
			ctx.showWay({ icon = Chapitres.icon(Config, goal), text = (Chapitres.text(goal)), target = ctx.state.farm * Vector3.new(place[1], 0.5, place[2]), near = NEAR })
		end
	end
end

return SuiviMission
