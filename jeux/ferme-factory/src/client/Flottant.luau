-- Textes flottants au-dessus d'une pièce du monde. Ils gardent la même taille à l'écran et n'apparaissent
-- que si le personnage est assez près.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Composants)

local Flottant = {}

local CHECK = 0.15 -- secondes entre deux mesures de distance
local SCALE_MIN, SCALE_MAX = 0.7, 1.1
local POP = TweenInfo.new(0.2, Enum.EasingStyle.Back)
local GONE = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

export type Label = {
	root: Frame, -- où placer le contenu
	resize: (number, number) -> (),
	lift: (number, boolean?) -> (), -- change sa hauteur au-dessus de la pièce ; true : visible même derrière un objet
	onNear: ((number) -> ())?, -- appelée à chaque mesure, avec la distance
}
type Entry = { part: BasePart, gui: BillboardGui, root: Frame, scale: UIScale, size: Vector2, reach: number, near: boolean, label: Label }

local entries: { [BillboardGui]: Entry } = {}
local factor = 1

local function apply(entry: Entry)
	entry.gui.Size = UDim2.fromOffset(entry.size.X * factor, entry.size.Y * factor)
	entry.root.Size = UDim2.fromOffset(entry.size.X, entry.size.Y)
end

-- Le texte grandit en apparaissant et rétrécit avant de disparaître
local function show(entry: Entry, near: boolean)
	entry.near = near
	if near then
		entry.gui.Enabled = true
		entry.scale.Scale = factor * 0.6
		TweenService:Create(entry.scale, POP, { Scale = factor }):Play()
		return
	end
	local tween = TweenService:Create(entry.scale, GONE, { Scale = factor * 0.3 })
	tween.Completed:Once(function()
		if not entry.near then
			entry.gui.Enabled = false
		end
	end)
	tween:Play()
end

-- above : hauteur du bas du texte au-dessus de la pièce, en studs ; reach : distance d'apparition, en studs ; behind : ce qui
-- passe devant le cache, au lieu de le laisser voir
function Flottant.new(part: BasePart, name: string, width: number, height: number, above: number, reach: number, behind: boolean?): Label
	local gui = UI.make("BillboardGui", {
		Name = name,
		SizeOffset = Vector2.new(0, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, above, 0),
		AlwaysOnTop = not behind,
		LightInfluence = 0,
		Enabled = false,
		ClipsDescendants = false,
	})
	local root = UI.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, Parent = gui })
	local scale = UI.make("UIScale", { Scale = factor, Parent = root })
	local label: Label = { root = root, resize = nil :: any, lift = nil :: any, onNear = nil }
	local entry: Entry = { part = part, gui = gui, root = root, scale = scale, size = Vector2.new(width, height), reach = reach, near = false, label = label }
	function label.resize(newWidth: number, newHeight: number)
		entry.size = Vector2.new(newWidth, newHeight)
		apply(entry)
	end
	function label.lift(newAbove: number, through: boolean?)
		gui.StudsOffsetWorldSpace = Vector3.new(0, newAbove, 0)
		gui.AlwaysOnTop = through or not behind
	end
	apply(entry)
	entries[gui] = entry
	gui.Destroying:Once(function()
		entries[gui] = nil
	end)
	gui.Parent = part
	return label
end

function Flottant.start(ctx: any)
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < CHECK then
			return
		end
		since = 0
		local wanted = math.clamp(ctx.scale.Scale, SCALE_MIN, SCALE_MAX)
		local changed = wanted ~= factor
		factor = wanted
		local character = ctx.player.Character
		local body = character and character:FindFirstChild("HumanoidRootPart")
		for _, entry in entries do
			if changed then
				entry.scale.Scale = factor
				apply(entry)
			end
			local distance = math.huge
			if body and body:IsA("BasePart") then
				-- À plat : un texte haut perché compte comme son pied
				local offset = entry.part.Position - body.Position
				distance = Vector2.new(offset.X, offset.Z).Magnitude
			end
			local near = distance <= entry.reach
			if near ~= entry.near then
				show(entry, near)
			end
			if near and entry.label.onNear then
				entry.label.onNear(distance)
			end
		end
	end)
end

return Flottant
