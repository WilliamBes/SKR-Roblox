-- La petite fête d'un chapitre fini : ce qu'on y a fait, son cadeau à prendre, et le chapitre suivant. Elle s'ouvre seule quand le
-- joueur ne fait rien d'autre (ni fenêtre, ni volant, ni tutoriel) ; sinon, la carte de la mission suivie l'attend, en vert.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Chapitres = require(ReplicatedStorage.Shared.Chapitres)
local Config = require(ReplicatedStorage.Shared.Config)
local Fenetres = require(script.Parent.Fenetres)
local LigneMission = require(script.Parent.LigneMission)
local UI = require(script.Parent.Composants)

local FinChapitre = {}

local WHITE = Color3.new(1, 1, 1)
local GOALS = 4
local BOX, SPACE = 84, 16
local CONFETTI = { "sel", "pink", "info", "go", "purple", "orange" }
local PIECES = 46

function FinChapitre.start(ctx: any)
	local fenetres = ctx.fenetres
	local window: any = nil
	local write: (any) -> ()
	local rain: () -> ()

	local function build()
		local frame = UI.make("Frame", { Name = "FinChapitre", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		window = fenetres.adopt(frame)
		local middle = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 480), BackgroundTransparency = 1, ZIndex = 3, Parent = frame })
		local pop = UI.make("UIScale", { Parent = middle })
		UI.text({ Size = UDim2.new(1, 0, 0, 62), Max = 54, TextColor3 = UI.Colors.cash, Text = ctx.tr("prog_done"), Parent = middle })
		local name = UI.text({ Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 36), Max = 30, Text = "", Parent = middle })
		local boxes = {}
		for i = 1, GOALS do
			local card = Fenetres.card(middle, UDim2.fromOffset(0, 116), UDim2.fromOffset(BOX, BOX))
			local mark = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 1, -6), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = UI.Tones.go[2], ZIndex = 5, Parent = card }, { UI.corner(15), UI.stroke(WHITE, 2.5) })
			UI.glyph(mark, "check", UDim2.fromScale(0.5, 0.5), 18, WHITE)
			boxes[i] = { card = card, icon = UI.emoji(card, "🌾", UDim2.fromScale(0.5, 0.5), 58) }
		end
		local fill = LigneMission.pills(middle, 150, function(i, total)
			return UDim2.new(0.5, (i - 1 - total / 2) * 160 + 5, 0, 224)
		end)
		local claim = Fenetres.action(middle, UDim2.new(0.5, -140, 0, 262), UDim2.fromOffset(280, 70), "go", function()
			-- Le serveur vérifie, donne le cadeau, et passe au chapitre suivant
			ctx.send("chapter", ctx.state.chapters + 1)
			ctx.sound("good")
			fenetres.close()
		end, 27)
		claim.button.Name = "PrendreChapitre"
		local after = Fenetres.card(middle, UDim2.new(0.5, -200, 0, 350), UDim2.fromOffset(400, 72))
		after.BackgroundColor3 = UI.Colors.cream
		local picture = UI.emoji(after, "🌾", UDim2.new(0, 42, 0.5, 0), 50)
		local small = UI.note({ Position = UDim2.fromOffset(80, 10), Size = UDim2.new(1, -92, 0, 20), Max = 14, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = after })
		local big = UI.text({ Position = UDim2.fromOffset(80, 32), Size = UDim2.new(1, -92, 0, 27), Max = 21, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = after })

		function write(state: any)
			local chapter, number = Chapitres.current(Config, state)
			if not chapter then
				return
			end
			name.Text = ctx.tr("prog_chapter", { number }) .. " · " .. ctx.tr("chapter_" .. chapter.key)
			local count = #chapter.goals
			for i, box in boxes do
				local goal = chapter.goals[i]
				box.card.Visible = goal ~= nil
				if goal then
					box.card.Position = UDim2.new(0.5, (i - 1 - count / 2) * (BOX + SPACE) + SPACE / 2, 0, 116)
					UI.setEmoji(box.icon, Chapitres.icon(Config, goal))
				end
			end
			fill(state, chapter.reward)
			claim.set(ctx.tr("rewards_claim"), "go")
			local coming = Config.Chapters[number + 1]
			small.Text = ctx.tr(if coming then "prog_next" else "chapter_estate_text")
			big.Text = ctx.tr(if coming then "chapter_" .. coming.key else "prog_all")
			UI.setEmoji(picture, if coming then coming.icon else "👑")
		end

		-- Des confettis tombent une fois, derrière le texte ; aucun pour qui préfère moins d'animations
		function rain()
			pop.Scale = 0.7
			TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			if GuiService.ReducedMotionEnabled then
				return
			end
			for i = 1, PIECES do
				local x = (i * 0.618) % 1
				local piece = UI.make("Frame", {
					Name = "Confetti",
					Position = UDim2.new(x, 0, 0, -20 - i * 37 % 160),
					Size = UDim2.fromOffset(9 + i % 3 * 3, 7 + i % 2 * 2),
					Rotation = i * 47,
					BackgroundColor3 = UI.Tones[CONFETTI[i % #CONFETTI + 1]][2],
					BorderSizePixel = 0,
					ZIndex = 1,
					Parent = frame,
				}, { UI.corner(2) })
				local fall = TweenService:Create(piece, TweenInfo.new(2.2 + i % 7 * 0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Position = UDim2.new(x, (i % 5 - 2) * 24, 1, 30), Rotation = i * 47 + 540 })
				fall.Completed:Once(function()
					piece:Destroy()
				end)
				fall:Play()
			end
		end
	end

	-- Montre la fête du chapitre en cours, s'il est fini
	function ctx.celebrate()
		if not ctx.state or not Chapitres.complete(Config, ctx.state) then
			return
		end
		if not window then
			build()
		end
		write(ctx.state)
		fenetres.open(window)
		rain()
		ctx.sound("level")
	end

	local before: { number: number, ready: boolean }? = nil
	ctx.onState(function(state)
		local now = { number = state.chapters + 1, ready = Chapitres.complete(Config, state) }
		local last = before
		before = now
		-- Seulement quand il vient de se finir sous les yeux du joueur, ou qu'il l'était déjà quand le précédent est encaissé
		if not (last and now.ready and (not last.ready or last.number ~= now.number)) then
			return
		end
		task.delay(Config.ChapterParty, function()
			local latest = ctx.state
			if latest.chapters + 1 == now.number and latest.vehicle == "" and not latest.guide and not fenetres.any() then
				ctx.celebrate()
			end
		end)
	end)
end

return FinChapitre
