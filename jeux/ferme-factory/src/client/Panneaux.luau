-- Textes écrits dans le monde, dans la langue du joueur : panneaux flottants et invites à appuyer.
-- Le serveur marque les pièces (tags « Panneau » et « Invite ») et donne les clés de texte.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dessins = require(ReplicatedStorage.Shared.Dessins)
local Flottant = require(script.Parent.Flottant)
local UI = require(script.Parent.Composants)

local Panneaux = {}

local WIDTH = 240 -- largeur d'un panneau, en pixels
local CHIP = Vector2.new(140, 36) -- pastille d'un objet compté
local DETAIL = 30 -- hauteur de la ligne des raretés
local FAR = 130 -- studs : un panneau sans distance propre se voit de loin
local MISSING = Color3.fromRGB(255, 150, 138)

type Chip = { icon: string, text: TextLabel, detail: Frame, rarities: { UI.Pill } }

-- Pastille d'un objet : son dessin et son nombre et, dessous, la quantité de chaque rareté. Elles se rangent
-- côte à côte, au milieu.
local function itemChip(parent: Instance, icon: string, index: number, count: number): Chip
	local x = (index - 1 - count / 2) * (CHIP.X + 10) + 5
	local chip = UI.make("Frame", { Position = UDim2.new(0.5, x, 0, 2), Size = UDim2.fromOffset(CHIP.X, CHIP.Y), BackgroundTransparency = 1, Parent = parent })
	local face = UI.surface(chip, "dark", CHIP.Y / 2, 3)
	UI.emoji(face, icon, UDim2.new(0, 22, 0.5, 0), 31)
	local text = UI.text({ Position = UDim2.fromOffset(42, 7), Size = UDim2.new(1, -54, 1, -14), Max = 19, Parent = face })
	local detail = UI.make("Frame", { Position = UDim2.new(0.5, x, 0, CHIP.Y + 10), Size = UDim2.fromOffset(CHIP.X, DETAIL - 6), BackgroundTransparency = 1, Visible = false, Parent = parent })
	local rarities = {}
	local each = (CHIP.X + 4) / #Config.Rarities
	for rarity, info in Config.Rarities do
		rarities[rarity] = UI.pill({ Position = UDim2.fromOffset((rarity - 1) * each, 0), Size = UDim2.new(0, each - 4, 1, 0), Max = 14, Parent = detail }, "0", info.tone)
	end
	return { icon = icon, text = text, detail = detail, rarities = rarities }
end

