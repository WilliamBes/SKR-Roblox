-- Ce que partagent les menus Récompenses et Progression : les étiquettes d'une récompense, et la ligne d'une mission à encaisser.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Commun.Format)
local Marche = require(ReplicatedStorage.Shared.Marche)
local Recompenses = require(ReplicatedStorage.Shared.Recompenses)
local Fenetres = require(script.Parent.Fenetres)
local UI = require(script.Parent.Composants)

local LigneMission = {}

LigneMission.HEIGHT = 66
LigneMission.BOOST_ICONS = { xp = "⭐", production = "⚡" }
local RARITY_TONES = { "go", "info", "sel" }

-- Ce que contient une récompense, en étiquettes { texte, teinte }, sans phrase à traduire
local function parts(state: any, reward: any): { { any } }
	local list: { { any } } = {}
	if reward.money then
		table.insert(list, { "+" .. Marche.money(Recompenses.money(Config, state, reward.money)), "dark", UI.Colors.cash })
	end
	for rarity, n in reward.seeds or {} do
		if n > 0 then
			table.insert(list, { "🌱 +" .. n, RARITY_TONES[rarity] })
		end
	end
	if reward.boost then
		local kind = reward.boost[1]
		table.insert(list, { LigneMission.BOOST_ICONS[kind] .. " ×" .. Config.Boosts[kind].factor .. " " .. Format.time(reward.boost[2]), "purple" })
	end
	return list
end

-- Jusqu'à quatre étiquettes, empilées ou côte à côte. set(liste) les remplit.
function LigneMission.pills(parent: GuiObject, width: number, place: (number, number) -> UDim2): (any, any) -> ()
	local made: { UI.Pill } = {}
	for i = 1, 4 do
		made[i] = UI.pill({ Size = UDim2.fromOffset(width, 23), Max = 15, Visible = false, ZIndex = 3, Parent = parent }, "", "go")
	end
	return function(state: any, reward: any)
		local list = parts(state, reward)
		for i, pill in made do
			local part = list[i]
			pill.frame.Visible = part ~= nil
			if part then
				pill.frame.Position = place(i, #list)
				pill.set(part[1], part[2], part[3])
			end
		end
	end
end

-- Une mission : dessin, texte, avancée, récompense et bouton. name : nom de son bouton. Renvoie de quoi l'écrire
function LigneMission.row(ctx: any, list: GuiObject, y: number, name: string, onClaim: () -> ()): (any, string, any) -> ()
	local card = Fenetres.card(list, UDim2.fromOffset(10, y), UDim2.new(1, -26, 0, LigneMission.HEIGHT - 6))
	local icon = UI.emoji(card, "🌾", UDim2.new(0, 34, 0.5, 0), 40)
	local title = UI.text({ Position = UDim2.fromOffset(64, 7), Size = UDim2.fromOffset(296, 24), Max = 18, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = card })
	local bar = UI.bar(card, UDim2.fromOffset(64, 36), UDim2.fromOffset(200, 14), "go")
	local count = UI.text({ Position = UDim2.fromOffset(270, 32), Size = UDim2.fromOffset(94, 21), Max = 15, TextColor3 = UI.Colors.ink, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = card })
	local fill = LigneMission.pills(card, 124, function(i, total)
		return UDim2.new(0, 372, 0.5, (i - 1 - total / 2) * 27)
	end)
	local claim = Fenetres.action(card, UDim2.new(1, -140, 0.5, -24), UDim2.fromOffset(128, 44), "go", onClaim, 17)
	claim.button.Name = "Prendre_" .. name
	return function(state: any, kind: string, mission: any)
		card.Visible = mission ~= nil
		if not mission then
			return
		end
		UI.setEmoji(icon, Config.MissionIcons[kind])
		title.Text = ctx.tr("mission_" .. kind, { Format.number(mission.target) })
		bar.set(mission.value / mission.target)
		count.Text = Format.number(math.floor(mission.value)) .. " / " .. Format.number(mission.target)
		fill(state, mission.reward)
		local text, tone = ctx.tr("rewards_claim"), if mission.done then "go" else "off"
		if mission.paid then
			text, tone = ctx.tr("rewards_done"), "card"
		end
		claim.set(text, tone)
	end
end

return LigneMission
