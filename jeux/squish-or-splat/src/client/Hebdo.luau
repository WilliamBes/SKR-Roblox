-- Le jouet de la semaine sur son socle, au milieu de la place : il tourne sous l'arche, avec son nom et le temps restant.
-- Le socle est construit par le serveur (server/Place).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Format = require(ReplicatedStorage.Commun.Format)
local Carte = require(ReplicatedStorage.Shared.Carte)
local Config = require(ReplicatedStorage.Shared.Config)
local Jouets = require(ReplicatedStorage.Shared.Jouets)
local Semaine = require(ReplicatedStorage.Shared.Semaine)
local UI = require(script.Parent.Composants)
local ModeleJouet = require(script.Parent.ModeleJouet)

local Hebdo = {}

local DAY = 86400
local HEIGHT, SCALE = 3.3, 1.1 -- hauteur du jouet au-dessus du socle, et sa taille (les huit tournent sans toucher l'arche)
local SEEN = 90 -- distance au-delà de laquelle il ne tourne plus

-- « Jours restants : 3 », puis les heures et les minutes à partir de deux jours
function Hebdo.left(ctx: any, now: number): string
	local seconds = Semaine.left(Config, now)
	if seconds >= 2 * DAY then
		return ctx.tr("week_days", { seconds // DAY })
	end
	return ctx.tr("week_left", { Format.duration(seconds) })
end

function Hebdo.start(ctx: any)
	local base = Carte.week()
	local host = Instance.new("Part")
	host.Name = "JouetSemaine"
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.Transparency = 1
	host.Size = Vector3.one
	host.CFrame = base * CFrame.new(0, 18, 0)
	host.Parent = workspace
	local gui = UI.make("BillboardGui", { Size = UDim2.fromScale(15, 6), LightInfluence = 0, MaxDistance = 120, Parent = host })
	local title = UI.text({ Size = UDim2.fromScale(1, 0.3), TextColor3 = UI.Colors.cash, Parent = gui })
	local name = UI.text({ Position = UDim2.fromScale(0, 0.3), Size = UDim2.fromScale(1, 0.42), Parent = gui })
	local left = UI.text({ Position = UDim2.fromScale(0, 0.74), Size = UDim2.fromScale(1, 0.26), Parent = gui })

	local shown: number? = nil -- jouet posé sur le socle
	local pate: any = nil
	local function refresh()
		local now = math.floor(workspace:GetServerTimeNow())
		local toy = Semaine.toy(Config, Semaine.number(Config, now))
		title.Text = ctx.tr("week_title")
		left.Text = Hebdo.left(ctx, now)
		if toy ~= shown then
			shown = toy
			if pate then
				pate:destroy()
			end
			pate = ModeleJouet.build(toy, Config.Weekly.rarity)
			ModeleJouet.pose(pate, base * CFrame.new(0, HEIGHT, 0), SCALE)
			pate.model.Parent = host
			name.Text = Jouets.name(toy, Config.Weekly.rarity)
		end
	end
	ctx.onLanguage(refresh)
	task.spawn(function()
		while true do
			refresh()
			task.wait(5)
		end
	end)

	RunService.Heartbeat:Connect(function()
		local camera = workspace.CurrentCamera
		if pate and camera and (camera.CFrame.Position - base.Position).Magnitude < SEEN then
			local clock = os.clock()
			ModeleJouet.pose(pate, base * CFrame.new(0, HEIGHT + math.sin(clock * 1.6) * 0.25, 0) * CFrame.Angles(0, clock * 0.7, 0), SCALE)
		end
	end)
end

return Hebdo
