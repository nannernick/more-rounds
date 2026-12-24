-- One zone per chapter, in order. After the last one they start over, harder.
-- art: which set of walls and floors (floor1, wall1...). boss: waits on the last floor. The other floors get a random smaller boss.
-- hazard: what the vents in this zone do, see Rooms.luau.
-- spawns: { enemy, rooms cleared before it can appear, weight }
return {
	{
		id = "foundry", name = "THE FOUNDRY", short = "FOUNDRY", song = "foundry", hazard = "vent", art = 1, boss = "Grinder", color = "#ff9a3d", lamp = "#ff9a3d", mote = "#ffb060", drift = "up",
		spawns = { { "Chaser", 0, 10 }, { "Shooter", 0, 4 }, { "Exploder", 2, 4 }, { "Charger", 4, 3 } },
	},
	{
		id = "sewer", name = "TOXIC SEWER", short = "SEWER", song = "sewer", hazard = "slime", art = 4, boss = "RatKing", color = "#a6ff3d", lamp = "#a6ff3d", mote = "#c8f58a", drift = "up",
		spawns = { { "Sludge", 0, 8 }, { "Spitter", 0, 4 }, { "Chaser", 0, 5 }, { "Exploder", 4, 3 } },
	},
	{
		id = "desert", name = "BURIED TEMPLE", short = "DESERT", song = "desert", hazard = "sand", art = 8, boss = "SandWorm", color = "#ffb84a", lamp = "#ffb84a", mote = "#ffe0a0", drift = "side",
		spawns = { { "Scarab", 0, 7 }, { "Prickler", 0, 4 }, { "Stinger", 0, 4 }, { "Chaser", 1, 4 } },
	},
	{
		id = "cold", name = "COLD STORAGE", short = "COLD STORAGE", song = "cold", hazard = "frost", art = 2, boss = "Motherboard", color = "#5fe6ff", lamp = "#5fe6ff", mote = "#c8f4ff", drift = "down",
		spawns = { { "Shooter", 0, 5 }, { "Chaser", 0, 5 }, { "Orbiter", 0, 3 }, { "Charger", 1, 4 } },
	},
	{
		id = "casino", name = "HAUNTED CASINO", short = "CASINO", song = "casino", hazard = "vent", art = 5, boss = "LadyLuck", color = "#ffd23c", lamp = "#ffd23c", mote = "#ffe9a0", drift = "down",
		spawns = { { "Dealer", 0, 6 }, { "Roller", 0, 5 }, { "Exploder", 0, 5 }, { "Chaser", 0, 4 } },
	},
	{
		id = "neon", name = "THE STRIP", short = "THE STRIP", song = "neon", hazard = "laser", art = 3, boss = "Warden", color = "#ff4d8a", lamp = "#ff4d8a", mote = "#ff6ab0", drift = "up",
		spawns = { { "Buzzer", 0, 5 }, { "Dealer", 0, 4 }, { "Exploder", 0, 5 }, { "Roller", 2, 4 } },
	},
	{
		id = "greenhouse", name = "OVERGROWN GREENHOUSE", short = "GREENHOUSE", song = "greenhouse", hazard = "vent", art = 6, boss = "MotherThorn", color = "#7ade6a", lamp = "#ffe9c0", mote = "#d8ff9a", drift = "down",
		spawns = { { "Buzzer", 0, 8 }, { "Thorn", 0, 4 }, { "Sludge", 0, 4 }, { "Charger", 2, 3 } },
	},
	{
		id = "station", name = "SPACE STATION", short = "STATION", song = "station", hazard = "laser", art = 7, boss = "Stowaway", color = "#8a9aff", lamp = "#a8b4ff", mote = "#ffffff", drift = "up",
		spawns = { { "Drifter", 0, 6 }, { "Orbiter", 0, 4 }, { "Chaser", 0, 6 }, { "Shooter", 0, 4 } },
	},
} :: { any }
