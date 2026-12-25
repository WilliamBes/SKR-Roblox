-- Le pays autour des fermes : la vallée et sa rivière (Vallee), les falaises et les sommets (Montagnes), leurs forêts, et ce
-- qui l'anime : embruns des cascades, chalets, bancs des points de vue.
--
-- Chaque quart de tour ne fait qu'une pièce par matière, dont le contour touche le centre de la carte : un appareil réglé
-- au minimum n'affiche que ce qui commence à moins de 500 studs, et voit donc quand même les montagnes de partout.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arc = require(ReplicatedStorage.Shared.Arc)
local Arrivage = require(ReplicatedStorage.Shared.Arrivage)
local Config = require(ReplicatedStorage.Shared.Config)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Relief = require(ReplicatedStorage.Shared.Relief)
local Bloc = require(script.Parent.Bloc)
local Maisons = require(script.Parent.Maisons)
local Mobilier = require(script.Parent.Mobilier)
local Montagnes = require(script.Parent.Montagnes)
local Vallee = require(script.Parent.Vallee)
local Voirie = require(script.Parent.Voirie)

local Paysage = {}

local C = Palette.couleurs
local V = Vector3.new
local LOOK = Config.Relief
local CHALET = 6 -- voir Maisons.MODELES

local function suite(...: { number }): NumberSequence
	local points = {}
	for i, point in { ... } do
		points[i] = NumberSequenceKeypoint.new(point[1], point[2])
	end
	return NumberSequence.new(points)
end

-- Au pied d'une cascade : ses embruns, son grondement (client/Sons) et le chemin de ses filets d'eau (client/Eaux)
local function pied(parent: Instance, chute: any)
	local foot = chute.points[#chute.points]
	local out = V(-chute.nx, 0, -chute.nz)
	local at = V(foot[1], LOOK.eau + 1, foot[3]) + out * 2
	local spot = Bloc.ghost(Bloc.part(parent, V(chute.large, 1, 3), CFrame.lookAt(at, at + out), C.neige))
	spot.Name = "Cascade"
	spot.Transparency = 1
	local trace = {}
	for i, p in chute.points do
		trace[i] = string.format("%.1f %.1f %.1f", p[1] + out.X * 0.5, p[2], p[3] + out.Z * 0.5)
	end
	spot:SetAttribute("Trace", table.concat(trace, " "))
	spot:SetAttribute("Large", chute.large)
	spot:AddTag("Cascade")
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(C.neige)
	local size = 4 + chute.large * 0.22
	mist.Size = suite({ 0, size * 0.5 }, { 1, size * 1.7 })
	mist.Transparency = suite({ 0, 1 }, { 0.2, 0.62 }, { 1, 1 })
	mist.Lifetime = NumberRange.new(2.4, 4)
	mist.Rate = 3 + chute.large * 0.22
	mist.Speed = NumberRange.new(2, 5)
	mist.SpreadAngle = Vector2.new(50, 50)
	mist.Acceleration = out * 1.2
	mist.RotSpeed = NumberRange.new(-25, 25)
	mist.Rotation = NumberRange.new(0, 360)
	mist.Parent = spot
	return spot
end

-- Un quart de tour : falaises, sommets et rivière
local function relief(parent: Instance, quart: number)
	local parts = Bloc.moule(parent, `paysage:{quart}`, CFrame.identity, function(m)
		Montagnes.quart(m, quart)
		Vallee.quart(m, quart)
	end, { ombre = false, fondre = { "bois" } })
	if parts.eau then
		-- Une si grande surface de verre coûterait cher : l'eau est opaque, et reflète un peu le ciel
		parts.eau.Material = Enum.Material.SmoothPlastic
		parts.eau.Transparency, parts.eau.Reflectance = 0, 0.08
	end
end

-- Les forêts de la montagne et le pied des cascades
local function bois(parent: Instance, souffler: () -> ())
	Montagnes.forets(parent, souffler)
	for i, chute in Relief.dessiner(Config).chutes do
		local spot = pied(parent, chute)
		if LOOK.chutes[i].arc then
			local parts = Bloc.moule(parent, Arc.CLE, spot.CFrame * CFrame.new(0, 0, -14), Arc.dessiner, { ombre = false })
			if parts.lisse then
				parts.lisse.Transparency = 0.74
			end
		end
	end
end

-- Deux bancs et une lanterne face à la montagne
local function belvedere(parent: Instance, angle: number)
	local a = math.rad(angle)
	local out = V(math.cos(a), 0, math.sin(a))
	local at = out * (Relief.rive(Config, angle) - 15 - Relief.lac(Config, angle) * 5) + V(0, 0.07, 0)
	local cf = CFrame.lookAt(at, at + out)
	Mobilier.banc(parent, cf * CFrame.new(-4.4, 0, 0) * CFrame.Angles(0, -0.16, 0), true)
	Mobilier.banc(parent, cf * CFrame.new(4.4, 0, 0) * CFrame.Angles(0, 0.16, 0), true)
	Voirie.lampadaire(parent, (cf * CFrame.new(9.5, 0, 0.6)).Position, -cf.RightVector)
end

-- Les quarts des montagnes que l'on voit en arrivant sur cette ferme : elle est à cheval sur les deux premiers, et le troisième ferme
-- l'horizon au-dessus de ses champs, vers lesquels on est tourné
function Paysage.devant(ferme: number): { string }
	return { "relief" .. (ferme - 1) % 4, "relief" .. (ferme - 2) % 4, "relief" .. (ferme - 3) % 4 }
end

-- Le pays par zones (voir Services/Chantier)
function Paysage.zones(): { Arrivage.Zone }
	local zones: { Arrivage.Zone } = {}
	local function zone(cle: string, rang: number, angle: number, loin: number, rayon: number, batir: (Instance, () -> ()) -> ())
		local a = math.rad(angle)
		table.insert(zones, { cle = cle, rang = rang, x = math.cos(a) * loin, z = math.sin(a) * loin, rayon = rayon, batir = batir })
	end
	for quart = 0, 3 do
		zone("relief" .. quart, Arrivage.UTILE, quart * 90 + 45, 600, 300, function(parent)
			relief(parent, quart)
		end)
	end
	zone("bois", Arrivage.DECOR, 0, 0, math.huge, bois)
	for _, angle in LOOK.belvederes do
		zone("belvedere" .. angle, Arrivage.DECOR, angle, Relief.rive(Config, angle), 15, function(parent)
			belvedere(parent, angle)
		end)
	end
	for _, angle in LOOK.chalets do
		zone("chalet" .. angle, Arrivage.DECOR, angle, 600, 10, function(parent)
			Maisons.maison(parent, Montagnes.bord(angle), CHALET, C.creme, C.toit, true)
		end)
	end
	return zones
end

return Paysage
