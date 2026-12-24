-- `Order` is the 19 items anyone can find (levels 1-3). Permanent gear is in Parts.luau.
-- desc: one plain line, no numbers. stats: what changes (per level for items). A leading "!" marks a drawback.
-- The effects themselves are in server/Players.luau and server/Combat.luau, so keep the numbers here in step.
return {
	Slots = 5,
	MaxLevel = 3,
	Order = {
		"Fork", "Slugs", "Trigger", "Drill", "Barrel", "Knuckles", "Keg", "Boots", "Energy", "Spinner", "Tags", "Plate", "Mag", "Fang", "Coin", "Drone",
		"Magnet", "Ball", "Skates",
	},
	-- Offered instead of items once everything you hold is maxed. These stack.
	Overclock = { "Power", "Vigor" },
	Power = { name = "OVERCLOCK", desc = "Everything you own runs a little hotter", stats = { { "+5% TO ALL DAMAGE", "STACKS FOREVER" } } },
	Vigor = { name = "REINFORCE", desc = "Another plate, another day", stats = { { "+10 MAX HEALTH", "STACKS FOREVER" } } },
	Fork = { name = "TUNING FORK", desc = "Your hits jump to nearby enemies", stats = { { "+1 ARC TARGET", "30% DAMAGE PER ARC", "ARCS BURN AND CHILL TOO" }, { "+2 ARC TARGETS", "30% DAMAGE PER ARC", "ARCS BURN AND CHILL TOO" }, { "+3 ARC TARGETS", "30% DAMAGE PER ARC", "ARCS BURN AND CHILL TOO" } } },
	Slugs = { name = "HEAVY SLUGS", desc = "Bigger, slower, meaner bullets", stats = { { "+22% BULLET DAMAGE", "!-7% FIRE RATE" }, { "+44% BULLET DAMAGE", "!-14% FIRE RATE" }, { "+66% BULLET DAMAGE", "!-21% FIRE RATE" } } },
	Trigger = { name = "HAIR TRIGGER", desc = "It goes off if you look at it", stats = { { "+16% FIRE RATE" }, { "+32% FIRE RATE" }, { "+48% FIRE RATE" } } },
	Drill = { name = "DRILL BITS", desc = "Bullets go through enemies and come out angrier", stats = { { "+1 PIERCE", "+8% DAMAGE PER ENEMY PIERCED" }, { "+2 PIERCE", "+16% DAMAGE PER ENEMY PIERCED" }, { "+3 PIERCE", "+24% DAMAGE PER ENEMY PIERCED" } } },
	Barrel = { name = "SAWN BARREL", desc = "More bullets, less aiming", stats = { { "+1 BULLET PER SHOT", "+14% TOTAL DAMAGE", "!EACH BULLET IS WEAKER" }, { "+2 BULLETS PER SHOT", "+28% TOTAL DAMAGE", "!EACH BULLET IS WEAKER" }, { "+3 BULLETS PER SHOT", "+42% TOTAL DAMAGE", "!EACH BULLET IS WEAKER" } } },
	Knuckles = { name = "BRASS KNUCKLES", desc = "Rewards getting in their face", stats = { { "+28% DAMAGE UP CLOSE", "WITHIN 3 TILES", "DASHES COUNT TOO" }, { "+56% DAMAGE UP CLOSE", "WITHIN 3 TILES", "DASHES COUNT TOO" }, { "+84% DAMAGE UP CLOSE", "WITHIN 3 TILES", "DASHES COUNT TOO" } } },
	Keg = { name = "POWDER KEG", desc = "Enemies explode when you kill them", stats = { { "11% OF THEIR HEALTH", "AS BLAST DAMAGE" }, { "22% OF THEIR HEALTH", "AS BLAST DAMAGE" }, { "33% OF THEIR HEALTH", "AS BLAST DAMAGE" } } },
	Boots = { name = "SPIKED BOOTS", desc = "Dash straight through people", stats = { { "80 DASH DAMAGE", "GROWS EACH FLOOR", "+15% DASH RECHARGE" }, { "160 DASH DAMAGE", "GROWS EACH FLOOR", "+30% DASH RECHARGE" }, { "240 DASH DAMAGE", "GROWS EACH FLOOR", "+45% DASH RECHARGE" } } },
	Energy = { name = "ENERGY DRINK", desc = "Probably not safe to drink", stats = { { "+1 DASH", "+25% DASH RECHARGE", "+4% MOVE SPEED" }, { "+2 DASHES", "+50% DASH RECHARGE", "+8% MOVE SPEED" }, { "+3 DASHES", "+75% DASH RECHARGE", "+12% MOVE SPEED" } } },
	Spinner = { name = "FIDGET SPINNER", desc = "Your secondary comes back sooner and angrier", stats = { { "-25% SECONDARY COOLDOWN", "+25% SECONDARY DAMAGE" }, { "-44% SECONDARY COOLDOWN", "+50% SECONDARY DAMAGE" }, { "-58% SECONDARY COOLDOWN", "+75% SECONDARY DAMAGE" } } },
	Tags = { name = "DOG TAGS", desc = "Every kill charges your ability", stats = { { "-0.5S ABILITY COOLDOWN PER KILL", "+20% ABILITY DAMAGE" }, { "-1S ABILITY COOLDOWN PER KILL", "+40% ABILITY DAMAGE" }, { "-1.5S ABILITY COOLDOWN PER KILL", "+60% ABILITY DAMAGE" } } },
	Plate = { name = "RIOT PLATE", desc = "Strap a door to your chest", stats = { { "+35 MAX HEALTH", "-5% DAMAGE TAKEN" }, { "+70 MAX HEALTH", "-10% DAMAGE TAKEN" }, { "+105 MAX HEALTH", "-15% DAMAGE TAKEN" } } },
	Mag = { name = "DRUM MAG", desc = "Shoot longer, finish stronger", stats = { { "+40% AMMO OR HEAT LIMIT", "+18% DAMAGE IN THE LAST THIRD" }, { "+80% AMMO OR HEAT LIMIT", "+36% DAMAGE IN THE LAST THIRD" }, { "+120% AMMO OR HEAT LIMIT", "+54% DAMAGE IN THE LAST THIRD" } } },
	Fang = { name = "VAMPIRE FANG", desc = "Heal a little from every kill", stats = { { "+0.9 HEALTH PER KILL" }, { "+1.8 HEALTH PER KILL" }, { "+2.7 HEALTH PER KILL" } } },
	Coin = { name = "LUCKY COIN", desc = "Sometimes you hit way too hard", stats = { { "+8% CRIT CHANCE", "CRITS DEAL 2.5X" }, { "+16% CRIT CHANCE", "CRITS DEAL 2.5X" }, { "+24% CRIT CHANCE", "CRITS DEAL 2.5X" } } },
	Drone = { name = "SCRAP DRONE", desc = "A small friend that shoots", stats = { { "22 DAMAGE PER SHOT", "1.3 SHOTS PER SECOND", "GROWS EACH FLOOR" }, { "22 DAMAGE PER SHOT", "2.7 SHOTS PER SECOND", "GROWS EACH FLOOR" }, { "22 DAMAGE PER SHOT", "4 SHOTS PER SECOND", "GROWS EACH FLOOR" } } },
	Magnet = { name = "MAGNETIZED ROUNDS", desc = "Your bullets bend towards people", stats = { { "BENDS UP TO 10 DEGREES", "+5% BULLET DAMAGE" }, { "BENDS UP TO 17 DEGREES", "+10% BULLET DAMAGE" }, { "BENDS UP TO 24 DEGREES", "+15% BULLET DAMAGE" } } },
	Ball = { name = "SPIKE BALL", desc = "Circles you. Not picky about who it hits", stats = { { "1 BALL, 45 DAMAGE PER HIT", "KNOCKS ENEMIES BACK", "GROWS EACH FLOOR" }, { "2 BALLS, 45 DAMAGE PER HIT", "KNOCKS ENEMIES BACK", "GROWS EACH FLOOR" }, { "3 BALLS, 45 DAMAGE PER HIT", "KNOCKS ENEMIES BACK", "GROWS EACH FLOOR" } } },
	Skates = { name = "ICE SKATES", desc = "Very fast. Brakes sold separately", stats = { { "+22% MOVE SPEED", "+10% DAMAGE AT FULL SPEED", "!YOU SLIDE" }, { "+34% MOVE SPEED", "+20% DAMAGE AT FULL SPEED", "!YOU SLIDE" }, { "+46% MOVE SPEED", "+30% DAMAGE AT FULL SPEED", "!YOU SLIDE" } } },
}
