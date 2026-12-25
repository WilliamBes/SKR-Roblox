-- Mesure d'essai de l'entrée dans le jeu, vue du serveur. Jamais livrée : à retirer avant la fusion.
local RunService = game:GetService("RunService")
local DUREE = tonumber(workspace:GetAttribute("EssaiDuree")) or 105
local debut = os.clock()
print(string.format("[mesure serveur] premier script, horloge %.2f, essai « %s »", debut, tostring(workspace:GetAttribute("Essai"))))
type Seconde = { pire: number, formes: number, chez: number, calme: boolean? }
local secondes: { Seconde } = {}
local avant, faites = debut, 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local i = math.floor(now - debut) + 1
	for k = #secondes + 1, i do
		secondes[k] = { pire = 0, formes = 0, chez = 0 }
	end
	local s = secondes[i]
	s.pire = math.max(s.pire, now - avant)
	local total = _G.faites or 0
	s.formes += total - faites
	faites = total
	s.chez = math.max(s.chez, _G.chez or 0)
	s.calme = _G.calme
	_G.chez = 0
	avant = now
end)
task.delay(DUREE, function()
	local texte = {}
	for i, s in secondes do
		table.insert(texte, string.format("%d:%d/%d/%d%s", i - 1, math.round(s.pire * 1000), s.formes, s.chez, if s.calme then "c" else ""))
	end
	print("[mesure serveur] par seconde, pire pas en ms / formes faites / ensemble chez le moteur (c : au calme) : " .. table.concat(texte, " "))
	print("[mesure serveur] formes faites en tout : " .. faites)
end)
