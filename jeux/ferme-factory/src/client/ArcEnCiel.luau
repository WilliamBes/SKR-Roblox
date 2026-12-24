-- Quand la pluie cesse en plein jour, un arc-en-ciel paraît à l'opposé du soleil, au-dessus de la vallée, puis s'efface. Comme
-- un vrai, il reste à la même distance du joueur.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arc = require(ReplicatedStorage.Shared.Arc)
local Config = require(ReplicatedStorage.Shared.Config)
local Formes = require(ReplicatedStorage.Shared.Formes)

local ArcEnCiel = {}

local LOOK = Config.Rainbow
local SCALE = LOOK.radius / Arc.RAYON

function ArcEnCiel.start(ctx: any)
	local pieces: { { part: BasePart, centre: CFrame } } = {}
	local shown: RBXScriptConnection? = nil
	local since, leaving = 0, 0 -- secondes depuis qu'il paraît ; de 0 à 1 quand il s'efface

	local function build()
		for _, morceau in Formes.moule(Arc.CLE, Arc.dessiner) do
			local part = morceau.part
			part.Name = "ArcEnCiel"
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
			part.Color = Color3.new(1, 1, 1)
			part.Size *= SCALE
			table.insert(pieces, { part = part, centre = CFrame.new(morceau.centre.Position * SCALE) * morceau.centre.Rotation })
		end
	end

	local function rise()
		if ctx.night > 0.2 then
			return
		elseif shown then
			-- L'ancien s'efface encore : il reprend ses couleurs
			since, leaving = math.min(since, LOOK.fade[1]) * (1 - leaving), 0
			return
		end
		if #pieces == 0 then
			build()
		end
		since, leaving = 0, 0
		shown = RunService.RenderStepped:Connect(function(dt)
			since += dt
			-- Il s'efface à son heure, ou plus tôt si la pluie ou la nuit revient
			if since > LOOK.seconds or ctx.night > 0.2 or workspace:GetAttribute("Pluie") == true then
				leaving += dt / LOOK.fade[2]
			end
			local strength = math.min(since / LOOK.fade[1], 1) * (1 - leaving)
			if strength <= 0 and leaving > 0 then
				for _, piece in pieces do
					piece.part.Parent = nil
				end
				if shown then
					shown:Disconnect()
					shown = nil
				end
				return
			end
			local eye = workspace.CurrentCamera.CFrame.Position
			local sun = Lighting:GetSunDirection() * Vector3.new(1, 0, 1)
			local away = if sun.Magnitude > 0.05 then -sun.Unit else Vector3.zAxis
			local foot = Vector3.new(eye.X, LOOK.low, eye.Z) + away * LOOK.away
			-- Son avant (-Z) vers le joueur
			local place = CFrame.lookAt(foot, foot - away)
			for _, piece in pieces do
				piece.part.CFrame = place * piece.centre
				piece.part.Transparency = 1 - (1 - LOOK.transparency) * strength
				piece.part.Parent = workspace
			end
		end)
	end

	local wet = workspace:GetAttribute("Pluie") == true
	workspace:GetAttributeChangedSignal("Pluie"):Connect(function()
		local now = workspace:GetAttribute("Pluie") == true
		if wet and not now then
			rise()
		end
		wet = now
	end)
end

return ArcEnCiel
