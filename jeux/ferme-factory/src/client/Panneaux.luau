-- Textes écrits dans le monde, dans la langue du joueur : panneaux flottants et invites à appuyer.
-- Le serveur marque les pièces (tags « Panneau » et « Invite ») et donne les clés de texte.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dessins = require(ReplicatedStorage.Shared.Dessins)

local UI = require(script.Parent.Composants)

local Panneaux = {}

local CHIP = Vector2.new(132, 40) -- pastille d'un objet compté, en pixels
local MISSING = Color3.fromRGB(255, 120, 105)

-- Pastille d'un objet : son dessin et son nombre. Elles se rangent côte à côte, au milieu.
local function itemChip(parent: Instance, icon: string, index: number, count: number): { icon: string, text: TextLabel }
	local chip = UI.make("Frame", {
		Position = UDim2.new(0.5, (index - 1 - count / 2) * (CHIP.X + 8) + 4, 0, 0),
		Size = UDim2.fromOffset(CHIP.X, CHIP.Y),
		BackgroundColor3 = UI.Colors.chip,
		BackgroundTransparency = 0.25,
		Parent = parent,
	}, { UI.corner(14) })
	UI.emoji(chip, icon, UDim2.new(0, 22, 0.5, 0), 34)
	local text = UI.text({ Position = UDim2.fromOffset(42, 7), Size = UDim2.new(1, -50, 1, -14), Text = "", Parent = chip })
	return { icon = icon, text = text }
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
		local gui = UI.make("BillboardGui", {
			Name = "PanneauTexte",
			Size = UDim2.fromOffset(190, 52),
			StudsOffsetWorldSpace = Vector3.new(0, part:GetAttribute("SignHeight") or 6, 0),
			MaxDistance = 130,
			AlwaysOnTop = true,
			Parent = part,
		})
		local icon = part:GetAttribute("SignIcon") or ""
		local label = UI.text({ Size = UDim2.fromScale(1, 1), Text = "", TextColor3 = UI.Colors.cream, Parent = gui })
		-- Une icône dessinée se pose au-dessus du texte
		local drawn = Dessins.icons[icon] ~= nil
		if drawn then
			gui.Size = UDim2.fromOffset(190, 98)
			label.Position = UDim2.fromOffset(0, 46)
			label.Size = UDim2.new(1, 0, 0, 52)
			label.TextYAlignment = Enum.TextYAlignment.Bottom
			UI.emoji(gui, icon, UDim2.new(0.5, 0, 0, 23), 44)
		end
		-- SignValue : un compteur que le serveur tient à jour, écrit sous le nom. SignName : ce que le panneau
		-- concerne, écrit au-dessus.
		local function write()
			local text = ctx.tr(part:GetAttribute("SignKey"))
			local name = part:GetAttribute("SignName")
			if name then
				text = ctx.tr(name) .. "\n" .. text
			end
			if icon ~= "" and not drawn then
				text = icon .. " " .. text
			end
			local value = part:GetAttribute("SignValue")
			label.Text = if value then text .. "\n" .. value else text
		end
		write()
		part:GetAttributeChangedSignal("SignValue"):Connect(write)
		part.Destroying:Once(ctx.onLanguage(write))

		-- SignItems : des objets comptés, chacun dans sa pastille ; ceux qui manquent sont en rouge
		local plainHeight = gui.Size.Y.Offset
		local chips: { { icon: string, text: TextLabel } } = {}
		local row = UI.make("Frame", { Position = UDim2.fromOffset(0, plainHeight), Size = UDim2.new(1, 0, 0, CHIP.Y), BackgroundTransparency = 1, Parent = gui })
		local function items()
			local words = part:GetAttribute("SignItems")
			local parts = if words and words ~= "" then string.split(words, ";") else {}
			for i, word in parts do
				local fields = string.split(word, "|")
				local chip = chips[i]
				if not chip or chip.icon ~= fields[1] or #chips ~= #parts then
					row:ClearAllChildren()
					chips = {}
					for j, other in parts do
						chips[j] = itemChip(row, string.split(other, "|")[1], j, #parts)
					end
					chip = chips[i]
				end
				chip.text.Text = fields[3]
				chip.text.TextColor3 = if fields[2] == "1" then UI.Colors.cream else MISSING
			end
			gui.Size = UDim2.fromOffset(math.max(190, #parts * (CHIP.X + 8)), plainHeight + (if #parts > 0 then CHIP.Y + 4 else 0))
		end
		items()
		part:GetAttributeChangedSignal("SignItems"):Connect(items)
	end)

	Panneaux.watch("Invite", function(prompt)
		if prompt:IsA("ProximityPrompt") then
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
