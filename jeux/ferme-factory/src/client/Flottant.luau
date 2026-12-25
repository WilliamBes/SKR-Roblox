-- Textes flottants au-dessus d'une pièce du monde. Ils gardent la même taille à l'écran et n'apparaissent
-- que si le personnage est assez près, une fois l'écran de chargement levé.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Composants)

local Flottant = {}

local CHECK = 0.15 -- secondes entre deux mesures de distance
local SCALE_MIN, SCALE_MAX = 0.7, 1.1
local SMALLEST = 0.7 -- de loin, un texte qui rétrécit garde au moins cette part de sa taille
local STEP = 0.03 -- il ne change de taille que par pas de cette part
local POP = TweenInfo.new(0.2, Enum.EasingStyle.Back)
local GONE = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FADE = TweenInfo.new(0.25, Enum.EasingStyle.Quad)
local MARGIN = 2 -- studs de plus pour s'effacer que pour apparaître : rien ne clignote à la limite

export type Label = {
	root: Frame, -- où placer le contenu
	resize: (number, number) -> (),
	lift: (number, boolean?) -> (), -- change sa hauteur au-dessus de la pièce ; true : visible même derrière un objet
	hide: (boolean) -> (), -- le retire, même tout près
	onNear: ((Vector3) -> ())?, -- appelée à chaque mesure, avec la place du joueur
}
type Entry = {
	part: BasePart,
	gui: BillboardGui,
	root: Frame,
	scale: UIScale,
	size: Vector2,
	reach: number,
	near: boolean,
	hidden: boolean,
	full: number?, -- au-delà de cette distance de l'œil, il rétrécit avec ce qu'il surmonte
	zoom: number, -- sa taille du moment, de SMALLEST à 1
	label: Label,
}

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
		entry.scale.Scale = factor * entry.zoom * 0.6
		TweenService:Create(entry.scale, POP, { Scale = factor * entry.zoom }):Play()
		return
	end
	local tween = TweenService:Create(entry.scale, GONE, { Scale = factor * entry.zoom * 0.3 })
	tween.Completed:Once(function()
		if not entry.near then
			entry.gui.Enabled = false
		end
	end)
	tween:Play()
end

-- above : hauteur du bas du texte au-dessus de la pièce, en studs ; reach : distance d'apparition, en studs ; behind : ce qui
-- passe devant le cache, au lieu de le laisser voir ; full : distance de l'œil au-delà de laquelle il rétrécit (sinon jamais)
function Flottant.new(part: BasePart, name: string, width: number, height: number, above: number, reach: number, behind: boolean?, full: number?): Label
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
	local label: Label = { root = root, resize = nil :: any, lift = nil :: any, hide = nil :: any, onNear = nil }
	local entry: Entry = {
		part = part,
		gui = gui,
		root = root,
		scale = scale,
		size = Vector2.new(width, height),
		reach = reach,
		near = false,
		hidden = false,
		full = full,
		zoom = 1,
		label = label,
	}
	function label.resize(newWidth: number, newHeight: number)
		entry.size = Vector2.new(newWidth, newHeight)
		apply(entry)
	end
	function label.lift(newAbove: number, through: boolean?)
		gui.StudsOffsetWorldSpace = Vector3.new(0, newAbove, 0)
		gui.AlwaysOnTop = through or not behind
	end
	function label.hide(hidden: boolean)
		entry.hidden = hidden
	end
	apply(entry)
	entries[gui] = entry
	gui.Destroying:Once(function()
		entries[gui] = nil
	end)
	gui.Parent = part
	return label
end

-- De loin, un texte flottant n'est qu'un dessin ; ce qui s'écrit dessous arrive en fondu quand on s'approche. picture : le
-- dessin, posé à high avec ses textes, à low sans eux ; from : le point d'où se mesure near, en studs et à plat
function Flottant.approach(label: Label, texts: CanvasGroup, picture: Frame, high: UDim2, low: UDim2, near: number, from: () -> Vector3)
	local close = false
	texts.Visible, texts.GroupTransparency = false, 1
	picture.Position = low
	function label.onNear(spot: Vector3)
		local offset = from() - spot
		local now = Vector2.new(offset.X, offset.Z).Magnitude <= near + (if close then MARGIN else 0)
		if now == close then
			return
		end
		close = now
		TweenService:Create(picture, FADE, { Position = if now then high else low }):Play()
		texts.Visible = true
		local fade = TweenService:Create(texts, FADE, { GroupTransparency = if now then 0 else 1 })
		fade.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				texts.Visible = close
			end
		end)
		fade:Play()
	end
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
		local eye = workspace.CurrentCamera.CFrame.Position
		local playing = ctx.gui.Enabled -- pendant le chargement, l'interface est cachée (voir Contexte)
		for _, entry in entries do
			if entry.full then
				entry.zoom = math.clamp(entry.full / math.max(1, (entry.part.Position - eye).Magnitude), SMALLEST, 1)
			end
			if changed then
				apply(entry)
			end
			if changed or (entry.near and math.abs(entry.scale.Scale / factor - entry.zoom) > STEP) then
				entry.scale.Scale = factor * entry.zoom
			end
			local distance = math.huge
			if body and body:IsA("BasePart") then
				-- À plat : un texte haut perché compte comme son pied
				local offset = entry.part.Position - body.Position
				distance = Vector2.new(offset.X, offset.Z).Magnitude
			end
			local near = playing and distance <= entry.reach and not entry.hidden
			if near ~= entry.near then
				show(entry, near)
			end
			if near and entry.label.onNear then
				entry.label.onNear((body :: BasePart).Position)
			end
		end
	end)
end

return Flottant
