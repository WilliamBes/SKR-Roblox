-- ESSAI_CHRONO : mesures d'essai, à retirer avant de livrer
local RunService = game:GetService("RunService")
local cote = if RunService:IsServer() then "S" else "C"
local Chrono = { calcul = 0, trace = 0, maille = 0, fige = 0, formes = 0, lourdes = {} :: { any } }
function Chrono.dire(nom: string)
	print(string.format("[chrono %s] %.2f %s", cote, os.clock(), nom))
end
function Chrono.bilan(nom: string)
	local list = Chrono.lourdes
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	local texte = {}
	for i = 1, math.min(12, #list) do
		texte[i] = string.format("%s %.0f", list[i][1], list[i][2] * 1000)
	end
	Chrono.dire(string.format("%s : %d formes, calcul %.2f s, trace %.2f s, maillage %.2f s, attente du moteur cumulee %.2f s ; plus longues en ms : %s", nom, Chrono.formes, Chrono.calcul, Chrono.trace, Chrono.maille, Chrono.fige, table.concat(texte, ", ")))
end
return Chrono
