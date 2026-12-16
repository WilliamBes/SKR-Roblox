-- Textes écrits dans le monde, dans la langue du joueur : panneaux flottants et invites à appuyer.
-- Le serveur marque les pièces (tags « Panneau » et « Invite ») et donne les clés de texte.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dessins = require(ReplicatedStorage.Shared.Dessins)

local UI = require(script.Parent.Composants)

local Panneaux = {}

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
			UI.emoji(gui, icon, UDim2.new(0.5, 0, 0, 23), 44)
		end
		-- SignValue : un compteur que le serveur tient à jour, écrit sous le nom
		local function write()
			local text = ctx.tr(part:GetAttribute("SignKey"))
			if icon ~= "" and not drawn then
				text = icon .. " " .. text
			end
			local value = part:GetAttribute("SignValue")
			label.Text = if value then text .. "\n" .. value else text
		end
		write()
		part:GetAttributeChangedSignal("SignValue"):Connect(write)
	end)

	Panneaux.watch("Invite", function(prompt)
		if prompt:IsA("ProximityPrompt") then
			local function translate()
				prompt.ActionText = ctx.tr(prompt:GetAttribute("TextKey"))
			end
			translate()
			prompt:GetAttributeChangedSignal("TextKey"):Connect(translate)
			if prompt:GetAttribute("FarmOnly") then
				ownerOnly(ctx, prompt)
			end
		end
	end)
end

return Panneaux
