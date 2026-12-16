-- Accès aux traductions : T:get(player.LocaleId, "clé", { valeurs })
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local I18n = require(ReplicatedStorage.Commun.I18n)
local Lang = require(script.Parent.Lang)

return I18n.new(Lang, "en")
