-- De loin, chaque objet détaillé du monde laisse la place à sa version allégée (voir Formes.leger) : les détails qu'elle n'a
-- plus ne feraient que quelques points à l'écran. Le monde est découpé en carrés : ce que contient un carré change
-- ensemble, un peu à chaque image. Un appareil qui peine rapproche l'échange (voir shared/Aisance).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Aisance = require(ReplicatedStorage.Shared.Aisance)
local Config = require(ReplicatedStorage.Shared.Config)
local Telechargement = require(ReplicatedStorage.Shared.Telechargement)

local Lointain = {}

local FAR = Config.Far
local CACHE = -300 -- plus bas, un objet est rangé sous la carte (voir Convoyeurs) : il ressortira tel qu'il est

-- forme : sa version allégée, ou un dossier vide si on n'en voit plus rien ; copie : cette forme, posée à sa place ; loin : ce
-- qu'on montre
type Piece = { part: MeshPart, forme: Instance, copie: MeshPart?, loin: boolean, carre: Carre }
-- low, high : la boîte qui contient ses pièces ; mobile : la seule pièce d'un carré qui se déplace avec elle ; loin : ce que
-- ses pièces doivent montrer ; suite : la prochaine à changer, s'il attend ; rang : sa place dans la liste ; tour : le chemin que
-- l'œil doit avoir fait pour qu'il puisse changer, s'il ne bouge pas
type Carre = { low: Vector3, high: Vector3, mobile: MeshPart?, pieces: { Piece }, loin: boolean, suite: number?, rang: number, tour: number }

local pieces: { [Instance]: Piece } = {}
local dossier = Instance.new("Folder")
dossier.Name = "Lointain"

local function copier(piece: Piece, forme: MeshPart)
	local part = piece.part
	local copie = forme:Clone()
	local scale = part.Size / (forme:GetAttribute("Taille") :: Vector3)
	local centre = CFrame.new((forme:GetAttribute("Centre") :: Vector3) * scale)
	copie.Size *= scale
	copie.CFrame = part.CFrame * centre
	copie.Color, copie.Material, copie.Reflectance = part.Color, part.Material, part.Reflectance
	copie.Transparency, copie.CastShadow = part.Transparency, part.CastShadow
	if piece.carre.mobile then
		copie.Anchored, copie.Massless = false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = part, copie, centre
		weld.Parent = copie
	end
	if part:GetAttribute("Rang") then -- la récolte d'une caisse, qui se montre selon ce qu'il en reste
		part:GetPropertyChangedSignal("Transparency"):Connect(function()
			copie.Transparency = part.Transparency
		end)
	end
	copie.Parent = dossier
	piece.copie = copie
end

local function echanger(piece: Piece, loin: boolean)
	local forme = piece.forme
	if loin and not piece.copie and forme:IsA("MeshPart") then
		copier(piece, forme)
	end
	local copie = piece.copie
	if copie then
		copie.LocalTransparencyModifier = if loin then 0 else 1
	end
	piece.part.LocalTransparencyModifier = if loin then 1 else 0
	piece.loin = loin
end

-- Cette pièce est-elle remplacée par sa version allégée ? Sa transparence n'est alors à personne d'autre
function Lointain.remplace(part: BasePart): boolean
	local piece = pieces[part]
	return piece ~= nil and piece.loin
end

