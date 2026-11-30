-- Tests de Format, lancés hors Studio par outils/verifier.sh (programme « luau »).
local Format = require("../shared/Format")

local failures = 0
local function check(name: string, got: any, expected: any)
	if got ~= expected then
		failures += 1
		print(`ÉCHEC {name} : attendu {expected}, obtenu {got}`)
	end
end

check("petit nombre", Format.number(999), "999")
check("milliers", Format.number(1234), "1.23K")
check("millions", Format.number(5600000), "5.6M")
check("centaines de K", Format.number(123456), "123K")
check("négatif", Format.number(-1500), "-1.5K")
check("infini", Format.number(math.huge), "∞")
check("NaN", Format.number(0 / 0), "0")
check("temps", Format.time(125), "2:05")
check("temps négatif", Format.time(-3), "0:00")

if failures > 0 then
	error(`{failures} test(s) en échec`)
end
