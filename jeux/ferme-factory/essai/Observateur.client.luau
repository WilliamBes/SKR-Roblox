-- Mesure d'essai de l'entrée dans le jeu, vue de l'appareil. Jamais livrée : à retirer avant la fusion.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local debut = os.clock()
local player = Players.LocalPlayer
local lignes: { string } = {}
local function dire(texte: string)
	table.insert(lignes, string.format("%.2f %s", os.clock() - debut, texte))
	print(string.format("[mesure] %.2f %s", os.clock() - debut, texte))
end
dire(string.format("premier script du joueur (horloge %.2f)", debut))

local Stats = game:GetService("Stats")
local DUREE = tonumber(workspace:GetAttribute("EssaiDuree")) or 110
type Seconde = { images: number, pire: number, formes: number, neuves: number, rendu: number, gpu: number, coeur: number, physique: number }
local secondes: { Seconde } = {}
local maillages: { [string]: boolean } = {}
local function seconde()
	local i = math.floor(os.clock() - debut) + 1
	for k = #secondes + 1, i do
		secondes[k] = { images = 0, pire = 0, formes = 0, neuves = 0, rendu = 0, gpu = 0, coeur = 0, physique = 0 }
	end
	return secondes[i]
end
local pieces = 0
workspace.DescendantAdded:Connect(function(x)
	if x:IsA("BasePart") then
		pieces += 1
		if x:IsA("MeshPart") then
			local s = seconde()
			s.formes += 1
			local id = tostring(x.MeshId)
			if not maillages[id] then
				maillages[id] = true
				s.neuves += 1
			end
		end
	end
end)
-- Essai : cacher chaque copie de la réserve deux secondes après son arrivée. Garde-t-on le bénéfice, sans la dessiner ?
local CACHER = false
if CACHER then
	task.spawn(function()
		local reserve = workspace:WaitForChild("Reserve", 60)
		local function cacher(x: Instance)
			task.delay(2, function()
				(x :: BasePart).LocalTransparencyModifier = 1
			end)
		end
		if reserve then
			reserve.ChildAdded:Connect(cacher)
			for _, x in reserve:GetChildren() do
				cacher(x)
			end
		end
	end)
end
local avant = os.clock()
local rendu = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local s = seconde()
	rendu = now
	s.images += 1
	s.pire = math.max(s.pire, now - avant)
	-- Où passe le temps d'une image, d'après le moteur (secondes, additionnées sur la seconde)
	s.rendu += Stats.RenderCPUFrameTime
	s.gpu += Stats.RenderGPUFrameTime
	s.coeur += Stats.HeartbeatTime
	s.physique += Stats.PhysicsStepTime
	avant = now
end)

local vus: { [string]: boolean } = {}
local function une(cle: string, texte: string?)
	if not vus[cle] then
		vus[cle] = true
		dire(texte or cle)
	end