function Lointain.start()
	local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local pixels = if phone then FAR.pixels.phone else FAR.pixels.computer
	local swaps = if phone then FAR.swaps.phone else FAR.swaps.computer

	local formes: { [number]: Instance } = {}
	local attendues: { [number]: { [MeshPart]: boolean } } = {} -- pièces dont la version allégée n'est pas encore là
	local carres: { [string]: Carre } = {}
	local fixes: { Carre }, mobiles: { Carre } = {}, {}
	local file: { Carre } = {} -- ceux qui ont des pièces à changer

	local function attendre(carre: Carre, devant: boolean)
		if not carre.suite then
			table.insert(file, if devant then 1 else #file + 1, carre)
		end
		carre.suite = 1
	end

	local function nouveau(low: Vector3, high: Vector3, mobile: MeshPart?): Carre
		local liste = if mobile then mobiles else fixes
		local carre: Carre = { low = low, high = high, mobile = mobile, pieces = {}, loin = false, rang = #liste + 1, tour = 0 }
		table.insert(liste, carre)
		return carre
	end

	local function ajouter(part: MeshPart, forme: Instance)
		local at, half, cf = part.Position, part.Size / 2, part.CFrame
		local carre
		-- Ce qu'un personnage porte ou conduit n'est pas ancré
		if part:GetAttribute("Mobile") or not part.Anchored then
			carre = nouveau(-half, half, part)
		else
			local right, up, back = cf.XVector * half.X, cf.YVector * half.Y, cf.ZVector * half.Z
			local reach = right:Abs() + up:Abs() + back:Abs()
			local key = `{at.X // FAR.side},{at.Z // FAR.side}`
			carre = carres[key] or nouveau(at - reach, at + reach)
			carres[key] = carre
			carre.low, carre.high = carre.low:Min(at - reach), carre.high:Max(at + reach)
			carre.tour = 0
		end
		local piece: Piece = { part = part, forme = forme, loin = false, carre = carre }
		pieces[part] = piece
		table.insert(carre.pieces, piece)
		if carre.loin then
			attendre(carre, false)
		end
	end

	local function retirer(piece: Piece)
		local carre = piece.carre
		local list = carre.pieces
		list[table.find(list, piece) :: number] = list[#list]
		list[#list] = nil
		if carre.suite then
			carre.suite = 1
		end
		if carre.mobile then
			local last = mobiles[#mobiles]
			mobiles[carre.rang], last.rang = last, carre.rang
			mobiles[#mobiles] = nil
		end
		if piece.copie then
			piece.copie:Destroy()
		end
		-- L'objet peut revenir dans le monde : qu'il s'y voie
		if piece.loin then
			piece.part.LocalTransparencyModifier = 0
		end
	end

	local function voir(instance: Instance)
		local numero = instance:GetAttribute("Loin") :: number?
		if numero and instance:IsA("MeshPart") and not pieces[instance] then
			local forme = formes[numero]
			if forme then
				ajouter(instance, forme)
			else
				attendues[numero] = attendues[numero] or {}
				attendues[numero][instance] = true
			end
		end
	end
	-- Celle qui se télécharge n'est prise qu'une fois là : sans elle, l'objet disparaîtrait un instant à l'échange
	local function recevoir(forme: Instance)
		if not Telechargement.attendre(Telechargement.formes({ forme }, {}), Config.Registered.far) then
			return
		end
		local numero = tonumber(forme.Name) :: number
		formes[numero] = forme
		local parts = attendues[numero]
		attendues[numero] = nil
		if parts then
			for part in parts do
				ajouter(part, forme)
			end
		end
	end

	dossier.Parent = workspace
	workspace.DescendantAdded:Connect(voir)
	workspace.DescendantRemoving:Connect(function(instance)
		local numero = instance:GetAttribute("Loin") :: number?
		local parts = numero and attendues[numero]
		if parts then
			parts[instance :: MeshPart] = nil
		end
		local piece = pieces[instance]
		if piece then
			pieces[instance] = nil
			retirer(piece)
		end
	end)
	for _, instance in workspace:GetDescendants() do
		voir(instance)
	end
	task.spawn(function()
		local arrivees = ReplicatedStorage:WaitForChild("FormesLoin", math.huge)
		arrivees.ChildAdded:Connect(recevoir)
		for _, forme in arrivees:GetChildren() do
			task.spawn(recevoir, forme)
		end
	end)

	local aisance = Aisance.new(FAR.rhythm)
	local fixe, mobile = 0, 0 -- où en est le tour de chaque liste
	local chemin, avant, limite = 0, Vector3.zero, 0 -- celui qu'a fait l'œil, d'où il vient, et la distance d'échange
	-- Que doit montrer ce carré, à cette distance ? Renvoie de combien l'œil peut bouger sans que cela change
	local function regarder(carre: Carre, distance: number): number
		local loin = distance > (if carre.loin then limite else limite * FAR.margin)
		if loin ~= carre.loin then
			carre.loin = loin
			attendre(carre, not loin)
		end
		return math.min(math.abs(distance - limite), math.abs(distance - limite * FAR.margin))
	end
	RunService.PreRender:Connect(function(dt)
		local ease = Aisance.step(aisance, FAR.rhythm, dt)
		local camera = workspace.CurrentCamera
		local eye = camera.CFrame.Position
		local limit = ease * FAR.grain / pixels * camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView / 2))
		chemin += (eye - avant).Magnitude + (if limit == limite then 0 else 1e5) -- une autre distance : tous sont à revoir
		avant, limite = eye, limit
		for _ = 1, math.min(#fixes, FAR.cells.still) do
			fixe = fixe % #fixes + 1
			local carre = fixes[fixe]
			if chemin >= carre.tour then
				carre.tour = chemin + regarder(carre, (eye:Max(carre.low):Min(carre.high) - eye).Magnitude)
			end
		end
		for _ = 1, math.min(#mobiles, FAR.cells.moving) do
			mobile = mobile % #mobiles + 1
			local carre = mobiles[mobile]
			local at = (carre.mobile :: MeshPart).Position
			if at.Y > CACHE then
				regarder(carre, (at - eye).Magnitude - carre.high.Magnitude)
			end
		end
		local left = swaps
		while left > 0 and file[1] do
			local carre = file[1]
			local suite = carre.suite :: number
			local piece = carre.pieces[suite]
			if not piece then
				carre.suite = nil
				table.remove(file, 1)
				continue
			end
			carre.suite = suite + 1
			if piece.loin ~= carre.loin then
				echanger(piece, carre.loin)
				left -= 1
			end
		end
	end)
end

return Lointain
