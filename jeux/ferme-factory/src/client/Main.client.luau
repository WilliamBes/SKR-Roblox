-- Point d'entrée du client : crée le contexte partagé, démarre les modules d'interface, puis écoute le serveur.
local Animations = require(script.Parent.Animations)
local Contexte = require(script.Parent.Contexte)
local Cultures = require(script.Parent.Cultures)
local Fenetres = require(script.Parent.Fenetres)
local Hud = require(script.Parent.Hud)
local Inventaire = require(script.Parent.Inventaire)
local Messages = require(script.Parent.Messages)
local Panneaux = require(script.Parent.Panneaux)
local UI = require(script.Parent.Composants)

local ctx: any = Contexte.new()
ctx.fenetres = Fenetres.new(ctx.gui)

Hud.start(ctx)
Messages.start(ctx)
Panneaux.start(ctx)
Animations.start(ctx)
Cultures.start(ctx)
Inventaire.start(ctx)

ctx.addButton("Maison", "🏠", "ui_home", UI.Colors.green, function()
	ctx.fenetres.close()
	ctx.send("home")
end)

ctx.listen()
