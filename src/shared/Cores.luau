-- The playable characters. Keys are the element (`element` is what it adds to secondaries). `heat` guns overheat instead of reloading,
-- `unlock`: has to be found first, see server/Guests.luau. zone, from: where, and from which floor. how, clue: all the menu says until then.
-- `melee` characters swing instead of shooting and fill a rage bar.
return {
	Order = { "Fire", "Storm", "Frost", "Steel", "Blood", "Samurai" },
	Fire = {
		name = "CINDER", color = "#ff7a2b", tagline = "Pyromaniac. Shirt optional.",
		gun = "SCORCHER", gunDesc = "Close range burn shotgun", element = "SETS THEM ON FIRE",
		hp = 100, walk = 20,
		damage = 9, interval = 0.42, pellets = 6, spread = 30, jitter = 0, range = 27, speed = 95, pierce = 0,
		mag = 6, reload = 1.25, burn = 0.5,
		ability = { name = "FLAME RING", desc = "Blast fire all around you", cooldown = 10, radius = 20, damage = 70 },
	},
	Storm = {
		name = "VOLT", color = "#b78bff", tagline = "Nobody has seen the face.",
		gun = "ARC RIFLE", gunDesc = "Every 4th hit chains, or bounces back", element = "SHOCKS A NEARBY ENEMY TOO",
		hp = 90, walk = 21,
		damage = 11, interval = 0.11, pellets = 1, spread = 0, jitter = 4, range = 46, speed = 125, pierce = 0,
		mag = 36, reload = 1.35, chainEvery = 4, chainTargets = 2,
		ability = { name = "OVERCHARGE", desc = "Every hit chains, faster fire", cooldown = 12, duration = 4 },
	},
	Frost = {
		name = "MORTICIAN", color = "#67d8ff", tagline = "She already measured you.",
		gun = "COLD SLAB", gunDesc = "Slow piercing shots that freeze", element = "CHILLS THEM",
		hp = 100, walk = 19.5,
		damage = 44, interval = 0.52, pellets = 1, spread = 0, jitter = 0, range = 62, speed = 88, pierce = 3,
		mag = 7, reload = 1.45, chill = 40,
		ability = { name = "LAST RITES", desc = "Chill nearby, shatter the frozen", cooldown = 10, radius = 16, damage = 40, shatter = 150 },
	},
	Steel = {
		unlock = { zone = "foundry", from = 2, how = "RESTORE HIS POWER", clue = "Shut down somewhere in the Foundry. Batteries not included" },
		name = "TETANUS", color = "#e0913f", tagline = "Rusty. Do not touch.",
		gun = "BIG REGRET", gunDesc = "Minigun. No reload, but it overheats", element = "HITS A LITTLE HARDER",
		hp = 155, walk = 18.5,
		damage = 11, interval = 0.075, pellets = 1, spread = 0, jitter = 7, range = 48, speed = 120, pierce = 0,
		heat = 1.6,
		ability = { name = "LOCKDOWN", desc = "Stand still and hold the trigger. No heat, less pain", cooldown = 15, duration = 4, taken = 0.5, rate = 1.25 },
	},
	Blood = {
		unlock = { zone = "desert", from = 2, how = "BEST HIM IN A DUEL", clue = "Somebody in the Desert only fights one on one" },
		name = "NOCTURNE", color = "#ff3a5a", tagline = "Pays in blood.",
		gun = "DEAD RINGERS", gunDesc = "Twin revolvers. Spends health to hit harder", element = "HEALS YOU A LITTLE",
		hp = 95, walk = 21,
		damage = 15, interval = 0.17, pellets = 1, spread = 0, jitter = 2, range = 50, speed = 130, pierce = 0,
		mag = 12, reload = 1.25,
		-- Each shot costs this much health and hits harder for it, until you are down to `floor` of your maximum. Kills give some back.
		blood = { cost = 0.5, bonus = 0.6, floor = 0.3, drink = 1 },
		ability = { name = "LAST CALL", desc = "Drain everyone near you", cooldown = 10, radius = 16, damage = 45, heal = 4, max = 30 },
	},
	Samurai = {
		unlock = { zone = "sewer", from = 3, how = "EARN HIS RESPECT", clue = "He watches the fights in the Sewer. Do not let anything touch you" },
		name = "RONIN", color = "#58e08a", tagline = "Counting to ten. At seven.",
		gun = "LAST WARNING", gunDesc = "Katana. Faster the angrier he is", element = "CUTS THEM ONCE MORE",
		slotNames = { barrel = "BLADE", mag = "HILT", grip = "SHEATH" },
		hp = 125, walk = 22.5,
		damage = 27, interval = 0.44, pellets = 1, spread = 0, jitter = 0, range = 10, speed = 200, pierce = 0,
		-- Hits everyone in the arc. Every third cut is a heavy one.
		melee = { arc = 125, heavy = 1.7, heavyArc = 190, heavyReach = 1.25 },
		-- 0-100. Hits and kills fill it, it drains when you stop. faster: attack speed at full rage. At 100 the super starts by itself.
		rage = { hit = 2.2, kill = 5, cut = 1, wait = 1.8, drain = 11, faster = 0.9 },
		super = { duration = 5, rate = 2.3, reach = 1.35, wave = 24, waveDamage = 0.5, heal = 0.4, healMax = 1.2 },
		ability = { name = "LAST STEP", desc = "Draw, cross the room, sheathe. Everyone on the way is cut", cooldown = 9, radius = 9, damage = 110, range = 30, width = 4, rage = 15, time = 0.22 },
	},
}
