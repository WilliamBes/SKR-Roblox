-- Ouverture d'un œuf : il tremble, éclate, puis montre le familier obtenu. Un clic passe à la suite.
-- Après une fusion (pas d'œuf), le familier doré apparaît directement.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)
local Fenetres = require(script.Parent.Fenetres)

local AnimationOeuf = {}

local WHITE = Color3.new(1, 1, 1)

function AnimationOeuf.new(gui: ScreenGui, tr: (string, { any }?) -> string, playSound: (string) -> ())
	local shade = UI.make("TextButton", {
		Name = "AnimationOeuf",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3), -- l'UIScale du ScreenGui réduit aussi les tailles
		BackgroundColor3 = Color3.fromRGB(15, 5, 35),
		BackgroundTransparency = 0.25,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	})
	local stage = UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 21,
		Parent = gui,
	})

	local run = 0 -- change à chaque ouverture ou clic, pour arrêter l'étape en cours
	local revealed = false
	local pending: (() -> ())? = nil

	local function close()
		run += 1
		shade.Visible = false
		stage.Visible = false
		stage:ClearAllChildren()
	end

	-- Rond qui grandit en s'effaçant
	local function burst(color: Color3, size: number, duration: number)
		local circle = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(60, 60),
			BackgroundColor3 = color,
			ZIndex = 5,
			Parent = stage,
		}, { UI.corner(1000) })
		TweenService:Create(circle, TweenInfo.new(duration, Enum.EasingStyle.Quad), {
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
		}):Play()
	end

	local function reveal(petKey: string, current: number)
		revealed = true
		stage:ClearAllChildren()
		local info = Config.Pets[petKey]
		playSound("reward")

		local halo = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(0, -30),
			Size = UDim2.fromOffset(300, 300),
			BackgroundColor3 = info.color,
			BackgroundTransparency = 0.6,
			Parent = stage,
		}, { UI.corner(1000), UI.stroke(info.color, 8) })
		local pet = Fenetres.petView(stage, UDim2.fromOffset(-150, -180), UDim2.fromOffset(300, 300), petKey)
		local pop = UI.make("UIScale", { Scale = 0.1, Parent = halo })
		local petPop = UI.make("UIScale", { Scale = 0.1, Parent = pet })
		for _, scale in { pop, petPop } do
			TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		UI.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(0, 130), Size = UDim2.fromOffset(460, 62), Text = Fenetres.petName(tr, petKey), TextColor3 = info.color, Parent = stage })
		UI.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(0, 196), Size = UDim2.fromOffset(460, 40), Text = Fenetres.percent(info.bonus), TextColor3 = UI.Colors.cash, Parent = stage })
		burst(WHITE, 900, 0.5)

		task.delay(Config.HatchAnimation.show, function()
			if run == current then
				close()
			end
		end)
	end

	local function play(eggKey: string, petKey: string)
		close()
		local current = run
		revealed = false
		shade.Visible = true
		stage.Visible = true
		-- eggKey vide : résultat d'une fusion
		if eggKey == "" then
			reveal(petKey, current)
			return
		end
		pending = function()
			run += 1
			reveal(petKey, run)
		end

		local egg = Fenetres.eggIcon(stage, eggKey, UDim2.new(), 240)
		playSound("buy")
		task.spawn(function()
			local elapsed = 0
			-- L'œuf se balance de plus en plus fort et grossit
			while elapsed < Config.HatchAnimation.shake and run == current do
				local progress = elapsed / Config.HatchAnimation.shake
				egg.Rotation = math.sin(elapsed * 22) * (4 + 20 * progress)
				egg.Size = UDim2.fromOffset(240 + 70 * progress, 240 + 70 * progress)
				elapsed += RunService.RenderStepped:Wait()
			end
			if run == current then
				reveal(petKey, current)
			end
		end)
	end

	-- Premier clic : montre tout de suite le familier. Second clic : ferme.
	shade.Activated:Connect(function()
		if revealed then
			close()
		elseif pending then
			pending()
		end
	end)

	return { play = play }
end

return AnimationOeuf
