-- scrap: size of the pile it can drop, drop: how often it does (1 for elites and bosses; Run.luau lowers it on later floors).
-- `ai` picks the behavior in server/Enemies.luau. feet: pixels from the center down to the feet, float: hovers.
-- cost: how much of a room's budget it takes, most: no more than this many in one wave (alone; more with a team).
-- shot: how its bullets look (sprite name in art/effects.py). Sprites are named after the key in art/.
return {
	Chaser = { ai = "melee", cost = 0.95, name = "SCUTTLER", hp = 38, speed = 15, radius = 1.7, damage = 8, reach = 4.5, windup = 0.4, scrap = 1, drop = 0.35, color = "#d8455f" },
	Shooter = { ai = "ranged", cost = 0.95, name = "GUNNER", hp = 34, speed = 10, radius = 1.7, damage = 7, keep = 25, interval = 2.3, shotSpeed = 27, scrap = 1, drop = 0.5, color = "#e0a83a" },
	Charger = { ai = "charge", cost = 1.35, most = 3, dizzy = 2.4, name = "RAMMER", hp = 95, speed = 9, radius = 2.4, damage = 16, windup = 0.75, chargeSpeed = 58, chargeTime = 0.6, rest = 1.5, scrap = 2, drop = 0.7, color = "#8f5be0" },
	Exploder = { ai = "bomb", cost = 0.85, most = 5, name = "VOLATILE", hp = 26, speed = 17, radius = 1.6, damage = 18, trigger = 6, fuse = 0.75, blast = 9, scrap = 1, drop = 0.4, color = "#4fd06b" },
	-- sewer
	Sludge = { ai = "melee", cost = 1.1, name = "SLUDGE", hp = 74, speed = 12, radius = 2, damage = 9, reach = 4.5, windup = 0.5, split = 2, scrap = 1, drop = 0.4, color = "#7fc93a" },
	Spitter = { ai = "lob", cost = 0.9, most = 5, name = "SEWER RAT", hp = 38, speed = 13, radius = 1.7, damage = 13, keep = 24, interval = 2.2, blast = 5.5, scrap = 1, drop = 0.5, color = "#b4ff4a" },
	-- desert
	Scarab = { ai = "charge", cost = 1, lead = 0.4, name = "SCARAB", hp = 52, speed = 14, radius = 1.9, damage = 11, windup = 0.55, chargeSpeed = 60, chargeTime = 0.45, rest = 1.1, scrap = 1, drop = 0.45, color = "#1fa0a0" },
	Prickler = { ai = "ranged", cost = 1.1, most = 3, name = "PRICKLER", hp = 58, speed = 8, radius = 1.8, damage = 7, keep = 22, interval = 2.6, shotSpeed = 26, shots = 5, fan = 13, shot = "needle", scrap = 1, drop = 0.5, color = "#4fa84a" },
	Stinger = { ai = "lob", cost = 1.05, most = 4, lobs = 3, name = "STINGER", hp = 46, speed = 15, radius = 1.8, damage = 13, keep = 18, interval = 2.3, blast = 4, scrap = 1, drop = 0.5, color = "#d8783a" },
	-- cold storage
	Icebox = { ai = "breath", cost = 1.3, most = 3, name = "FREEZER", hp = 88, speed = 11, radius = 2.2, damage = 11, reach = 14, windup = 0.7, interval = 2.2, scrap = 1, drop = 0.55, color = "#8ae4e0" },
	-- casino
	Dealer = { ai = "ranged", cost = 1, most = 5, deal = 0.11, name = "DEALER", hp = 40, speed = 12, radius = 1.8, damage = 7, keep = 22, interval = 2.4, shotSpeed = 30, shots = 3, fan = 15, shot = "card", scrap = 1, drop = 0.5, color = "#e0244a" },
	Roller = { ai = "charge", cost = 1.1, most = 4, name = "BAD ROLL", hp = 70, speed = 11, radius = 2, damage = 13, windup = 0.6, chargeSpeed = 56, chargeTime = 0.38, rest = 1.3, again = 2, scrap = 2, drop = 0.6, color = "#ff4d6a" },
	-- the strip
	Boombox = { ai = "hype", cost = 1.3, most = 1, name = "BOOMBOX", hp = 66, speed = 12, radius = 2.1, damage = 11, keep = 24, interval = 4.2, windup = 0.8, blast = 7, range = 20, hype = 1.4, hypeTime = 3.5, scrap = 2, drop = 0.7, color = "#ff5ab0" },
	-- greenhouse
	Thorn = { ai = "root", cost = 1.6, most = 3, name = "FLYTRAP", hp = 85, speed = 0, radius = 2, damage = 12, interval = 2.4, scrap = 1, drop = 0.6, color = "#4fc05a" },
	Buzzer = { ai = "charge", cost = 0.7, name = "HORNET", hp = 24, speed = 21, radius = 1.4, damage = 8, windup = 0.45, chargeSpeed = 64, chargeTime = 0.32, rest = 0.7, orbit = 15, float = true, scrap = 1, drop = 0.3, color = "#ffc62e" },
	-- space station
	Drifter = { ai = "warp", cost = 1.1, most = 4, name = "DRIFTER", hp = 52, speed = 9, radius = 1.8, damage = 8, interval = 3.4, shotSpeed = 21, ring = 7, float = true, scrap = 1, drop = 0.5, color = "#c05af0" },
	Orbiter = { ai = "laser", cost = 1.25, most = 3, name = "WATCHER", hp = 58, speed = 11, radius = 2, damage = 13, keep = 27, interval = 3, windup = 0.95, float = true, scrap = 2, drop = 0.6, color = "#ffb03b" },
	-- training floor only
	Dummy = { ai = "dummy", cost = 1, name = "VOLUNTEER", hp = 40, speed = 0, radius = 2, damage = 0, scrap = 0, drop = 0, color = "#d8a860" },
	-- Elites also get one of these from floor 2. color: their outline.
	Traits = {
		{ id = "bomb", name = "BOMBER", color = "#ff5a3c" }, -- blows up when it dies
		{ id = "split", name = "SPLITTER", color = "#6ade5a" }, -- leaves two smaller ones
		{ id = "shield", name = "SHIELDED", color = "#7fdcff" }, -- untouchable for a second, every five
	},
	Elite = { hp = 2.6, damage = 1.35, scale = 1.35, scrap = 3 },

	-- Each boss has an attack list for each of its 3 phases. Attacks live in server/Enemies.luau.
	-- Small ones never reach the third, so it opens with the attack that is only seen there. rage: what the screen says as phase 2 and 3 start.
	Warden = {
		ai = "boss", boss = true, name = "THE WARDEN", hp = 3500, speed = 7, radius = 5, damage = 11.5, scrap = 8, color = "#ff3d55", chargeSpeed = 62,
		patterns = { { "volley", "cell", "volley", "ball" }, { "cell", "charge", "ball", "summon", "volley" }, { "lockdown", "charge", "cell", "ball", "summon", "volley" } },
		rage = { "NOBODY LEAVES", "LOCKDOWN" },
		minion = "Chaser",
	},
	Grinder = {
		ai = "boss", boss = true, name = "THE GRINDER", hp = 3700, speed = 11, radius = 5, damage = 11, scrap = 8, color = "#ff9a2b", chargeSpeed = 70,
		patterns = { { "ram", "saws", "ram", "quake" }, { "ram", "saws", "quake" }, { "press", "ram", "saws", "ram", "quake" } },
		rage = { "OVERDRIVE", "PRESS IS RUNNING" },
	},
	Motherboard = {
		ai = "boss", boss = true, name = "MOTHERBOARD", hp = 3300, speed = 5, radius = 5, damage = 10.5, scrap = 8, color = "#4dffb0", chargeSpeed = 0,
		patterns = { { "scan", "blink", "lasers", "defrag" }, { "defrag", "blink", "scan", "summon", "lasers" }, { "crash", "scan", "blink", "lasers", "defrag", "summon" } },
		rage = { "DRIVER ERROR", "FATAL ERROR" },
		minion = "Shooter",
	},
	RatKing = {
		ai = "boss", boss = true, name = "THE RAT KING", hp = 3600, speed = 9, radius = 5, damage = 12, scrap = 8, color = "#b4ff4a", chargeSpeed = 60,
		patterns = { { "flood", "flop", "rats", "flop" }, { "rats", "flop", "summon", "flood", "flop" }, { "stampede", "flop", "flood", "summon", "flop" } },
		rage = { "HE CALLS THE COURT", "STAMPEDE" },
		minion = "Sludge",
	},
	LadyLuck = {
		ai = "boss", boss = true, name = "LADY LUCK", hp = 3500, speed = 6, radius = 5, damage = 11.5, scrap = 8, color = "#ffc93c", chargeSpeed = 0,
		patterns = { { "cards", "dice", "jackpot" }, { "jackpot", "dice", "summon", "cards" }, { "sevens", "cards", "dice", "jackpot", "summon" } },
		rage = { "DOUBLE OR NOTHING", "ALL IN" },
		minion = "Dealer",
	},
	MotherThorn = {
		ai = "boss", boss = true, name = "MOTHER THORN", hp = 3900, speed = 3, radius = 5, damage = 11, scrap = 8, color = "#ff6aa0", chargeSpeed = 0,
		patterns = { { "petals", "roots", "pods" }, { "roots", "petals", "summon", "pods" }, { "bloom", "roots", "petals", "pods", "summon" } },
		rage = { "SHE HAS SPROUTED", "FULL BLOOM" },
		minion = "Buzzer",
	},
	Stowaway = {
		ai = "boss", boss = true, name = "THE STOWAWAY", hp = 3200, speed = 7, radius = 5, damage = 12.5, scrap = 8, color = "#c05ae8", chargeSpeed = 0, float = true,
		patterns = { { "collapse", "echo", "fold" }, { "fold", "echo", "summon", "collapse", "fold" }, { "hole", "echo", "fold", "collapse", "summon" } },
		rage = { "IT KNOWS WHERE YOU WERE", "HULL BREACH" },
		minion = "Drifter",
	},
	-- Never walks: it dives under the floor and comes up beneath you.
	SandWorm = {
		ai = "boss", boss = true, name = "OLD SWALLOWER", hp = 3500, speed = 0, radius = 5, damage = 11, scrap = 8, color = "#ffb84a", chargeSpeed = 64, digSpeed = 25,
		patterns = { { "burrow", "spit", "charge" }, { "burrow", "quicksand", "charge", "spit" }, { "hunt", "spit", "quicksand", "burrow", "charge" } },
		rage = { "IT IS STILL HUNGRY", "FEEDING TIME" },
	},
}
