-- Famille « wild » : du canard de flaque à la licorne géante
return {
	function(o) -- Puddle Quack
		o:ball(0, 0.12, 0, 4.4, 0.24, 3.8, "6fd6ff", 0, 0, 0, "G")
		o:ball(0, 1.35, 0.35, 3.0, 2.3, 3.4, "ffd93b")
		o:blob(2.4, 2.3, 2.3, "ffd93b", 2.1)
		o:face("dot", "smile", { gap = 0.65, dy = 0.3, drop = 2.2, cheeks = "ffa04a" })
		o:ball(0, 3.0, -1.3, 1.2, 0.35, 1.0, "ff8a1f")
		o:ball(0, 2.78, -1.2, 0.9, 0.24, 0.75, "e86f0c")
		o:pair(function(s)
			o:ball(s * 1.5, 1.5, 0.4, 0.6, 1.4, 2.0, "ffc21a", 0, 0, s * 18)
		end)
		o:ball(0, 2.0, 1.9, 0.9, 1.3, 0.7, "ffc21a", 30)
		o.minor = true
		o:ball(0, 4.45, 0, 0.3, 0.7, 0.3, "ffc21a", 0, 0, 18)
		o:ball(0.25, 4.35, 0, 0.25, 0.55, 0.25, "ffc21a", 0, 0, -28)
	end,
	function(o) -- Froggle
		o:blob(3.9, 2.9, 3.3, "5fd35a", 0.3)
		o:ball(0, 1.15, -0.4, 3.0, 1.9, 2.7, "d9ffb0")
		o:pair(function(s)
			o:ball(s * 0.95, 3.1, -0.5, 1.4, 1.4, 1.3, "5fd35a")
			if o.flat then
				o:box(s * 0.95, 3.2, -1.15, 0.8, 0.2, 0.2, "261a30", 0, 0, 45)
				o:box(s * 0.95, 3.2, -1.15, 0.8, 0.2, 0.2, "261a30", 0, 0, -45)
			else
				o:ball(s * 0.95, 3.2, -0.95, 0.95, 1.05, 0.5, "ffffff")
				o:ball(s * 0.9, 3.2, -1.16, 0.5, 0.65, 0.26, "261a30")
				o:ball(s * 0.9 - 0.1, 3.36, -1.28, 0.18, 0.2, 0.1, "ffffff")
			end
			o:ball(s * 1.75, 0.65, 0.3, 1.3, 1.3, 2.0, "46b545")
			o:ball(s * 1.3, 0.2, -1.35, 1.2, 0.35, 1.0, "46b545")
			o:ball(s * 1.45, 1.75, -1.0, 0.5, 0.3, 0.2, "ff8fb0")
		end)
		for i = -4, 4 do
			o:ball(i * 0.24, 1.85 + i * i * 0.018, -1.62 + math.abs(i) * 0.045, 0.3, 0.13, 0.16, "261a30", 0, 0, i * 7)
		end
		o.minor = true
		o:ball(1.0, 2.75, 0.8, 0.6, 0.3, 0.6, "46b545")
		o:ball(-0.8, 2.9, 0.9, 0.8, 0.3, 0.7, "46b545")
		o:ball(0.1, 1.5, -1.75, 0.45, 0.9, 0.2, "ff6f91")
	end,
	function(o) -- Mop Mutt
		o:blob(3.4, 3.4, 3.2, "f4ead6", 0.3)
		for i = 1, 16 do
			local a = i / 16 * 2 * math.pi
			local front = math.cos(a) > 0.75
			o:ball(math.sin(a) * 1.45, if front then 3.2 else 1.6, -math.cos(a) * 1.4, 0.75, if front then 1.1 else 2.9, 0.75, if i % 2 == 0 then "fff8ea" else "e3d3b4", math.cos(a) * 10, 0, math.sin(a) * 12)
		end
		o:face("dot", "cat", { gap = 0.55, dy = 0.05, drop = 0.55, size = 0.95 })
		o:ball(0, 1.75, -1.62, 0.6, 0.45, 0.4, "3d2a3f")
		o:ball(0.15, 1.0, -1.6, 0.42, 0.75, 0.2, "ff6f91")
		o:pair(function(s)
			o:ball(s * 1.6, 3.0, 0, 0.8, 2.0, 1.0, "c99a5b", 0, 0, s * 22)
		end)
		o:feet("c99a5b", 0.85)
		o.minor = true
		o:ring(0, 1.0, 0, 1.62, 0.3, "ff3d5e")
		o:ball(0, 0.75, -1.7, 0.5, 0.5, 0.3, "ffcf3d", 0, 0, 0, "F")
		o:ball(0, 2.4, 1.8, 0.7, 1.5, 0.7, "fff8ea", 35)
	end,
	function(o) -- Jelly Kitty
		o:ball(0, 1.9, 0, 3.9, 3.7, 3.3, "ff9be0", 0, 0, 0, "G")
		o:blob(3.0, 2.9, 2.5, "ff5fc4", 0.35)
		o.front = function(px, py)
			return -1.68 * math.sqrt(math.max(0.05, 1 - (px / 1.95) ^ 2 - ((py - 1.9) / 1.85) ^ 2))
		end
		o:face("big", "cat", { gap = 0.75, dy = 0.4, color = "28d7c4" })
		o:pair(function(s)
			o:cone(s * 1.05, 3.1, 0, 1.25, 1.4, "ff5fc4", 0, 0, s * -16)
			o:cone(s * 1.05, 3.15, -0.25, 0.7, 1.0, "ffd0ee", 0, 0, s * -16)
		end)
		o:feet("ff5fc4", 0.8)
		o:ball(1.2, 1.3, 1.9, 0.6, 2.4, 0.6, "ff5fc4", 25, 0, -30)
		o:ball(1.75, 2.5, 2.2, 0.75, 0.75, 0.75, "ffd0ee")
		o.minor = true
		o:pair(function(s)
			for i = 0, 1 do
				o:box(s * 1.65, 1.75 - i * 0.3, -1.1, 0.95, 0.07, 0.07, "ffffff", 0, s * 25, s * (6 - i * 14))
			end
		end)
		o:ball(0.7, 1.0, 0.4, 0.4, 0.4, 0.4, "ffffff", 0, 0, 0, "N")
		o:ball(-0.9, 2.9, 0.4, 0.3, 0.3, 0.3, "ffffff", 0, 0, 0, "N")
	end,
	function(o) -- Disco Bamboo (panda)
		o:ball(0, 1.2, 0.2, 3.3, 2.6, 2.9, "ffffff")
		o:blob(3.4, 2.9, 2.9, "ffffff", 1.9)
		o:pair(function(s)
			o:ball(s * 1.35, 4.45, 0.1, 1.15, 1.15, 0.8, "2a2233")
			o:ball(s * 0.72, 3.55, -1.18, 1.05, 1.25, 0.5, "2a2233", 0, 0, s * 25)
			o:ball(s * 1.6, 1.6, -0.3, 0.95, 1.9, 1.0, "2a2233", 0, 0, s * 40)
			o:ball(s * 0.95, 0.45, -0.7, 1.15, 0.95, 1.5, "2a2233")
			o:cyl(s * 1.78, 3.4, 0, 0.4, 1.2, "ff3d9a", 0, 0, 90, "N")
		end)
		o:face("glow", "smile", { gap = 0.68, dy = 0.2, size = 0.9, color = "52f7ff" })
		o:ball(0, 3.0, -1.5, 0.5, 0.34, 0.3, "2a2233")
		o:ring(0, 3.6, 0, 1.75, 0.3, "ff3d9a", 90, 90, 0)
		o:ball(0, 1.3, -1.25, 1.1, 1.1, 0.6, "d9e6ff", 0, 0, 0, "F")
		o.minor = true
		for i = 0, 8 do
			o:box((i % 3 - 1) * 0.32, 1.3 + (i // 3 - 1) * 0.32, -1.54, 0.25, 0.25, 0.08, ({ "ff5fc4", "5fe0ff", "ffe45e" })[i % 3 + 1], 0, 0, 0, "N")
		end
		o:cyl(2.2, 1.9, -0.8, 2.8, 0.34, "6cc93a", 0, 0, -15)
		o:ball(2.75, 3.3, -0.8, 0.9, 0.24, 0.4, "8be05a", 0, 0, 30)
	end,
	function(o) -- Turbo Slowpoke (escargot-fusée)
		o:ball(0, 0.55, -0.2, 2.0, 1.1, 5.0, "ffcf8a")
		o:ball(0, 1.7, -1.8, 1.8, 2.7, 1.6, "ffcf8a")
		o.y = 1.95
		o.front = function(px)
			return -1.8 - 0.8 * math.sqrt(math.max(0.1, 1 - (px / 0.95) ^ 2))
		end
		o:face("happy", "grin", { gap = 0.45, dy = 0.25, size = 0.85, drop = 0.7 })
		o:pair(function(s)
			o:cyl(s * 0.5, 3.3, -1.8, 1.0, 0.2, "ffcf8a", 0, 0, s * -14)
			o:ball(s * 0.64, 3.9, -1.8, 0.45, 0.45, 0.45, "ff5a3d")
			o:cyl(s * 1.45, 1.5, 1.0, 2.5, 0.85, "d6dcea", 90, 0, 0, "M")
			o:cone(s * 1.45, 1.5, -0.25, 0.85, 0.8, "ff3d3d", -90, 0, 0)
			o:ball(s * 1.45, 1.5, 2.7, 0.7, 0.7, 1.5, "ffb52b", 0, 0, 0, "N")
			o:ball(s * 1.45, 1.5, 2.6, 0.4, 0.4, 1.0, "fff6c2", 0, 0, 0, "N")
		end)
		o:cyl(0, 2.2, 0.6, 1.5, 3.3, "ff6a3d", 0, 0, 90)
		o:cyl(0, 2.2, 0.6, 1.62, 2.3, "ffcf3d", 0, 0, 90)
		o:cyl(0, 2.2, 0.6, 1.74, 1.3, "ff6a3d", 0, 0, 90)
		o:cyl(0, 2.2, 0.6, 1.86, 0.5, "ffffff", 0, 0, 90)
		o.minor = true
		o:box(0, 4.0, 0.8, 0.2, 0.9, 1.2, "ff3d3d", -20)
		o:pair(function(s)
			o:ring(s * 0.45, 2.75, -2.35, 0.34, 0.12, "3a4a7a", 90, 0, 0, nil, 8)
		end)
	end,
	function(o) -- Foxplosion
		o:blob(3.3, 3.0, 2.8, "ff6a1f", 0.35)
		o:ball(0, 1.35, -0.55, 2.4, 1.7, 2.1, "fff1df")
		o:face("angry", "fangs", { gap = 0.72, dy = 0.35, size = 0.95, color = "ffc400", cheeks = false })
		o:pair(function(s)
			o:cone(s * 1.0, 2.9, 0, 1.3, 1.9, "ff6a1f", 0, 0, s * -14)
			o:cone(s * 1.0, 3.0, -0.24, 0.7, 1.3, "3d1a22", 0, 0, s * -14)
			o:ball(s * 1.45, 1.5, -0.9, 0.9, 0.8, 0.6, "fff1df", 0, 0, s * 25)
		end)
		o:feet("3d1a22", 0.8)
		-- Trois queues de feu
		for i = -1, 1 do
			o:ball(i * 1.25, 2.5, 1.9, 1.0, 3.2, 1.0, "ff8a1f", 25, 0, i * -28)
			o:ball(i * 1.75, 3.7, 2.4, 0.8, 1.6, 0.8, "ffd23b", 25, 0, i * -28, "N")
			o:ball(i * 2.0, 4.35, 2.65, 0.4, 0.9, 0.4, "fff6c2", 25, 0, i * -28, "N")
		end
		o.minor = true
		o:ball(0, 3.35, -0.5, 0.5, 1.1, 0.5, "ffd23b", -20, 0, 0, "N")
		o:ball(0.35, 3.25, -0.5, 0.35, 0.8, 0.35, "ff8a1f", -20, 0, -25, "N")
		o:ball(-0.35, 3.25, -0.5, 0.35, 0.8, 0.35, "ff8a1f", -20, 0, 25, "N")
	end,
	function(o) -- Unicorn Jumbo
		o:ball(0, 1.8, 0.5, 3.6, 2.9, 4.2, "ffffff")
		o:blob(3.0, 2.9, 2.6, "ffffff", 2.4)
		local shift = -1.0
		local front = o.front
		-- La tête est en avant du corps
		for _, piece in o.pieces do
			if piece.size.Z == 2.6 then
				piece.cframe += Vector3.new(0, 0, shift)
			end
		end
		o.front = function(px, py)
			return front(px, py) + shift
		end
		o:face("big", "smile", { gap = 0.72, dy = 0.3, size = 1.05, color = "b04bff" })
		o:cone(0, 5.0, -1.4, 0.8, 2.3, "ffcf3d", -18, 0, 0, "F", 7)
		local rainbow = { "ff3d5e", "ff9a2b", "ffe45e", "6be05a", "3aa0ff", "a04bff" }
		for i, color in rainbow do
			o:ball(0, 5.35 - i * 0.62, -0.35 + i * 0.36, 1.0, 1.1, 1.0, color)
			o:ball((i - 3.5) * 0.24, 2.2 - math.abs(i - 3.5) * 0.12, 2.9 + math.abs(i - 3.5) * 0.1, 0.42, 2.3, 0.6, color, 28, 0, (i - 3.5) * -9)
		end
		o:pair(function(s)
			o:cone(s * 1.0, 4.8, -0.9, 0.75, 1.0, "ffffff", 0, 0, s * -18)
			for _, z in { -0.7, 1.7 } do
				o:cyl(s * 1.05, 0.7, z, 1.4, 1.1, "ffffff")
				o:cyl(s * 1.05, 0.2, z, 0.4, 1.2, "ffcf3d", 0, 0, 0, "F")
			end
			-- Ailes
			for i = 0, 2 do
				o:ball(s * (2.3 + i * 0.5), 3.1 + i * 0.35, 0.7 + i * 0.25, 0.5, 2.3 - i * 0.35, 1.0, ({ "ffd0f2", "d9c2ff", "bfe8ff" })[i + 1], 0, 0, s * (-55 + i * 10))
			end
		end)
		o.minor = true
		o:star(1.72, 2.1, -0.3, 0.8, "ffe45e", "N")
		o:star(-1.72, 2.1, -0.3, 0.8, "ffe45e", "N")
	end,
	function(o) -- Captain Kraken (secret)
		o:blob(3.7, 3.7, 3.5, "a03bff", 1.5)
		o:ball(0, 2.0, 0, 3.5, 1.5, 3.4, "7d22e0")
		o:face("big", "fangs", { gap = 0.8, dy = 0.15, size = 1.15, color = "ffb52b", cheeks = "ff7fe0" })
		-- Huit tentacules qui s'enroulent, ventouses roses
		for i = 1, 8 do
			local a = (i - 0.5) / 8 * 2 * math.pi
			local sx, sz = math.sin(a), -math.cos(a)
			for k = 0, 4 do
				local far = 1.1 + k * 0.42
				local high = ({ 1.25, 0.72, 0.42, 0.5, 0.95 })[k + 1]
				local size = 1.15 - k * 0.15
				o:ball(sx * far, high, sz * far, size, size * 0.95, size, if k % 2 == 0 then "a03bff" else "b45cff")
			end
			o:ball(sx * 2.6, 1.35, sz * 2.6, 0.42, 0.42, 0.42, "ff7fe0", 0, 0, 0, "N")
		end
		-- Chapeau de capitaine
		o:cyl(0, 4.72, 0, 0.3, 3.7, "1d1642")
		o:ball(0, 5.2, 0.1, 3.0, 1.7, 2.6, "2b2166")
		o:pair(function(s)
			o:ball(s * 1.65, 5.15, 0, 0.75, 1.25, 2.5, "2b2166", 0, 0, s * -28)
			o:cyl(s * 1.88, 5.62, 0, 2.3, 0.2, "ffcf3d", 90, 0, 0, "F")
		end)
		o:ball(0, 5.35, -1.18, 1.0, 0.95, 0.35, "ffffff")
		o:pair(function(s)
			o:ball(s * 0.21, 5.4, -1.36, 0.24, 0.28, 0.12, "1d1642")
			o:cyl(s * 0.02, 4.98, -1.28, 1.5, 0.2, "ffffff", 0, 0, s * 62)
			o:cyl(s * 1.72, 3.0, -0.25, 0.14, 0.7, "ffcf3d", 0, 0, 90, "F")
		end)
		o:ring(0, 4.85, 0, 1.82, 0.18, "ffcf3d", 0, 0, 0, "F", 18)
		-- Plume arc-en-ciel
		for i, color in { "ff3d7f", "ff9a2b", "ffe45e", "5fe0ff" } do
			o:ball(1.0 + i * 0.32, 5.8 + i * 0.3, 0.7 + i * 0.1, 0.55, 0.95, 0.4, color, 0, 0, -40 + i * 6)
		end
		-- Crochet, sabre et coffre au trésor
		o:ball(2.35, 2.5, -1.0, 0.8, 0.8, 0.8, "b45cff")
		o:rbox(2.85, 3.95, -1.1, 0.42, 2.4, 0.16, 0.18, "e8f2ff", "M")
		o:cyl(2.55, 2.85, -1.1, 0.18, 1.05, "ffcf3d", 0, 0, -10, "F")
		o:rbox(-2.35, 1.55, -1.35, 1.5, 0.95, 1.1, 0.2, "8a4a24")
		o:cyl(-2.35, 2.05, -1.35, 1.45, 1.1, "a85c30", 0, 0, 90)
		o:box(-2.35, 1.8, -1.92, 0.36, 0.5, 0.14, "ffcf3d", 0, 0, 0, "F")
		o.minor = true
		for i = 1, 6 do
			o:ball(-2.9 + i * 0.2, 2.62 + (i % 2) * 0.12, -1.4 + (i % 3) * 0.15, 0.32, 0.32, 0.2, "ffe14a", 0, 0, 0, "N")
			o:ball(math.sin(i * 1.9) * 1.25, 3.5 + (i % 3) * 0.28, 1.3, 0.4, 0.4, 0.25, "d59bff")
		end
	end,
}
