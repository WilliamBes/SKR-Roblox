-- Mesure d'essai de l'entrée dans le jeu, vue du serveur. Jamais livrée : à retirer avant la fusion.
local RunService = game:GetService("RunService")
local debut = os.clock()
print(string.format("[mesure serveur] premier script, horloge %.2f", debut))
local secondes: { number } = {}
local avant = debut
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local i = math.floor(now - debut) + 1
	secondes[i] = math.max(secondes[i] or 0, now - avant)
	avant = now
end)
task.delay(105, function()
	local texte = {}
	for i = 1, 105 do
		table.insert(texte, string.format("%d:%d", i - 1, math.round((secondes[i] or 0) * 1000)))
	end
	print("[mesure serveur] pire pas par seconde en ms : " .. table.concat(texte, " "))
end)
