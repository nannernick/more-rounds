-- A run is one chapter: a few floors in one zone, ending with that zone's boss. Beating it unlocks starting from the next.
return {
	Stages = 5, -- floors per chapter
	RoomsBase = 6,
	RoomsPerFloor = 0.6,
	RoomsMax = 9,
	Bosses = { "Warden", "Grinder", "Motherboard", "RatKing", "LadyLuck", "MotherThorn", "Stowaway", "SandWorm" },
	SmallBossHp = 0.85, -- floors before the last get a random boss with less health that never reaches its final phase
	BigBossHp = 1.15,

	FirstWave = 0.6, -- share of a room's enemies that is there at the start
	NextWave = 0.5, -- the next wave comes when this share of the last one is left
	-- What a wave is made of. from: rooms cleared so far (counted like in Zones.luau) before it can come up. The rest is front line.
	Mixes = {
		{ from = 0, ranged = 0.35, trouble = 0 },
		{ from = 2, ranged = 0.1, trouble = 0.4 },
		{ from = 4, ranged = 0.55, trouble = 0.15 },
		{ from = 5, ranged = 0.3, trouble = 0.3 },
		{ from = 8, ranged = 0.25, trouble = 0.55 },
	},
	-- The rooms with a twist. waves: how the budget is split, arrive: how each of them comes (see sendSquad).
	ModMixes = {
		Swarm = { ranged = 0.1, trouble = 0.15, waves = { 0.4, 0.2, 0.2, 0.2 }, arrive = { "sides", "doors", "doors", "ring" }, next = 0.6 },
		Bounty = { ranged = 0.35, trouble = 0.15, waves = { 0.5, 0.5 }, arrive = { "line", "doors" } },
		Volatile = { ranged = 0.2, trouble = 0.4, kind = "Exploder", waves = { 0.6, 0.4 }, arrive = { "line", "sides" } },
		Blackout = { ranged = 0.15, trouble = 0.25, waves = { 0.55, 0.45 }, arrive = { "sides", "ring" } },
	},
	FlatPerFloor = 0.15, -- abilities, secondaries and other fixed damage grow this much, so they keep up with enemy health
	FlatPerChapter = 0.08,

	ClearHeal = 0.12, -- share of max health healed per cleared room
	FloorHeal = 0.35,

	CountBase = 9,
	CountPerFloor = 2.2,
	CountPerRoom = 0.6,
	CountPerPlayer = 0.6,
	CountMax = 28,
	HpPerFloor = 0.4,
	BossHpPerFloor = 0.42,
	HpPerRoom = 0.05,
	HpPerPlayer = 0.9,
	DamagePerFloor = 0.05,
	EliteChance = 0.05,
	EliteChancePerFloor = 0.03,
	-- Added per chapter. Every run starts with nothing, so later chapters hit harder and send more instead of just having more health.
	EnemyHp = 1,
	EnemyDamage = 1.2,
	EnemyHaste = 1.12, -- enemies wait this much less between attacks and shoot this much faster
	HpPerChapter = 0.08,
	DamagePerChapter = 0.05,
	CountPerChapter = 0.7,
	EliteChancePerChapter = 0.015,

	Nightmare = { count = 1.2, hp = 1.2, damage = 1.12, speed = 1.1, elite = 0.08, bossWait = 0.72, luck = 2, tickets = 2 },

	-- Tickets buy skins, and those should take a while.
	TicketsPerBoss = 1,
	TicketsPerChapter = 8, -- for beating a chapter, plus this much more per chapter number:
	TicketsPerChapterStep = 3,
	Crates = 1, -- for beating a nightmare chapter

	Shop = {
		{ id = "Item", name = "MYSTERY ITEM", desc = "Choose 1 of 3 items", price = 15 },
		{ id = "Upgrade", name = "WRENCH", desc = "Upgrade an item you hold", price = 12 },
		{ id = "Repair", name = "MEAT CAN", desc = "Heal 50%", price = 6 },
		{ id = "Secondary", name = "GUN CRATE", desc = "A random new secondary. Your old one drops on the floor", price = 8 },
	},
	ScrapPerFloor = 0.9, -- drop chance is divided by 1 + this per floor (and per extra player below)
	ScrapPerPlayer = 0.8,
	SkipScrap = 5,
}
