-- Floors, spawns and shop.
return {
	Floors = 3, -- a normal run; endless keeps going
	RoomsBase = 7,
	RoomsPerFloor = 2,
	RoomsMax = 13,
	Bosses = { "Warden", "Grinder", "Motherboard" },

	ClearHeal = 0.12, -- share of max health healed per cleared room
	FloorHeal = 0.35,

	CountBase = 9,
	CountPerFloor = 3,
	CountPerRoom = 0.6,
	CountPerPlayer = 0.6,
	CountMax = 30,
	HpPerFloor = 0.45,
	BossHpPerFloor = 0.8,
	HpPerRoom = 0.05,
	HpPerPlayer = 0.9,
	EndlessHp = 1.3, -- extra multiplier per floor after the third
	DamagePerFloor = 0.1,
	EliteChance = 0.05,
	EliteChancePerFloor = 0.04,

	Spawns = {
		{ kind = "Chaser", from = 0, weight = 10 },
		{ kind = "Shooter", from = 0, weight = 4 },
		{ kind = "Exploder", from = 2, weight = 4 },
		{ kind = "Charger", from = 4, weight = 3 },
	},

	Shop = {
		{ id = "Item", name = "MYSTERY ITEM", desc = "Choose 1 of 3 items", price = 80 },
		{ id = "Upgrade", name = "WRENCH", desc = "Upgrade an item you hold", price = 65 },
		{ id = "Repair", name = "MEAT CAN", desc = "Heal 50%", price = 35 },
		{ id = "Secondary", name = "GUN CRATE", desc = "A random new secondary", price = 40 },
	},
	SkipScrap = 25,
}
