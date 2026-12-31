-- Suit le tutoriel de chaque joueur : fait avancer son étape, la signale aux statistiques et dit à
-- son écran quoi montrer (voir client/GuideTutoriel).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Tutoriel = require(ReplicatedStorage.Shared.Tutoriel)
local ConcessionService = require(script.Parent.ConcessionService)
local PlotService = require(script.Parent.PlotService)
local Session = require(script.Parent.Session)
local StatsService = require(script.Parent.StatsService)
local VehicleService = require(script.Parent.VehicleService)
local WorldService = require(script.Parent.WorldService)

local TutorialService = {}

local shown: { [Player]: string } = {} -- dernier objectif envoyé à chaque joueur

local function check(player: Player, data: any)
	local now = workspace:GetServerTimeNow()
	for _, step in Tutoriel.advance(Config, data, now) do
		StatsService.onboarding(player, step, Tutoriel.STEPS[step])
		Session.changed(player)
		if step == Tutoriel.WHEAT_DONE then
			Session.notify(player, "tut_done", nil, "good")
		elseif step == #Tutoriel.STEPS then
			Session.notify(player, "tut_allDone", nil, "good")
		end
	end
	local guide = Tutoriel.guide(Config, data, now)
	local key = if guide then guide.goal .. ":" .. tostring(guide.done) .. ":" .. tostring(guide.save and guide.save.money) else ""
	if key ~= shown[player] then
		shown[player] = key
		Session.changed(player)
	end
end

function TutorialService.init()
	-- Les lieux que la traînée doit rejoindre ; les étals, une fois qu'ils sont debout
	local sell: Vector3? = nil
	local seeds: Vector3? = nil
	local dealer: Vector3? = nil
	WorldService.quand("place", function(place)
		local function zoneOf(stall: string): Vector3
			return ((place:FindFirstChild(stall) :: Instance):FindFirstChild("Zone", true) :: BasePart).Position
		end
		sell, seeds = zoneOf("Marchand"), zoneOf("Grainetier")
		for player in Session.all() do
			Session.changed(player)
		end
	end)
	ConcessionService.quand(function(counter)
		dealer = counter.Position
		for player in Session.all() do
			Session.changed(player)
		end
	end)
	local places = Config.Farm.buildings

	Session.onState(function(player, data, state)
		local farm = PlotService.get(player)
		local guide = farm and Tutoriel.guide(Config, data, workspace:GetServerTimeNow())
		if farm and guide then
			guide.merchant = sell
			guide.seedMerchant = seeds
			guide.dealer = dealer
			guide.fill = PlotService.at(farm, places.tank.fill).Position
			guide.output = PlotService.at(farm, places.field.output).Position
			guide.vehicle = VehicleService.parkedCFrame(farm).Position
			guide.upgradePad = PlotService.at(farm, Config.Farm.character).Position
			guide.farmerButton = PlotService.at(farm, Config.Farm.buttons.farmer).Position
			guide.coopButton = PlotService.at(farm, Config.Farm.buttons.coop).Position
			guide.beltButton = PlotService.at(farm, Config.Farm.buttons.beltCoop).Position
			guide.coopInput = PlotService.at(farm, places.coop.input).Position
			guide.coopOutput = PlotService.at(farm, places.coop.output).Position
			state.guide = guide
		end
	end)
	Session.onLeave(function(player)
		shown[player] = nil
	end)
	Session.onReset(function(player)
		shown[player] = nil
	end)
	Session.onTick(Config.Tutorial.interval, function()
		for player, data in Session.all() do
			if PlotService.get(player) then
				check(player, data)
			end
		end
	end)
end

return TutorialService