-- fn(instance) pour chaque instance qui porte le tag, présente ou à venir
function Panneaux.watch(tag: string, fn: (Instance) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(fn, instance)
	end
end

-- Invite d'une ferme : seul son propriétaire la voit
local function ownerOnly(ctx: any, prompt: ProximityPrompt)
	local farm: Instance? = prompt
	while farm and farm.Parent ~= workspace do
		farm = farm.Parent
	end
	if not farm then
		return
	end
	local function show()
		prompt.Enabled = (farm :: Instance):GetAttribute("Owner") == ctx.player.UserId
	end
	show()
	farm:GetAttributeChangedSignal("Owner"):Connect(show)
end

function Panneaux.start(ctx: any)
	Panneaux.watch("Panneau", function(part)
		if not part:IsA("BasePart") or part:FindFirstChild("PanneauTexte") then
			return
		end
		local icon = part:GetAttribute("SignIcon") or ""
		local drawn = Dessins.icons[icon] ~= nil
		local above = (part:GetAttribute("SignHeight") or 6) - 1.5
		local sign = Flottant.new(part, "PanneauTexte", WIDTH, 60, above, part:GetAttribute("SignReach") or FAR)
		local root = sign.root
		-- De haut en bas : l'icône dessinée, puis les textes : le nom, le compteur et les objets comptés
		local top = if drawn then 48 else 0
		if drawn then
			UI.emoji(root, icon, UDim2.new(0.5, 0, 0, 23), 46)
		end
		local texts = UI.make("Frame", { Name = "Textes", Position = UDim2.fromOffset(0, top), BackgroundTransparency = 1, Parent = root })
		local label = UI.text({ Size = UDim2.new(1, 0, 0, 28), Max = 23, Parent = texts })
		local counter = UI.text({ Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 22), Max = 18, Parent = texts })
		local row = UI.make("Frame", { Size = UDim2.new(1, 0, 0, CHIP.Y + DETAIL), BackgroundTransparency = 1, Parent = texts })
		local chips: { Chip } = {}
		local detailed = false

		local function arrange()
			local height = if counter.Text ~= "" then 52 else 30
			row.Position = UDim2.fromOffset(0, height)
			if #chips > 0 then
				height += CHIP.Y + 10 + (if detailed then DETAIL else 0)
			end
			texts.Size = UDim2.new(1, 0, 0, height)
			sign.resize(math.max(WIDTH, #chips * (CHIP.X + 10)), top + height)
		end
		-- SignValue : un compteur que le serveur tient à jour, écrit sous le nom. SignName : ce que le panneau
		-- concerne, écrit en titre.
		local function write()
			local text = ctx.tr(part:GetAttribute("SignKey"))
			local value = part:GetAttribute("SignValue") or ""
			-- Le nom passe en titre, et ce que fait le panneau dessous
			local name = part:GetAttribute("SignName")
			if name then
				text, value = ctx.tr(name), text
			end
			label.Text = if icon ~= "" and not drawn then icon .. " " .. text else text
			counter.Text = value
			arrange()
		end
		part:GetAttributeChangedSignal("SignValue"):Connect(write)
		part.Destroying:Once(ctx.onLanguage(write))

		-- SignItems : des objets comptés, chacun dans sa pastille ; ceux qui manquent sont en rouge
		local function items()
			local parts: { { string } } = {}
			for word in string.gmatch(part:GetAttribute("SignItems") or "", "[^;]+") do
				table.insert(parts, string.split(word, "|"))
			end
			-- D'autres objets que la dernière fois : toutes les pastilles sont à redessiner
			local same = #chips == #parts
			for i, fields in parts do
				same = same and chips[i].icon == fields[1]
			end
			if not same then
				row:ClearAllChildren()
				chips = {}
				for i, fields in parts do
					chips[i] = itemChip(row, fields[1], i, #parts)
				end
			end
			detailed = false
			for i, fields in parts do
				local chip = chips[i]
				chip.text.Text = fields[3]
				UI.paint(chip.text, if fields[2] == "1" then UI.Colors.cream else MISSING)
				chip.detail.Visible = fields[4] ~= nil
				if fields[4] then
					detailed = true
					for rarity, amount in string.split(fields[4], ",") do
						chip.rarities[rarity].set(amount)
					end
				end
			end
			arrange()
		end
		write()
		items()
		part:GetAttributeChangedSignal("SignItems"):Connect(items)
	end)

	Panneaux.watch("Lettres", function(label)
		if label:IsA("TextLabel") then
			local function write()
				label.Text = ctx.tr(label:GetAttribute("TextKey"))
			end
			write()
			label.Destroying:Once(ctx.onLanguage(write))
		end
	end)

	Panneaux.watch("Invite", function(prompt)
		if prompt:IsA("ProximityPrompt") then
			prompt.Style = Enum.ProximityPromptStyle.Custom -- dessinée par Invites
			local function translate()
				prompt.ActionText = ctx.tr(prompt:GetAttribute("TextKey"))
			end
			translate()
			prompt:GetAttributeChangedSignal("TextKey"):Connect(translate)
			prompt.Destroying:Once(ctx.onLanguage(translate))
			if prompt:GetAttribute("FarmOnly") then
				ownerOnly(ctx, prompt)
			end
		end
	end)
end

return Panneaux