end
local leve: number? = nil
task.spawn(function()
	local screens = player:WaitForChild("PlayerGui")
	while os.clock() - debut < DUREE do
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			une("personnage")
		end
		if player:GetAttribute("Pret") then
			une("pret", `le serveur a fini l'entree ({pieces} pieces sur l'appareil)`)
		end
		local interface = screens:FindFirstChild("Interface")
		if interface then
			une("interface creee")
			if interface:GetAttribute("Prete") or #interface:GetDescendants() > 400 then
				une("interface prete")
			end
		end
		if screens:FindFirstChild("Chargement") then
			une("ecran de chargement")
		elseif vus["ecran de chargement"] then
			if not leve then
				leve = os.clock() - debut
			end
			une("leve", `=== ECRAN LEVE : le joueur joue ({pieces} pieces sur l'appareil)`)
			if not screens:FindFirstChild("ChargementLeve") then
				une("ecran retire")
			end
		end
		for _, x in ReplicatedStorage:GetChildren() do
			if string.match(x.Name, "^Formes[PL]") then
				une("livraison " .. x.Name)
			end
		end
		local monde = workspace:FindFirstChild("Monde")
		if monde then
			for _, x in monde:GetChildren() do
				if x:IsA("Folder") or x:IsA("Model") then
					une("zone " .. x.Name)
				end
			end
		end
		RunService.Heartbeat:Wait()
	end
	local texte = {}
	for i, s in secondes do
		table.insert(texte, string.format("%d:%d/%d/%d", i - 1, s.images, math.round(s.pire * 1000), s.formes))
	end
	print("[mesure] par seconde, images / pire image en ms / formes recues : " .. table.concat(texte, " "))
	local temps = {}
	for i, s in secondes do
		table.insert(temps, string.format("%d:%d/%.2f/%.2f/%.2f/%.2f", i - 1, s.neuves, s.rendu, s.gpu, s.coeur, s.physique))
	end
	print("[mesure] par seconde, maillages nouveaux / rendu / carte graphique / coeur / physique (sommes brutes du moteur) : " .. table.concat(temps, " "))
	print(string.format("[mesure] derniere image selon le moteur : rendu %.3f, carte graphique %.3f, coeur %.3f, physique %.3f, image %.3f", Stats.RenderCPUFrameTime, Stats.RenderGPUFrameTime, Stats.HeartbeatTime, Stats.PhysicsStepTime, Stats.FrameTime))
	if leve then
		local function moyenne(de: number, a: number): string
			local n, total, pire, lentes = 0, 0, 0, 0
			for i = math.floor(leve :: number + de) + 2, math.floor(leve :: number + a) + 1 do
				local s = secondes[i]
				if s then
					n += 1
					total += s.images
					pire = math.max(pire, s.pire)
					if s.images < 30 then
						lentes += 1
					end
				end
			end
			return string.format("%d a %d s : %.0f images par seconde, pire image %d ms, %d secondes sous 30", de, a, total / math.max(1, n), math.round(pire * 1000), lentes)
		end
		print("[mesure] apres le lever, " .. moyenne(0, 5) .. " | " .. moyenne(5, 15) .. " | " .. moyenne(15, 30) .. " | " .. moyenne(30, 60))
	end
	print(`[mesure] fin : {pieces} pieces recues, dernier rendu il y a {math.round((os.clock() - rendu) * 1000)} ms`)
	-- Ce que coûte la réserve quand la caméra regarde vers elle : chaque vue avec, puis sans, deux fois
	local reserve = workspace:FindFirstChild("Reserve")
	if reserve then
		print(`[mesure] reserve : {#reserve:GetChildren()} copies`)
		local camera = workspace.CurrentCamera
		local function vue(de: Vector3, vers: Vector3, angle: number): CFrame
			local plat = Vector3.new(vers.X - de.X, 0, vers.Z - de.Z).Unit
			return CFrame.lookAt(de, de + plat * math.cos(math.rad(angle)) - Vector3.yAxis * math.sin(math.rad(angle)))
		end
		local milieu = Vector3.zero
		local vues = {
			{ "depart, vers le champ, 8 degres", vue(Vector3.new(198, 8, 2), Vector3.new(198, 0, -100), 8) },
			{ "fond de la ferme 1, vers le village, 20 degres", vue(Vector3.new(430, 14, 0), milieu, 20) },
			{ "fond de la ferme 1, vers le village, 35 degres", vue(Vector3.new(430, 18, 0), milieu, 35) },
			{ "village, 45 degres vers le bas", vue(Vector3.new(60, 18, 0), milieu, 45) },
			{ "juste au-dessus, tout droit vers le bas", vue(Vector3.new(0, 30, 0), Vector3.new(1, 0, 0), 89) },
		}
		camera.CameraType = Enum.CameraType.Scriptable
		for _, v in vues do
			local textes = {}
			for _, avec in { true, false, true, false } do
				reserve.Parent = if avec then workspace else nil
				camera.CFrame = v[2] :: CFrame
				task.wait(1.5)
				local dessins, ombres, triangles, image, carte = 0, 0, 0, 0, 0
				for _ = 1, 60 do
					RunService.RenderStepped:Wait()
					camera.CFrame = v[2] :: CFrame
					dessins += Stats.SceneDrawcallCount / 60
					ombres += Stats.ShadowsDrawcallCount / 60
					triangles += Stats.SceneTriangleCount / 60
					image += Stats.RenderCPUFrameTime / 60
					carte += Stats.RenderGPUFrameTime / 60
				end
				table.insert(textes, string.format("%s : %d dessins, %d ombres, %d triangles, image %.2f, carte %.2f", if avec then "avec" else "sans", dessins, ombres, triangles, image * 1000, carte * 1000))
			end
			print(`[mesure] cout de la reserve, {v[1]} | {table.concat(textes, " | ")}`)
		end
		reserve.Parent = workspace
		camera.CameraType = Enum.CameraType.Custom
	end
	-- Les pieces presentes a la fin, par dossier, puis par sorte de parent : a comparer d'une version a l'autre
	local dossiers: { [string]: number }, parents: { [string]: number } = {}, {}
	for _, x in workspace:GetDescendants() do
		if x:IsA("BasePart") then
			local haut = x :: Instance
			while haut.Parent and haut.Parent ~= workspace do
				haut = haut.Parent :: Instance
			end
			local cle = if haut == player.Character then "personnage" else haut.Name
			dossiers[cle] = (dossiers[cle] or 0) + 1
			local parent = (x.Parent :: Instance).Name
			parents[parent] = (parents[parent] or 0) + 1
		end
	end
	local function ligne(t: { [string]: number }): string
		local noms = {}
		for nom, n in t do
			table.insert(noms, `{nom} {n}`)
		end
		table.sort(noms)
		return table.concat(noms, " | ")
	end
	print("[mesure] pieces presentes par dossier : " .. ligne(dossiers))
	print("[mesure] pieces presentes par parent : " .. ligne(parents))
end)
