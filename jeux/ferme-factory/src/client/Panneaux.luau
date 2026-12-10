-- Textes écrits dans le monde, dans la langue du joueur : panneaux flottants et invites à appuyer.
-- Le serveur marque les pièces (tags « Panneau » et « Invite ») et donne les clés de texte.
local CollectionService = game:GetService("CollectionService")

local UI = require(script.Parent.Composants)

local Panneaux = {}

local function watch(tag: string, fn: (Instance) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(fn, instance)
	end
end

function Panneaux.start(ctx: any)
	watch("Panneau", function(part)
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
		local text = ctx.tr(part:GetAttribute("SignKey"))
		UI.text({ Size = UDim2.fromScale(1, 1), Text = if icon ~= "" then icon .. " " .. text else text, TextColor3 = UI.Colors.cream, Parent = gui })
	end)

	watch("Invite", function(prompt)
		if prompt:IsA("ProximityPrompt") then
			local function translate()
				prompt.ActionText = ctx.tr(prompt:GetAttribute("TextKey"))
			end
			translate()
			prompt:GetAttributeChangedSignal("TextKey"):Connect(translate)
		end
	end)
end

return Panneaux
