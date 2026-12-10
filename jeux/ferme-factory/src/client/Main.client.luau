-- Point d'entrée du client : crée le contexte partagé, démarre les modules d'interface, puis écoute le serveur.
local Contexte = require(script.Parent.Contexte)

local ctx = Contexte.new()

ctx.listen()
