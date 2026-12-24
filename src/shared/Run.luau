-- A run is one chapter: a few floors in one zone, ending with that zone's boss. Beating it unlocks starting from the next.
return {
	Stages = 5, -- floors per chapter
	RoomsBase = 6,
	RoomsPerFloor = 0.6,
	RoomsMax = 9,
	Bosses = { "Warden", "Grinder", "Motherboard", "RatKing", "LadyLuck", "MotherThorn", "Stowaway", "SandWorm" },
	SmallBossHp = 0.65, -- floors before the last get a random boss with less health that never reaches its final phase
	BigBossHp = 0.85,

	-- Starting past chapter 1 gives an item choice for every floor you skipped, up to this many.
	SkipItemsMax = 8,

	FirstWave = 0.6, -- share of a room's enemies that is there at the start
	NextWave = 0.3, -- the rest comes when this share of the first wave is left
	FlatPerFloor = 0.15, -- abilities, secondaries and other fixed damage grow this much, so they keep up with enemy health
	FlatPerChapter = 0.08,

	ClearHeal = 0.12, -- share of max health healed per cleared room
	FloorHeal = 0.35,

	CountBase = 9,
	CountPerFloor = 2,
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
	-- Added per chapter. The first two steps are bigger, because that is where the head start items kick in.
	HpPerChapter = 0.3,
	HpPerChapterLate = 0.07,
	DamagePerChapter = 0.03,
	CountPerChapter = 0.8,

	Nightmare = { count = 1.2, hp = 1.2, damage = 1.12, speed = 1.1, elite = 0.08, bossWait = 0.72, luck = 2, tickets = 2 },

	-- Tickets buy skins.
	TicketsPerBoss = 8,
	TicketsPerChapter = 40, -- for beating a chapter, plus this much more per chapter number:
	TicketsPerChapterStep = 10,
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
