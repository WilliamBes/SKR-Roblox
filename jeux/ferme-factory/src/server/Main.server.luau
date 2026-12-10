-- Point d'entrée du serveur : chaque service se branche sur la session, puis les joueurs sont chargés.
local Services = script.Parent.Services
local Session = require(Services.Session)

Session.start()
