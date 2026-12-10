-- Textes du jeu dans toutes les langues. Une clé absente d'une langue s'affiche en anglais.
-- Les codes de langue suivent Roblox (player.LocaleId) : en, fr, es, pt, de, it, ru, tr, id, pl, ja, ko, zh, vi, th.
-- Garder les {1}, {2}… tels quels dans les traductions.
local Lang = {}

Lang.en = {
	kick_full = "This server is full. Please join another one!",
	kick_data = "Could not load your data. Please come back in a moment!",

	ui_home = "My farm",
	sign_merchant = "Merchant",
	sign_vehicles = "Vehicle Shop",
	sign_top_playtime = "Top Playtime",
	sign_top_money = "Richest Farmers",
	prompt_sell = "Sell crates",
	prompt_seeds = "Buy seeds",

	tool_hoe = "Hoe",
	tool_seed = "Seeds",
	tool_can = "Bucket",
	ui_work = "Work",
	sign_water = "Water",
	sign_harvest = "Harvest",
	prompt_fill = "Fill bucket",
	prompt_take = "Take crate",
	prompt_putback = "Put crate back",
	msg_starter = "Welcome! Here are {1} wheat seeds. Hoe, plant, water!",
	msg_filled = "Bucket filled for {1}",
	msg_filled_free = "Bucket filled!",
	hint_far = "Get closer!",
	hint_full = "Your harvest storage is full! Take a crate.",
	hint_noSeed = "No seeds left!",
	hint_noWater = "Bucket empty! Fill it at the water tank.",
	hint_canFull = "Your bucket is already full.",
	hint_noMoney = "Not enough money.",
	hint_empty = "Nothing to take yet. Harvest some wheat first!",
	hint_hoeFirst = "Hoe the soil first!",
	hint_plantFirst = "Plant a seed here first!",
}

return Lang
