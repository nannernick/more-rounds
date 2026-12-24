-- `Order` is the 16 items anyone can find (levels 1-3). Permanent gear is in Parts.luau.
-- desc: one plain line, no numbers. stats: what changes (per level for items). A leading "!" marks a drawback.
-- The effects themselves are in server/Players.luau and server/Combat.luau, so keep the numbers here in step.
return {
	Slots = 5,
	MaxLevel = 3,
	Order = {
		"Fork", "Slugs", "Trigger", "Drill", "Barrel", "Knuckles", "Keg", "Boots", "Energy", "Spinner", "Tags", "Plate", "Mag", "Fang", "Coin", "Drone",
	},
	-- Offered instead of items once everything you hold is maxed. These stack.
	Overclock = { "Power", "Vigor" },
	Power = { name = "OVERCLOCK", desc = "Everything you own runs a little hotter", stats = { { "+5% TO ALL DAMAGE", "STACKS FOREVER" } } },
	Vigor = { name = "REINFORCE", desc = "Another plate, another day", stats = { { "+10 MAX HEALTH", "STACKS FOREVER" } } },
	Fork = { name = "TUNING FORK", desc = "Your hits jump to nearby enemies", stats = { { "+1 ARC TARGET", "40% DAMAGE PER ARC", "ARCS BURN AND CHILL TOO" }, { "+2 ARC TARGETS", "40% DAMAGE PER ARC", "ARCS BURN AND CHILL TOO" }, { "+3 ARC TARGETS", "40% DAMAGE PER ARC", "ARCS BURN AND CHILL TOO" } } },
	Slugs = { name = "HEAVY SLUGS", desc = "Bigger, slower, meaner bullets", stats = { { "+30% BULLET DAMAGE", "!-7% FIRE RATE" }, { "+60% BULLET DAMAGE", "!-14% FIRE RATE" }, { "+90% BULLET DAMAGE", "!-21% FIRE RATE" } } },
	Trigger = { name = "HAIR TRIGGER", desc = "It goes off if you look at it", stats = { { "+25% FIRE RATE" }, { "+50% FIRE RATE" }, { "+75% FIRE RATE" } } },
	Drill = { name = "DRILL BITS", desc = "Bullets go through enemies and come out angrier", stats = { { "+1 PIERCE", "+10% DAMAGE PER ENEMY PIERCED" }, { "+2 PIERCE", "+20% DAMAGE PER ENEMY PIERCED" }, { "+3 PIERCE", "+30% DAMAGE PER ENEMY PIERCED" } } },
	Barrel = { name = "SAWN BARREL", desc = "More bullets, less aiming", stats = { { "+1 BULLET PER SHOT", "+20% TOTAL DAMAGE", "!EACH BULLET IS WEAKER" }, { "+2 BULLETS PER SHOT", "+40% TOTAL DAMAGE", "!EACH BULLET IS WEAKER" }, { "+3 BULLETS PER SHOT", "+60% TOTAL DAMAGE", "!EACH BULLET IS WEAKER" } } },
	Knuckles = { name = "BRASS KNUCKLES", desc = "Rewards getting in their face", stats = { { "+40% DAMAGE UP CLOSE", "WITHIN 3 TILES", "DASHES COUNT TOO" }, { "+80% DAMAGE UP CLOSE", "WITHIN 3 TILES", "DASHES COUNT TOO" }, { "+120% DAMAGE UP CLOSE", "WITHIN 3 TILES", "DASHES COUNT TOO" } } },
	Keg = { name = "POWDER KEG", desc = "Enemies explode when you kill them", stats = { { "15% OF THEIR HEALTH", "AS BLAST DAMAGE" }, { "30% OF THEIR HEALTH", "AS BLAST DAMAGE" }, { "45% OF THEIR HEALTH", "AS BLAST DAMAGE" } } },
	Boots = { name = "SPIKED BOOTS", desc = "Dash straight through people", stats = { { "50 DASH DAMAGE", "GROWS EACH FLOOR" }, { "100 DASH DAMAGE", "GROWS EACH FLOOR" }, { "150 DASH DAMAGE", "GROWS EACH FLOOR" } } },
	Energy = { name = "ENERGY DRINK", desc = "Probably not safe to drink", stats = { { "+1 DASH", "+20% DASH RECHARGE" }, { "+2 DASHES", "+40% DASH RECHARGE" }, { "+3 DASHES", "+60% DASH RECHARGE" } } },
	Spinner = { name = "FIDGET SPINNER", desc = "Your secondary comes back sooner", stats = { { "-25% SECONDARY COOLDOWN" }, { "-44% SECONDARY COOLDOWN" }, { "-58% SECONDARY COOLDOWN" } } },
	Tags = { name = "DOG TAGS", desc = "Every kill charges your ability", stats = { { "-0.4S ABILITY COOLDOWN", "PER KILL" }, { "-0.8S ABILITY COOLDOWN", "PER KILL" }, { "-1.2S ABILITY COOLDOWN", "PER KILL" } } },
	Plate = { name = "RIOT PLATE", desc = "Strap a door to your chest", stats = { { "+30 MAX HEALTH" }, { "+60 MAX HEALTH" }, { "+90 MAX HEALTH" } } },
	Mag = { name = "DRUM MAG", desc = "Shoot longer, finish stronger", stats = { { "+40% AMMO OR HEAT LIMIT", "+25% DAMAGE IN THE LAST THIRD" }, { "+80% AMMO OR HEAT LIMIT", "+50% DAMAGE IN THE LAST THIRD" }, { "+120% AMMO OR HEAT LIMIT", "+75% DAMAGE IN THE LAST THIRD" } } },
	Fang = { name = "VAMPIRE FANG", desc = "Heal a little from every kill", stats = { { "+0.7 HEALTH PER KILL" }, { "+1.4 HEALTH PER KILL" }, { "+2.1 HEALTH PER KILL" } } },
	Coin = { name = "LUCKY COIN", desc = "Sometimes you hit way too hard", stats = { { "+12% CRIT CHANCE", "CRITS DEAL 2.5X" }, { "+24% CRIT CHANCE", "CRITS DEAL 2.5X" }, { "+36% CRIT CHANCE", "CRITS DEAL 2.5X" } } },
	Drone = { name = "SCRAP DRONE", desc = "A small friend that shoots", stats = { { "16 DAMAGE PER SHOT", "1.3 SHOTS PER SECOND", "GROWS EACH FLOOR" }, { "16 DAMAGE PER SHOT", "2.7 SHOTS PER SECOND", "GROWS EACH FLOOR" }, { "16 DAMAGE PER SHOT", "4 SHOTS PER SECOND", "GROWS EACH FLOOR" } } },
}
