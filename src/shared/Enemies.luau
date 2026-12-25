-- scrap: size of the pile it can drop, drop: how often it does (1 for elites and bosses; Run.luau lowers it on later floors).
-- `ai` picks the behavior in server/Enemies.luau. feet: pixels from the center down to the feet, float: hovers.
-- cost: how much of a room's budget it takes, most: no more than this many in one wave (alone; more with a team).
-- shot: how its bullets look (sprite name in art/effects.py). Sprites are named after the key in art/.
-- desc, attack, tip: what the collection says once you have met it.
return {
	Chaser = { ai = "melee", cost = 0.95, name = "SCUTTLER", hp = 38, speed = 15, radius = 1.7, damage = 8, reach = 4.5, windup = 0.4, scrap = 1, drop = 0.35, color = "#d8455f", desc = "A crab with one claw too many", attack = "Walks up and swipes at whatever is in front of it", tip = "Back up when the circle shows. It swings at the old spot" },
	Shooter = { ai = "ranged", cost = 0.95, name = "GUNNER", hp = 34, speed = 10, radius = 1.7, damage = 7, keep = 25, interval = 2.3, shotSpeed = 27, scrap = 1, drop = 0.5, color = "#e0a83a", desc = "Bucket on its head, cannon for an arm, no plan", attack = "Keeps its distance and fires single shots", tip = "Hide behind a crate until it comes looking for you" },
	Charger = { ai = "charge", cost = 1.35, most = 3, dizzy = 2.4, name = "RAMMER", hp = 95, speed = 9, radius = 2.4, damage = 16, windup = 0.75, chargeSpeed = 58, chargeTime = 0.6, rest = 1.5, scrap = 2, drop = 0.7, color = "#8f5be0", desc = "Has never once used a door", attack = "Lines you up, then runs you over", tip = "Stand in front of a wall. It hits that and sees stars" },
	Exploder = { ai = "bomb", cost = 0.85, most = 5, name = "VOLATILE", hp = 26, speed = 17, radius = 1.6, damage = 18, trigger = 6, fuse = 0.75, blast = 9, scrap = 1, drop = 0.4, color = "#4fd06b", desc = "Lonely. Wants a hug", attack = "Runs up to you and blows itself up", tip = "Let it light up in a crowd, then leave. It takes them along" },
	-- sewer
	Sludge = { ai = "melee", cost = 1.1, name = "SLUDGE", hp = 74, speed = 12, radius = 2, damage = 9, reach = 4.5, windup = 0.5, split = 2, scrap = 1, drop = 0.4, color = "#7fc93a", desc = "Do not ask what is in it", attack = "Swings when it is close. Splits in two when it dies", tip = "Save some ammo for the halves. They are quicker" },
	Spitter = { ai = "lob", cost = 0.9, most = 5, name = "SEWER RAT", hp = 38, speed = 13, radius = 1.7, damage = 13, keep = 24, interval = 2.2, blast = 5.5, scrap = 1, drop = 0.5, color = "#b4ff4a", desc = "Eats anything. Keeps nothing down", attack = "Lobs a lump over cover, onto where you stand", tip = "Cover does not help. Keep walking" },
	-- desert
	Scarab = { ai = "charge", cost = 1, lead = 0.4, name = "SCARAB", hp = 52, speed = 14, radius = 1.9, damage = 11, windup = 0.55, chargeSpeed = 60, chargeTime = 0.45, rest = 1.1, scrap = 1, drop = 0.45, color = "#1fa0a0", desc = "Older than the temple and just as friendly", attack = "Short, quick rushes at where you are going", tip = "Turn around when it rears up. It aims ahead of you" },
	Prickler = { ai = "ranged", cost = 1.1, most = 3, name = "PRICKLER", hp = 58, speed = 8, radius = 1.8, damage = 7, keep = 22, interval = 2.6, shotSpeed = 26, shots = 5, fan = 13, shot = "needle", scrap = 1, drop = 0.5, color = "#4fa84a", desc = "Wanted in three deserts. This is one of them", attack = "Fires a fan of five needles", tip = "Step back. The further away you are, the wider the gaps" },
	Stinger = { ai = "lob", cost = 1.05, most = 4, lobs = 3, name = "STINGER", hp = 46, speed = 15, radius = 1.8, damage = 13, keep = 18, interval = 2.3, blast = 4, scrap = 1, drop = 0.5, color = "#d8783a", desc = "Lets the tail do the talking", attack = "Three globs in a row, right across your path", tip = "Step forward or back. Sideways is where the next one lands" },
	-- cold storage
	Icebox = { ai = "breath", cost = 1.3, most = 3, name = "FREEZER", hp = 88, speed = 11, radius = 2.2, damage = 11, reach = 14, windup = 0.7, interval = 2.2, scrap = 1, drop = 0.55, color = "#8ae4e0", desc = "Best before: a long time ago", attack = "Breathes a cone of cold that hurts and slows you", tip = "It cannot turn while it breathes. Walk around it" },
	-- casino
	Dealer = { ai = "ranged", cost = 1, most = 5, deal = 0.11, name = "DEALER", hp = 40, speed = 12, radius = 1.8, damage = 7, keep = 22, interval = 2.4, shotSpeed = 30, shots = 3, fan = 15, shot = "card", scrap = 1, drop = 0.5, color = "#e0244a", desc = "The house always wins. He is the house", attack = "Deals three cards, one after the other, across you", tip = "Move against the sweep, or put a crate in between" },
	Roller = { ai = "charge", cost = 1.1, most = 4, name = "BAD ROLL", hp = 70, speed = 11, radius = 2, damage = 13, windup = 0.6, chargeSpeed = 56, chargeTime = 0.38, rest = 1.3, again = 2, scrap = 2, drop = 0.6, color = "#ff4d6a", desc = "Nobody has ever thrown a six with it", attack = "Charges three times without stopping", tip = "Dodge all three before you shoot back. Then it rests" },
	-- the strip
	Boombox = { ai = "hype", cost = 1.3, most = 1, name = "BOOMBOX", hp = 66, speed = 12, radius = 2.1, damage = 11, keep = 24, interval = 4.2, windup = 0.8, blast = 7, range = 20, hype = 1.4, hypeTime = 3.5, scrap = 2, drop = 0.7, color = "#ff5ab0", desc = "Only knows one song. It is loud", attack = "Speeds up everyone near it. Hurts if you stand close", tip = "Shoot it first. The rest calms down by itself" },
	-- greenhouse
	Thorn = { ai = "root", cost = 1.6, most = 3, name = "FLYTRAP", hp = 85, speed = 0, radius = 2, damage = 12, interval = 2.4, scrap = 1, drop = 0.6, color = "#4fc05a", desc = "Feed twice a day. It does not mind what", attack = "Sends a row of thorns up through the floor", tip = "It cannot walk. Step out of the row and take your time" },
	Buzzer = { ai = "charge", cost = 0.7, name = "HORNET", hp = 24, speed = 21, radius = 1.4, damage = 8, windup = 0.45, chargeSpeed = 64, chargeTime = 0.32, rest = 0.7, orbit = 15, float = true, scrap = 1, drop = 0.3, color = "#ffc62e", desc = "Took the job for the uniform", attack = "Circles you, then dives in a straight line", tip = "One dive, one pause. Shoot it during the pause" },
	-- space station
	Drifter = { ai = "warp", cost = 1.1, most = 4, name = "DRIFTER", hp = 52, speed = 9, radius = 1.8, damage = 8, interval = 3.4, shotSpeed = 21, ring = 7, float = true, scrap = 1, drop = 0.5, color = "#c05af0", desc = "Brought its own water. You never know", attack = "Vanishes, turns up near you and lets go of a ring of shots", tip = "A circle shows where it is going. Be somewhere else" },
	Orbiter = { ai = "laser", cost = 1.25, most = 3, name = "WATCHER", hp = 58, speed = 11, radius = 2, damage = 13, keep = 27, interval = 3, windup = 0.95, float = true, scrap = 2, drop = 0.6, color = "#ffb03b", desc = "Sees everything. Understands none of it", attack = "Locks a beam onto where you stand, then fires", tip = "Step out of the line. The beam does not follow" },
	-- Nocturne, until somebody beats him. See server/Guests.luau. Drawn as the character himself.
	Duelist = {
		ai = "duel", boss = true, name = "NOCTURNE", hp = 2900, speed = 17, radius = 2.4, damage = 12, keep = 21, scrap = 6, color = "#ff3a5a",
		rage = { "ENOUGH WARMING UP" },
	},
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
		desc = "A jail that went for a walk. Someone is still in there", attack = "Drops a cell around you, swings a ball and chain", tip = "The ball cannot reach you right next to him",
		patterns = { { "volley", "cell", "volley", "ball" }, { "cell", "charge", "ball", "summon", "volley" }, { "lockdown", "charge", "cell", "ball", "summon", "volley" } },
		rage = { "NOBODY LEAVES", "LOCKDOWN" },
		minion = "Chaser",
	},
	Grinder = {
		ai = "boss", boss = true, name = "THE GRINDER", hp = 3700, speed = 11, radius = 5, damage = 11, scrap = 8, color = "#ff9a2b", chargeSpeed = 70,
		desc = "Recycling, with a bit of a temper", attack = "Rams, throws saws and shakes the floor", tip = "Let it hit the wall, then unload. It needs a moment",
		patterns = { { "ram", "saws", "ram", "quake" }, { "ram", "saws", "quake" }, { "press", "ram", "saws", "ram", "quake" } },
		rage = { "OVERDRIVE", "PRESS IS RUNNING" },
	},
	Motherboard = {
		ai = "boss", boss = true, name = "MOTHERBOARD", hp = 3300, speed = 5, radius = 5, damage = 10.5, scrap = 8, color = "#4dffb0", chargeSpeed = 0,
		desc = "Out of memory. Never out of ideas", attack = "Covers the floor in a grid of beams and tiles", tip = "Find the free lane early. The other half comes next",
		patterns = { { "scan", "blink", "lasers", "defrag" }, { "defrag", "blink", "scan", "summon", "lasers" }, { "crash", "scan", "blink", "lasers", "defrag", "summon" } },
		rage = { "DRIVER ERROR", "FATAL ERROR" },
		minion = "Shooter",
	},
	RatKing = {
		ai = "boss", boss = true, name = "THE RAT KING", hp = 3600, speed = 9, radius = 5, damage = 12, scrap = 8, color = "#b4ff4a", chargeSpeed = 60,
		desc = "Elected by nobody. Crowned anyway", attack = "Floods the room, sends his rats and flops on top of you", tip = "Every flood has one gap. After a flop he is out of breath",
		patterns = { { "flood", "flop", "rats", "flop" }, { "rats", "flop", "summon", "flood", "flop" }, { "stampede", "flop", "flood", "summon", "flop" } },
		rage = { "HE CALLS THE COURT", "STAMPEDE" },
		minion = "Sludge",
	},
	LadyLuck = {
		ai = "boss", boss = true, name = "LADY LUCK", hp = 3500, speed = 6, radius = 5, damage = 11.5, scrap = 8, color = "#ffc93c", chargeSpeed = 0,
		desc = "Your money is hers. So is the rest", attack = "Cards, dice and rings of coins. She rolls for how many", tip = "Count the reels. Each ring has a gap close to the last one",
		patterns = { { "cards", "dice", "jackpot" }, { "jackpot", "dice", "summon", "cards" }, { "sevens", "cards", "dice", "jackpot", "summon" } },
		rage = { "DOUBLE OR NOTHING", "ALL IN" },
		minion = "Dealer",
	},
	MotherThorn = {
		ai = "boss", boss = true, name = "MOTHER THORN", hp = 3900, speed = 3, radius = 5, damage = 11, scrap = 8, color = "#ff6aa0", chargeSpeed = 0,
		desc = "She talks to her plants. They answer", attack = "Opens petals of bullets and sends roots along the floor", tip = "Stand between the petals. Pods burst, so do not wait next to one",
		patterns = { { "petals", "roots", "pods" }, { "roots", "petals", "summon", "pods" }, { "bloom", "roots", "petals", "pods", "summon" } },
		rage = { "SHE HAS SPROUTED", "FULL BLOOM" },
		minion = "Buzzer",
	},
	Stowaway = {
		ai = "boss", boss = true, name = "THE STOWAWAY", hp = 3200, speed = 7, radius = 5, damage = 12.5, scrap = 8, color = "#c05ae8", chargeSpeed = 0, float = true,
		desc = "Came with the cargo. Ate the cargo", attack = "Folds the room, closes rings around you and hits where you have been", tip = "Keep walking and never turn back",
		patterns = { { "collapse", "echo", "fold" }, { "fold", "echo", "summon", "collapse", "fold" }, { "hole", "echo", "fold", "collapse", "summon" } },
		rage = { "IT KNOWS WHERE YOU WERE", "HULL BREACH" },
		minion = "Drifter",
	},
	-- Never walks: it dives under the floor and comes up beneath you.
	SandWorm = {
		ai = "boss", boss = true, name = "OLD SWALLOWER", hp = 3500, speed = 0, radius = 5, damage = 11, scrap = 8, color = "#ffb84a", chargeSpeed = 64, digSpeed = 25,
		desc = "Mostly mouth. The rest is digestion", attack = "Dives, comes up under your feet and spits sand", tip = "Nothing hurts it under the sand. Keep moving until it is up",
		patterns = { { "burrow", "spit", "charge" }, { "burrow", "quicksand", "charge", "spit" }, { "hunt", "spit", "quicksand", "burrow", "charge" } },
		rage = { "IT IS STILL HUNGRY", "FEEDING TIME" },
	},
}
