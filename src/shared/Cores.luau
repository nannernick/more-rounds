-- The playable characters. Keys are the element; `heat` guns overheat instead of reloading.
return {
	Order = { "Fire", "Storm", "Frost", "Steel" },
	Fire = {
		name = "CINDER", color = "#ff7a2b", tagline = "Pyromaniac. Shirt optional.",
		gun = "SCORCHER", gunDesc = "Close range burn shotgun",
		hp = 100, walk = 20,
		damage = 9.5, interval = 0.42, pellets = 6, spread = 30, jitter = 0, range = 27, speed = 95, pierce = 0,
		mag = 6, reload = 1.25, burn = 0.5,
		ability = { name = "FLAME RING", desc = "Blast fire all around you", cooldown = 10, radius = 15, damage = 70 },
	},
	Storm = {
		name = "VOLT", color = "#b78bff", tagline = "Nobody has seen the face.",
		gun = "ARC RIFLE", gunDesc = "Fast fire, every 4th hit chains",
		hp = 90, walk = 21,
		damage = 11, interval = 0.11, pellets = 1, spread = 0, jitter = 4, range = 46, speed = 125, pierce = 0,
		mag = 36, reload = 1.35, chainEvery = 4, chainTargets = 2,
		ability = { name = "OVERCHARGE", desc = "Every hit chains, faster fire", cooldown = 12, duration = 4 },
	},
	Frost = {
		name = "MORTICIAN", color = "#67d8ff", tagline = "She already measured you.",
		gun = "COLD SLAB", gunDesc = "Slow piercing shots that freeze",
		hp = 100, walk = 19.5,
		damage = 44, interval = 0.52, pellets = 1, spread = 0, jitter = 0, range = 62, speed = 88, pierce = 3,
		mag = 7, reload = 1.45, chill = 40,
		ability = { name = "LAST RITES", desc = "Chill nearby, shatter the frozen", cooldown = 10, radius = 16, damage = 40, shatter = 150 },
	},
	Steel = {
		name = "TETANUS", color = "#e0913f", tagline = "Large. Rusty. Do not touch.",
		gun = "BIG REGRET", gunDesc = "Minigun. No reload, but it overheats",
		hp = 145, walk = 17.5,
		damage = 10, interval = 0.075, pellets = 1, spread = 0, jitter = 7, range = 48, speed = 120, pierce = 0,
		heat = 1.6,
		ability = { name = "LOCKDOWN", desc = "Root in place: huge fire rate, no heat, half damage", cooldown = 13, duration = 4 },
	},
}
