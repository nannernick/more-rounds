-- Found during a run. Your core's element is applied by all of them (see `element` in Cores.luau).
-- stats: card text, keep it in step with the numbers. All damage grows with floors, and with Fidget Spinner.
return {
	Order = { "Grenade", "Blast", "Turret", "Wall", "Guitar", "Gloves", "Watch", "Saw", "Mines" },
	-- Not one of the regular ones: it turns up in the Foundry while somebody still has to find Tetanus. See server/Guests.luau.
	Battery = { name = "CAR BATTERY", desc = "Heavy, and fully charged. Somebody could use this", stats = { "60 DAMAGE TO EVERYONE AROUND YOU", "!SHORT RANGE" }, cooldown = 5, damage = 60, radius = 13 },
	Grenade = { name = "GRENADE LAUNCHER", desc = "Lobs a bomb where you aim. Flies over cover", stats = { "130 DAMAGE TO EVERYONE IN THE BLAST", "LONG RANGE", "!HALF A SECOND TO LAND" }, cooldown = 7, damage = 130, radius = 12, range = 42, delay = 0.55 },
	Blast = { name = "SHOTGUN BLAST", desc = "Hits everything in front of you and shoves it away", stats = { "120 DAMAGE IN A WIDE CONE", "KNOCKS ENEMIES BACK", "!SHORT RANGE" }, cooldown = 5.5, damage = 120, range = 20, arc = 75, knock = 12 },
	Turret = { name = "DEPLOYABLE TURRET", desc = "Stands where you put it and shoots the nearest enemy", stats = { "16 DAMAGE, 4 SHOTS PER SECOND", "LASTS 10 SECONDS", "!NEEDS A CLEAR LINE" }, cooldown = 16, damage = 16, interval = 0.25, range = 36, duration = 10 },
	Wall = { name = "SHIELD WALL", desc = "Stops enemy bullets. Yours pass through", stats = { "50 DAMAGE PER SECOND TO ENEMIES TOUCHING IT", "LASTS 7 SECONDS", "!DOES NOT STOP ENEMIES WALKING" }, cooldown = 12, damage = 25, half = 9, duration = 7 },
	Guitar = { name = "ELECTRIC GUITAR", desc = "Four chords. Everyone nearby feels all of them", stats = { "4 SHOCKWAVES, 42 DAMAGE EACH", "SLOWS WHOEVER IT HITS", "FOLLOWS YOU" }, cooldown = 11, damage = 42, radius = 17, waves = 4, every = 0.45, slow = 2.2 },
	Gloves = { name = "BOXING GLOVES", desc = "Put the gun down for a while", stats = { "PUNCH FOR 7 SECONDS", "34 DAMAGE PER PUNCH", "EVERY HIT MAKES YOU FASTER", "-30% DAMAGE TAKEN", "!VERY SHORT RANGE" }, cooldown = 17, duration = 7, damage = 34, interval = 0.26, reach = 8, arc = 110, fury = 7, faster = 1, taken = 0.7 },
	Watch = { name = "MODIFIED WATCH", desc = "Everyone stops. Except you", stats = { "FREEZES TIME FOR 3 SECONDS", "ENEMIES AND BULLETS STAND STILL", "!LONG COOLDOWN" }, cooldown = 24, duration = 3 },
	Saw = { name = "RETURNING SAW", desc = "Goes out, comes back, does not care who is in between", stats = { "70 DAMAGE EACH WAY", "GOES THROUGH EVERYONE", "FLIES OVER COVER" }, cooldown = 6, damage = 70, range = 30, width = 3, time = 0.55 },
	Mines = { name = "PROXIMITY MINES", desc = "Leave three behind and let them find out", stats = { "3 MINES, 150 DAMAGE EACH", "STAY FOR 25 SECONDS", "!HALF A SECOND TO ARM" }, cooldown = 10, damage = 150, radius = 9, trigger = 4.5, count = 3, duration = 25, arm = 0.5 },
}
