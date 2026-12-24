-- Found during a run. Your core's element is applied by all of them (see `element` in Cores.luau).
-- stats: card text, keep it in step with the numbers.
return {
	Order = { "Grenade", "Blast", "Turret", "Wall" },
	Grenade = { name = "GRENADE LAUNCHER", desc = "Lobs a bomb where you aim. Flies over cover", stats = { "85 DAMAGE TO EVERYONE IN THE BLAST", "LONG RANGE", "!HALF A SECOND TO LAND" }, cooldown = 7, damage = 85, radius = 11, range = 42, delay = 0.55 },
	Blast = { name = "SHOTGUN BLAST", desc = "Hits everything in front of you and shoves it away", stats = { "75 DAMAGE IN A WIDE CONE", "KNOCKS ENEMIES BACK", "!SHORT RANGE" }, cooldown = 5.5, damage = 75, range = 19, arc = 70, knock = 12 },
	Turret = { name = "DEPLOYABLE TURRET", desc = "Stands where you put it and shoots the nearest enemy", stats = { "10 DAMAGE, 4 SHOTS PER SECOND", "LASTS 10 SECONDS", "!NEEDS A CLEAR LINE" }, cooldown = 16, damage = 10, interval = 0.25, range = 34, duration = 10 },
	Wall = { name = "SHIELD WALL", desc = "Stops enemy bullets. Yours pass through", stats = { "28 DAMAGE PER SECOND TO ENEMIES TOUCHING IT", "LASTS 6 SECONDS", "!DOES NOT STOP ENEMIES WALKING" }, cooldown = 12, damage = 14, half = 8, duration = 6 },
}
