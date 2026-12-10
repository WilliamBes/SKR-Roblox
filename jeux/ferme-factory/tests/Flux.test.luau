local Flux = require("../src/shared/Flux")

local ORDER = { "coop", "mill", "barn" }
local shares = { coop = 50, mill = 30, barn = 20 }

local sent = {}
local open = { coop = true, mill = true, barn = true }
local function isOpen(key)
	return open[key]
end
for _ = 1, 100 do
	local key = Flux.pick(ORDER, shares, sent, isOpen)
	sent[key] = (sent[key] or 0) + 1
end
assert(sent.coop == 50 and sent.mill == 30 and sent.barn == 20, "les parts sont respectées")

open.coop = false
sent = {}
for _ = 1, 50 do
	local key = Flux.pick(ORDER, shares, sent, isOpen)
	sent[key] = (sent[key] or 0) + 1
end
assert(sent.coop == nil and sent.mill == 30 and sent.barn == 20, "la part d'une destination pleine se reporte")

open = { coop = false, mill = false, barn = false }
assert(Flux.pick(ORDER, shares, {}, isOpen) == nil, "tout est plein : on attend")

open = { coop = false, mill = true, barn = true }
assert(Flux.pick(ORDER, { coop = 100 }, {}, isOpen) == "mill", "seule destination pleine : une autre prend le relais")
assert(Flux.pick(ORDER, {}, {}, isOpen) == nil, "aucune part réglée : rien ne bouge")

local function total(result)
	local sum = 0
	for _, value in result do
		sum += value
	end
	return sum
end
local result = Flux.set(ORDER, shares, "coop", 80)
assert(result.coop == 80 and total(result) == 100, "le total reste à 100")
assert(result.mill == 12 and result.barn == 8, "les autres gardent leurs proportions")
result = Flux.set(ORDER, { coop = 100, mill = 0, barn = 0 }, "coop", 40)
assert(total(result) == 100 and result.mill == 30 and result.barn == 30, "autres à zéro : partage égal")
result = Flux.set(ORDER, shares, "mill", 100)
assert(result.mill == 100 and result.coop == 0 and total(result) == 100, "tout à une destination")
assert(Flux.set({ "barn" }, {}, "barn", 10).barn == 100, "une seule destination : 100 %")

print("Flux OK")
