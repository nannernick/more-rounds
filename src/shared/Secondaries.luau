-- Found during a run. Your core's element is applied by all of them.
return {
	Order = { "Grenade", "Blast", "Turret", "Wall" },
	Grenade = { name = "Grenade Launcher", desc = "Lob an explosive at your aim point", cooldown = 7, damage = 85, radius = 11, range = 42, delay = 0.55 },
	Blast = { name = "Shotgun Blast", desc = "Huge cone that shoves enemies back", cooldown = 5.5, damage = 75, range = 19, arc = 70, knock = 12 },
	Turret = { name = "Deployable Turret", desc = "Fires at nearby enemies for 10s", cooldown = 16, damage = 10, interval = 0.25, range = 34, duration = 10 },
	Wall = { name = "Shield Wall", desc = "Blocks bullets, hurts enemies that touch it", cooldown = 12, damage = 14, half = 8, duration = 6 },
}
