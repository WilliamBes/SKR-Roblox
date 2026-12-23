-- Les objets de la machine à capsules : onze familiers, et un emblème pour chaque aura. Même pâte que les jouets.
local function emblem(o, light: string, dark: string)
	o:ball(0, 2, 0, 3.4, 3.4, 1.4, dark)
	o:ball(0, 2, -0.35, 2.8, 2.8, 1.2, light)
	o:ring(0, 2, 0, 2.05, 0.34, "ffffff", 90, 0, 0, "N", 18)
end

local function heart(o, x, y, z, s, color, look)
	for _, side in { -1, 1 } do
		o:ball(x + side * 0.3 * s, y + 0.2 * s, z, 0.8 * s, 1.15 * s, 0.6 * s, color, 0, 0, side * -38, look)
	end
end

return {
	gummy = function(o)
		o:blob(3.2, 3.4, 2.8, "ff5f8f", 0.2)
		o:ball(0, 1.3, -1.0, 2.0, 1.7, 1.2, "ffa3c0")
		o:face("dot", "smile", { gap = 0.6, dy = 0.75 })
		o:pair(function(s)
			o:ball(s * 1.05, 3.45, 0, 1.0, 1.0, 0.8, "ff5f8f")
			o:ball(s * 1.05, 3.45, -0.3, 0.55, 0.55, 0.4, "ffc4d8")
			o:ball(s * 1.45, 1.7, -0.7, 0.8, 1.2, 0.9, "ff4a7f", 30, 0, s * 30)
		end)
		o:feet("ff4a7f", 0.85, 1.1)
	end,
	bunny = function(o)
		o:blob(3.0, 2.9, 2.8, "ffffff", 0.2)
		o:face("dot", "cat", { gap = 0.6, dy = 0.4, drop = 0.6 })
		o:pair(function(s)
			o:ball(s * 0.65, 4.0, 0.1, 0.85, 2.6, 0.7, "ffffff", 0, 0, s * -10)
			o:ball(s * 0.68, 4.0, -0.2, 0.45, 1.9, 0.4, "ffb0d0", 0, 0, s * -10)
		end)
		o:ball(0, 1.0, 1.4, 1.0, 1.0, 1.0, "ffe3f0")
		o:feet("ffe3f0", 0.75, 1.1)
		o.minor = true
		o:ball(0.9, 0.9, -1.35, 0.4, 0.9, 0.4, "ff8a2b", 20, 0, 30)
	end,
	chick = function(o)
		o:blob(3.0, 2.9, 2.8, "ffdf3f", 0.35)
		o:face("dot", "smile", { gap = 0.65, dy = 0.45, drop = 0.6 })
		o:cone(0, 1.75, -1.25, 0.8, 0.9, "ff8f1f", -90, 0, 0)
		o:pair(function(s)
			o:ball(s * 1.45, 1.7, 0.1, 0.55, 1.5, 1.4, "ffc61f", 0, 0, s * 22)
			o:ball(s * 0.6, 0.2, -0.4, 0.8, 0.35, 1.1, "ff8f1f")
		end)
		for i = -1, 1 do
			o:ball(i * 0.3, 3.5 - math.abs(i) * 0.12, 0, 0.3, 0.9, 0.3, "ffc61f", 0, 0, i * -28)
		end
		-- Coquille sur la tête
		o:ball(0, 0.75, 0.1, 3.1, 1.3, 2.9, "fff6e6")
	end,
	fish = function(o)
		o:blob(2.7, 2.7, 3.4, "ff8a2b", 0.8)
		o:ring(0, 2.15, 0.15, 1.28, 0.42, "ffffff", 90, 0, 0, nil, 14)
		o:face("big", "open", { gap = 0.75, dy = 0.3, drop = 0.85, size = 0.8 })
		o:ball(0, 2.2, 2.1, 0.4, 2.2, 1.3, "ff6a1f", 20)
		o:ball(0, 3.6, 0.2, 0.4, 1.1, 1.6, "ff6a1f")
		o:pair(function(s)
			o:ball(s * 1.5, 1.9, 0.2, 1.1, 0.35, 0.9, "ff6a1f", 0, 0, s * 25)
		end)
		o.minor = true
		o:ball(1.4, 3.8, -0.9, 0.5, 0.5, 0.5, "bdf0ff", 0, 0, 0, "G")
		o:ball(1.8, 4.5, -0.7, 0.35, 0.35, 0.35, "bdf0ff", 0, 0, 0, "G")
	end,
	slime = function(o)
		o:ball(0, 0.35, 0, 4.2, 0.7, 3.8, "3bd84f")
		o:blob(3.4, 3.0, 3.1, "5cf06a", 0.1)
		o:face("happy", "open", { gap = 0.75, dy = 0.4 })
		o:pair(function(s)
			o:ball(s * 1.35, 0.8, -0.5, 0.9, 1.5, 0.9, "3bd84f")
		end)
		o:ball(0.5, 3.25, 0, 0.8, 1.0, 0.8, "5cf06a", 0, 0, -20)
		o:ball(-0.8, 2.6, -0.95, 0.6, 0.3, 0.3, "d8ffd9", 0, 0, 30)
		o.minor = true
		o:ball(1.0, 1.0, -1.45, 0.4, 0.4, 0.3, "b8ffc0")
		o:ball(-1.6, 1.5, 0.4, 0.5, 0.5, 0.5, "b8ffc0")
	end,
	kitty = function(o)
		o:blob(3.2, 3.0, 2.8, "b98bff", 0.2)
		o:face("big", "cat", { gap = 0.72, dy = 0.35, color = "36e0c0", size = 0.85 })
		o:pair(function(s)
			o:cone(s * 1.0, 2.7, 0, 1.3, 1.35, "b98bff", 0, 0, s * -16)
			o:cone(s * 0.98, 2.75, -0.25, 0.7, 0.95, "ffb0dc", 0, 0, s * -16)
			for k = 0, 1 do
				o:box(s * 1.65, 1.35 + k * 0.3, -1.0, 0.9, 0.08, 0.08, "ffffff", 0, 0, s * (k * 14 - 7))
			end
		end)
		for i = 0, 5 do
			o:ball(1.0 + math.sin(i * 0.5) * 0.9, 0.7 + i * 0.5, 1.4, 0.65, 0.75, 0.65, if i > 3 then "ffffff" else "9a63f5")
		end
		o:feet("ffffff", 0.75)
		o:ball(0, 0.65, -1.3, 0.6, 0.6, 0.35, "ffcf3d", 0, 0, 0, "F")
	end,
	yeti = function(o)
		o:blob(3.7, 3.5, 3.0, "dff6ff", 0.2)
		for i = 1, 14 do
			local a = i / 14 * 2 * math.pi
			o:ball(math.sin(a) * 1.6, 0.9 + i % 3 * 0.5, -math.cos(a) * 1.3, 0.9, 1.3, 0.9, if i % 2 == 0 then "ffffff" else "c5eaff")
		end
		o:ball(0, 2.35, -1.05, 2.4, 1.7, 1.0, "7fc4f5")
		o:flatFront(2.2, -1.6)
		o:face("dot", "fangs", { gap = 0.6, dy = 0.4, drop = 0.7, cheeks = "ff9fc8" })
		o:pair(function(s)
			o:cone(s * 1.2, 3.2, 0, 0.8, 1.2, "7a6bd8", 0, 0, s * -30)
			o:ball(s * 1.9, 1.7, -0.3, 0.9, 1.9, 0.9, "ffffff", 0, 0, s * 25)
		end)
		o:feet("7fc4f5", 0.9, 1.2)
	end,
	dragon = function(o)
		o:blob(3.0, 3.2, 2.8, "ff4a4a", 0.2)
		o:ball(0, 1.2, -0.9, 1.9, 2.0, 1.2, "ffd98a")
		o:face("big", "fangs", { gap = 0.72, dy = 0.75, drop = 0.75, size = 0.85, color = "ffb81f" })
		o:pair(function(s)
			o:cone(s * 0.85, 3.1, 0.1, 0.6, 1.3, "ffe9b0", 0, 0, s * -22)
			-- Ailes
			o:ball(s * 2.1, 2.5, 0.9, 2.2, 1.5, 0.25, "ff8a2b", 0, s * -20, s * 28)
			o:ball(s * 2.6, 1.8, 0.95, 1.3, 1.0, 0.2, "ffb04a", 0, s * -20, s * 8)
		end)
		for i = 0, 3 do
			o:cone(0, 3.2 - i * 0.75, 0.9 + i * 0.3, 0.6, 0.7, "ff8a2b", 45, 0, 0)
		end
		o:ball(0, 0.7, 1.9, 0.8, 0.8, 2.0, "e03030", 20)
		o:feet("e03030", 0.85, 1.1)
		o.minor = true
		o:ball(0, 1.75, -1.9, 0.5, 0.7, 0.5, "ffb81f", 0, 0, 0, "N")
	end,
	unicorn = function(o)
		o:blob(3.1, 3.2, 2.9, "ffffff", 0.2)
		o:ball(0, 1.5, -1.2, 1.7, 1.2, 1.1, "ffd3ea")
		o:face("big", "smile", { gap = 0.75, dy = 0.7, drop = 0.95, size = 0.85, color = "a45bff" })
		o:cone(0, 3.2, -0.5, 0.8, 1.9, "ffd43b", -12, 0, 0, "F", 6)
		for i, color in { "ff5f8f", "ff9a2b", "ffe14a", "5cf06a", "3ac0ff", "a45bff" } do
			local a = math.rad(-40 + i * 34)
			o:ball(0.25, 2.2 + math.cos(a) * 1.5, 0.5 + math.sin(a) * 1.3, 0.9, 1.0, 0.9, color)
			o:ball(0.4 - i * 0.12, 0.6 + i * 0.3, 1.6 + i * 0.06, 0.5, 0.9, 0.5, color)
		end
		o:pair(function(s)
			o:cone(s * 1.0, 3.0, 0, 0.7, 0.9, "ffffff", 0, 0, s * -20)
		end)
		o:feet("ffb0dc", 0.8, 1.1)
	end,
	whale = function(o)
		o:blob(3.9, 3.1, 3.9, "3b4bd8", 0.4)
		o:ball(0, 1.2, -0.3, 3.4, 1.8, 3.6, "9fe8ff")
		o:face("dot", "smile", { gap = 1.1, dy = 0.35, drop = 0.7, cheeks = "ff8fd0" })
		o:pair(function(s)
			o:ball(s * 2.1, 1.2, 0, 1.6, 0.4, 1.0, "2a35a8", 0, 0, s * -25)
			o:ball(s * 0.75, 2.4, 2.7, 1.6, 0.4, 1.0, "2a35a8", 0, s * -30, s * 20)
		end)
		o:ball(0, 1.9, 1.9, 1.4, 1.2, 1.6, "3b4bd8", 20)
		for i = 1, 9 do
			local a = i * 2.4
			o:ball(math.sin(a) * 1.4, 2.7 + math.cos(i * 1.7) * 0.4, math.cos(a) * 1.4, 0.22, 0.22, 0.22, if i % 2 == 0 then "ffffff" else "ffe14a", 0, 0, 0, "N")
		end
		o:cyl(0, 3.8, 0, 0.8, 0.35, "9ff4ff", 0, 0, 0, "N")
		o:pair(function(s)
			o:ball(s * 0.45, 4.3, 0, 0.9, 0.45, 0.5, "9ff4ff", 0, 0, s * -25, "N")
		end)
	end,
	king = function(o)
		o:blob(3.7, 3.3, 3.1, "ffc929", 0.2, "F")
		o:face("shades", "grin", { gap = 0.75, dy = 0.4, cheeks = "ff7fa8" })
		o:crown(3.25, 1.15, "ffe14a", "ff3d8f")
		o:ball(0, 1.8, 1.4, 4.2, 3.4, 0.7, "e0245e")
		o:ring(0, 0.35, 0.2, 2.0, 0.6, "ffffff", 0, 0, 0, nil, 16)
		o:arms("ffc929", 1.9, 1.7, 1, 40)
		o:feet("8b45ff", 0.9, 1.1)
		o:rbox(2.35, 2.6, -0.5, 0.25, 2.6, 0.25, 0.1, "8b45ff")
		o:star(2.35, 4.2, -0.5, 1.6, "ffe14a", "N")
	end,

	bubbles = function(o)
		emblem(o, "8fe3ff", "2f9be0")
		for _, b in { { -0.6, 1.6, 1.3 }, { 0.6, 2.2, 1.0 }, { -0.2, 2.9, 0.7 }, { 0.7, 1.2, 0.6 } } do
			o:ball(b[1], b[2], -1.1, b[3], b[3], b[3], "e8fbff", 0, 0, 0, "G")
			o:ball(b[1] - b[3] * 0.2, b[2] + b[3] * 0.2, -1.1 - b[3] * 0.4, b[3] * 0.25, b[3] * 0.25, 0.1, "ffffff")
		end
	end,
	sparkles = function(o)
		emblem(o, "fff0a0", "e0a01f")
		o:star(-0.25, 1.9, -1.1, 2.0, "ffffff", "N")
		o:star(0.95, 2.9, -1.0, 0.9, "ffe14a", "N")
	end,
	confetti = function(o)
		emblem(o, "ffd0ec", "e0559f")
		for i, color in { "ff4f6d", "ff9a2b", "ffe14a", "5cf06a", "3ac0ff", "a45bff", "ffffff" } do
			local a = i * 0.9
			o:box(math.sin(a) * 0.9, 2 + math.cos(a) * 0.9, -1.1, 0.65, 0.4, 0.16, color, 0, 0, i * 47)
		end
	end,
	hearts = function(o)
		emblem(o, "ffc0d8", "d02a68")
		heart(o, 0, 1.75, -1.1, 1.9, "ff2f68")
		o:ball(-0.5, 2.5, -1.7, 0.4, 0.25, 0.15, "ffffff", 0, 0, 35)
	end,
	flame = function(o)
		emblem(o, "ffcf8a", "c93a10")
		o:ball(0, 1.7, -1.0, 1.7, 1.8, 0.8, "ff5a1f", 0, 0, 0, "N")
		o:cone(0, 2.0, -1.0, 1.4, 1.5, "ff5a1f", 0, 0, 0, "N", 6)
		o:ball(0, 1.5, -1.45, 0.95, 1.1, 0.5, "ffe14a", 0, 0, 0, "N")
	end,
	thunder = function(o)
		emblem(o, "a99bff", "3a2a9c")
		o:box(-0.05, 2.6, -1.15, 0.75, 1.4, 0.4, "ffee3f", 0, 0, -22, "N")
		o:box(0, 2.0, -1.15, 1.4, 0.45, 0.42, "ffee3f", 0, 0, 12, "N")
		o:box(0.08, 1.35, -1.15, 0.5, 1.3, 0.4, "ffee3f", 0, 0, -22, "N")
	end,
	galaxy = function(o)
		emblem(o, "4a35b8", "1d1250")
		o:ball(0, 2, -1.1, 1.1, 1.1, 0.9, "ff7fe0", 0, 0, 0, "N")
		for i = 0, 13 do
			local a, r = i * 0.5, 0.55 + i * 0.065
			for _, turn in { 0, math.pi } do
				o:ball(math.sin(a + turn) * r, 2 + math.cos(a + turn) * r, -1.0, 0.26, 0.26, 0.2, if i % 2 == 0 then "8ff0ff" else "ffffff", 0, 0, 0, "N")
			end
		end
	end,
	rainbow = function(o)
		emblem(o, "eaf7ff", "8b45ff")
		for i, color in { "ff4f6d", "ff9a2b", "ffe14a", "5cf06a", "3ac0ff" } do
			local r = 1.35 - (i - 1) * 0.2
			for k = -5, 5 do
				local a = k * math.rad(17)
				o:ball(math.sin(a) * r, 1.5 + math.cos(a) * r, -1.0 - i * 0.02, 0.44, 0.24, 0.24, color, 0, 0, -math.deg(a), "N")
			end
		end
		o:pair(function(s)
			o:ball(s * 0.95, 1.35, -1.2, 1.0, 0.6, 0.4, "ffffff")
		end)
	end,
}
