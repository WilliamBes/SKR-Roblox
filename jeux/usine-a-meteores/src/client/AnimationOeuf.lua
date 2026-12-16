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

	-- Montre un ou plusieurs familiers côte à côte (plusieurs œufs ouverts d'un coup)
	local function reveal(petKeys: { string }, current: number)
		revealed = true
		stage:ClearAllChildren()
		playSound("reward")

		local count = #petKeys
		local size = if count == 1 then 300 else 200
		local gap = size + 24
		for i, petKey in petKeys do
			local info = Config.Pets[petKey]
			local x = (i - (count + 1) / 2) * gap
			local halo = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x, -30),
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = info.color,
				BackgroundTransparency = 0.6,
				Parent = stage,
			}, { UI.corner(1000), UI.stroke(info.color, 8) })
			local pet = Fenetres.petView(stage, UDim2.fromOffset(x - size / 2, -30 - size / 2), UDim2.fromOffset(size, size), petKey)
			local pop = UI.make("UIScale", { Scale = 0.1, Parent = halo })
			local petPop = UI.make("UIScale", { Scale = 0.1, Parent = pet })
			for _, scale in { pop, petPop } do
				TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
			local nameY = -30 + size / 2 + 10
			local nameHeight = if count == 1 then 62 else 44
			local width = if count == 1 then 460 else gap
			UI.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, nameY), Size = UDim2.fromOffset(width, nameHeight), Text = Fenetres.petName(tr, petKey), TextColor3 = info.color, Parent = stage })
			UI.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, nameY + nameHeight + 4), Size = UDim2.fromOffset(width, if count == 1 then 40 else 32), Text = Fenetres.percent(info.bonus), TextColor3 = UI.Colors.cash, Parent = stage })
		end
		burst(WHITE, 900, 0.5)

		task.delay(Config.HatchAnimation.show, function()
			if run == current then
				close()
			end
		end)
	end

	-- petKeys : un familier par œuf ouvert (un seul, ou plusieurs d'un coup)
	local function play(eggKey: string, petKeys: { string })
		close()
		local current = run
		revealed = false
		shade.Visible = true
		stage.Visible = true
		-- eggKey vide : résultat d'une fusion
		if eggKey == "" then
			reveal(petKeys, current)
			return
		end
		pending = function()
			run += 1
			reveal(petKeys, run)
		end

		local count = #petKeys
		local base = if count == 1 then 240 else 170
		local eggs = {}
		for i = 1, count do
			eggs[i] = Fenetres.eggIcon(stage, eggKey, UDim2.fromOffset((i - (count + 1) / 2) * (base + 30), 0), base)
		end
		playSound("buy")
		task.spawn(function()
			local elapsed = 0
			-- Les œufs se balancent de plus en plus fort et grossissent
			while elapsed < Config.HatchAnimation.shake and run == current do
				local progress = elapsed / Config.HatchAnimation.shake
				local size = base * (1 + 0.29 * progress)
				for i, egg in eggs do
					egg.Rotation = math.sin(elapsed * 22 + i) * (4 + 20 * progress)
					egg.Size = UDim2.fromOffset(size, size)
				end
				elapsed += RunService.RenderStepped:Wait()
			end
			if run == current then
				reveal(petKeys, current)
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
