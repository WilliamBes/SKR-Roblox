-- Petits mouvements du décor, calculés sur chaque appareil : ailes du moulin et poules qui picorent.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Animations = {}

local MAX_DISTANCE = 220 -- au-delà, on ne les anime pas

function Animations.start(_ctx: any)
	local camera = workspace.CurrentCamera
	local bases: { [Instance]: CFrame } = {}

	local function base(model: Model): CFrame?
		local cf = bases[model]
		if not cf then
			if not model.PrimaryPart then
				return nil
			end
			cf = model:GetPivot()
			bases[model] = cf
			model.Destroying:Connect(function()
				bases[model] = nil
			end)
		end
		return cf
	end

	-- Tourne les pièces une par une, depuis leur place d'origine : un modèle arrive parfois en plusieurs fois du serveur,
	-- et une pièce en retard resterait décalée si on déplaçait le modèle entier.
	local rests: { [Model]: { [BasePart]: CFrame } } = {}
	local function move(model: Model, from: CFrame, to: CFrame)
		local change = to * from:Inverse()
		local places = rests[model]
		if not places then
			places = {}
			rests[model] = places
			model.Destroying:Connect(function()
				rests[model] = nil
			end)
		end
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				local rest = places[part]
				if not rest then
					rest = part.CFrame
					places[part] = rest
				end
				part.CFrame = change * rest
			end
		end
	end

	local elapsed = 0
	RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		local eye = camera.CFrame.Position
		for _, sails in CollectionService:GetTagged("Helice") do
			if sails:IsA("Model") then
				local cf = base(sails)
				if cf and (cf.Position - eye).Magnitude < MAX_DISTANCE then
					move(sails, cf, cf * CFrame.Angles(0, 0, elapsed * (sails:GetAttribute("Speed") or 0.5)))
				end
			end
		end
		for i, bird in CollectionService:GetTagged("Poule") do
			if bird:IsA("Model") then
				local cf = base(bird)
				if cf and (cf.Position - eye).Magnitude < MAX_DISTANCE * 0.5 then
					-- Un coup de bec de temps en temps
					local phase = (elapsed * 0.7 + i * 0.37) % 2
					local dip = if phase < 0.35 then math.sin(phase / 0.35 * math.pi) * 0.5 else 0
					move(bird, cf, cf * CFrame.new(math.sin(elapsed * 0.5 + i) * 0.4, 0, 0) * CFrame.Angles(-dip, 0, 0))
				end
			end
		end
	end)
end

return Animations
