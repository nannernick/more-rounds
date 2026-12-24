-- One zone per chapter, in order. After the last one they start over, harder.
-- art: which set of walls and floors (floor1, wall1...). boss: waits on the last floor. The other floors get a random smaller boss.
-- spawns: { enemy, rooms cleared before it can appear, weight }
return {
	{
		id = "foundry", name = "THE FOUNDRY", short = "FOUNDRY", song = "foundry", art = 1, boss = "Grinder", color = "#ff9a3d", lamp = "#ff9a3d", mote = "#ffb060", drift = "up",
		spawns = { { "Chaser", 0, 10 }, { "Shooter", 0, 4 }, { "Exploder", 2, 4 }, { "Charger", 4, 3 } },
	},
	{
		id = "cold", name = "COLD STORAGE", short = "COLD STORAGE", song = "cold", art = 2, boss = "Motherboard", color = "#5fe6ff", lamp = "#5fe6ff", mote = "#c8f4ff", drift = "down",
		spawns = { { "Chaser", 0, 7 }, { "Shooter", 0, 7 }, { "Charger", 1, 4 }, { "Exploder", 3, 3 } },
	},
	{
		id = "neon", name = "THE STRIP", short = "THE STRIP", song = "neon", art = 3, boss = "Warden", color = "#ff4d8a", lamp = "#ff4d8a", mote = "#ff6ab0", drift = "up",
		spawns = { { "Chaser", 0, 8 }, { "Exploder", 0, 6 }, { "Shooter", 1, 5 }, { "Charger", 2, 5 } },
	},
} :: { any }
