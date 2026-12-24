-- scrap: size of the pile it can drop, drop: how often it does (1 for elites and bosses; Run.luau lowers it on later floors).
-- `ai` picks the behavior in server/Enemies.luau. Sprites are named after the key in art/.
return {
	Chaser = { ai = "melee", name = "SCUTTLER", hp = 38, speed = 15, radius = 1.7, damage = 8, reach = 4.5, windup = 0.4, scrap = 1, drop = 0.35, color = "#d8455f" },
	Shooter = { ai = "ranged", name = "GUNNER", hp = 34, speed = 10, radius = 1.7, damage = 7, keep = 25, interval = 2.3, shotSpeed = 27, scrap = 1, drop = 0.5, color = "#e0a83a" },
	Charger = { ai = "charge", name = "RAMMER", hp = 95, speed = 9, radius = 2.4, damage = 16, windup = 0.75, chargeSpeed = 58, chargeTime = 0.6, rest = 1.5, scrap = 2, drop = 0.7, color = "#8f5be0" },
	Exploder = { ai = "bomb", name = "VOLATILE", hp = 26, speed = 17, radius = 1.6, damage = 18, trigger = 6, fuse = 0.75, blast = 9, scrap = 1, drop = 0.4, color = "#4fd06b" },
	Elite = { hp = 2.6, damage = 1.35, scale = 1.35, scrap = 3 },

	-- Each boss has an attack list for each of its 3 phases. Attacks live in server/Enemies.luau.
	Warden = {
		ai = "boss", boss = true, name = "THE WARDEN", hp = 3500, speed = 7, radius = 5, damage = 9, scrap = 8, color = "#ff3d55", chargeSpeed = 62,
		patterns = { { "fan", "slam", "fan", "ring" }, { "ring", "slam", "summon", "fan", "charge" }, { "spiral", "charge", "slam", "ring", "summon" } },
		minion = "Chaser",
	},
	Grinder = {
		ai = "boss", boss = true, name = "THE GRINDER", hp = 3700, speed = 11, radius = 5, damage = 10, scrap = 8, color = "#ff9a2b", chargeSpeed = 70,
		patterns = { { "charge", "saws", "quake" }, { "charge", "charge", "quake", "saws", "fan" }, { "charge", "saws", "charge", "quake", "summon", "charge" } },
		minion = "Exploder",
	},
	Motherboard = {
		ai = "boss", boss = true, name = "MOTHERBOARD", hp = 3300, speed = 5, radius = 5, damage = 9, scrap = 8, color = "#4dffb0", chargeSpeed = 0,
		patterns = { { "lasers", "ring", "blink", "rain" }, { "spiral", "blink", "lasers", "summon", "rain" }, { "lasers", "blink", "spiral", "rain", "blink", "ring", "summon" } },
		minion = "Shooter",
	},
}
