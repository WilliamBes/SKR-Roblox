-- Les pièces d'une vente ou d'une récompense : elles jaillissent du marchand ou du personnage, puis filent vers le compteur
-- d'argent, en haut à gauche, qui défile, sursaute et tinte à chaque arrivée.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.Composants)

local Pieces = {}

local SET = Config.Coins

type Piece = { icon: Frame, from: Vector2, out: Vector2, start: number, rank: number }

function Pieces.start(ctx: any)
	local counter: Frame = ctx.counter
	local random = Random.new()
	local pulse = UI.make("UIScale", { Parent = counter })
	local coins: { Piece } = {}
	local running: RBXScriptConnection? = nil
	local clock, jolt = 0, 0

	-- Où est le petit sac du compteur, en pixels de l'écran d'interface
	local function goal(): Vector2
		local scale = ctx.scale.Scale
		local at = counter.AbsolutePosition - ctx.gui.AbsolutePosition
		return Vector2.new(at.X / scale + 28, at.Y / scale + 23)
	end

	local function step(dt: number)
		clock += dt
		local target = goal()
		for i = #coins, 1, -1 do
			local coin = coins[i]
			local t = clock - coin.start
			if t >= SET.burst + SET.travel then
				coin.icon:Destroy()
				table.remove(coins, i)
				jolt = 1
				ctx.sound("coin", (coin.rank - 1) / (SET.count - 1))
			elseif t >= 0 then
				local at
				if t < SET.burst then
					local u = 1 - (1 - t / SET.burst) ^ 2
					at = coin.from + coin.out * u
				else
					-- De plus en plus vite, en courbe
					local u = ((t - SET.burst) / SET.travel) ^ 2
					local a = coin.from + coin.out
					local bend = a:Lerp(target, 0.35) + Vector2.new(coin.out.Y, -math.abs(coin.out.X)) * 0.9
					at = a:Lerp(bend, u):Lerp(bend:Lerp(target, u), u)
				end
				coin.icon.Position = UDim2.fromOffset(at.X, at.Y)
				coin.icon.Rotation = coin.out.X * t * 2.4
				coin.icon.Visible = true
			end
		end
		jolt = math.max(0, jolt - dt * 7)
		pulse.Scale = 1 + 0.09 * jolt
		if #coins == 0 and jolt == 0 and running then
			running:Disconnect()
			running = nil
		end
	end

	-- at : d'où elles partent, en pixels de l'écran d'interface
	local function burst(at: Vector2)
		if GuiService.ReducedMotionEnabled or #coins > 0 then
			return
		end
		clock = 0
		ctx.coinsLand = os.clock() + SET.burst + SET.travel -- le compteur les attend
		for i = 1, SET.count do
			local angle = (i + random:NextNumber(-0.3, 0.3)) / SET.count * math.pi * 2
			local reach = SET.spread * random:NextNumber(0.45, 1)
			local icon = UI.emoji(ctx.gui, "piece", UDim2.fromOffset(at.X, at.Y), SET.size, 40)
			icon.Visible = false
			table.insert(coins, { icon = icon, from = at, out = Vector2.new(math.cos(angle), math.sin(angle)) * reach, start = i * SET.gap, rank = i })
		end
		running = running or RunService.RenderStepped:Connect(step)
	end

	-- Le bas de l'écran, au milieu : là où est le personnage
	local function middle(): Vector2
		local view = workspace.CurrentCamera.ViewportSize / ctx.scale.Scale
		return Vector2.new(view.X / 2, view.Y * 0.62)
	end
	-- Le marchand, là où on le voit ; hors de l'écran, le personnage
	local function seller(): Vector2
		local at = Config.Map.merchant
		local spot, seen = workspace.CurrentCamera:WorldToScreenPoint(Vector3.new(at[1], SET.chest, at[2]))
		return if seen then (Vector2.new(spot.X, spot.Y) - ctx.gui.AbsolutePosition) / ctx.scale.Scale else middle()
	end
	ctx.onEvent("notify", function(key: string)
		if key == "msg_sold" then
			burst(seller())
		end
	end)
	ctx.onEvent("reward", function(got: any)
		if got.money and got.money > 0 then
			burst(middle())
		end
	end)
end

return Pieces
