-- Global numbers. 1 floor tile = 4 studs = 16 art pixels.
return {
	Half = { x = 48, z = 28 }, -- room half size in studs (24 x 14 tiles)
	Open = { x = 80, z = 60 }, -- "no walls" version for line-of-sight checks
	DoorHalf = 4,
	Exit = { x = 0, z = -14, radius = 4 },
	MaxPlayers = 4,

	PlayerRadius = 1.4,
	HitInvuln = 0.4,

	DashTime = 0.18,
	DashSpeed = 95,
	DashInvuln = 0.3,
	DashRecharge = 2.2,

	-- Timed reload: press again while progress is inside this window.
	PerfectFrom = 0.44,
	PerfectTo = 0.7,
	PerfectBonus = 1.3,

	HeatCoolDelay = 0.25,
	HeatCool = 115, -- letting go in time must beat overheating by a lot
	OverheatTime = 3.4,

	ReviveRadius = 7,
	ReviveTime = 3,
	ReviveHp = 0.4,

	BurnTime = 3,
	BurnDps = 4,
	BurnMaxStacks = 5,
	ChillDecay = 14,
	FreezeTime = 1.5,
	ChainRange = 15,

	TestParts = false, -- Studio only: own every part at legendary. Progress is not saved while this is on
	LootTime = 5, -- after a boss: doors and the ladder wait while parts drop
	LootEquip = 3.1, -- when a dropped part has reached you, and may be offered
	InteractRange = 7,
	ScrapRange = 4, -- walk this close to a scrap pile to grab it
	ScrapPull = 11, -- from this close it slides towards you, faster the nearer it is
	ScrapPullSpeed = 16,
	ExitWait = 12,
	GuestRange = 9, -- how close you have to be to somebody waiting in a room
	DoorWait = 4, -- in co-op: time to follow someone who is standing in a door
	ClearSpeed = 1.35, -- everyone walks faster while nothing is shooting

	MaxEnemies = 60,
	SnapshotRate = 20,
	ViewDelay = 0.1,
}
