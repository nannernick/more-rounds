# MORE ROUNDS!

Pixel-art top-down roguelite shooter for Roblox, 1-4 players. Insert a character's coin, fight through a chapter's five floors, build a loadout, beat the boss, unlock the next chapter.

## Play it
**Quick way:** open `MoreRounds.rbxl` in Roblox Studio and press Play (F5).

**Developer way:** install [Rojo](https://rojo.space) and its Studio plugin, run `rojo serve`, then connect from the plugin. Rebuild the place file with `rojo build -o MoreRounds.rbxl`.

**Publishing**
1. The account that owns the game has to be **ID verified**, or the art does not load in a published game. Then turn on **Allow Mesh / Image APIs** (Studio: File > Game Settings > Security; newer versions call it Experience Settings). Without either, upload the `art/sheet*.png` images and list their ids in `src/client/Sheet.luau` instead.
2. Set max players per server to **4**.
3. Icon and thumbnails are in `promo/`. `python3 art/promo.py` redraws the icon and both banners from the current sprites. Roblox does not want guns aimed at anybody, crosshairs or hits in icons and thumbnails: `thumbnail1_calm.png` is the banner that follows that, `thumbnail1.png` the louder one.
   The trailer and the other pictures are filmed from the real game without Studio: `python3 promo/record.py /tmp/film`, then `python3 promo/trailer.py /tmp/film` and `python3 promo/stills.py /tmp/film` (needs lune, ffmpeg, numpy and Pillow). `trailer.mp4` is not in the repo, it is 40 MB.
4. Play it on roblox.com while it is still private before making it public.

**Updates publish themselves.** Every push to `main` that changes the game is tested, built and published by `.github/workflows/publish.yml`. It needs a repository secret called `ROBLOX_API_KEY`: a key from create.roblox.com for this game only, with `universe-places` write. The universe and place ids are in the workflow. Close the place in Studio first: Roblox answers "server is busy" while it is open, and the workflow retries for 20 minutes. Running servers keep the old version until they empty. To publish by hand, use Run workflow on the Actions tab.

Saves use DataStores, which only work once the game is published. To test them in Studio, also turn on **Enable Studio Access to API Services**. Without it everything works but resets each time.

For the content questionnaire: cartoon violence against monsters and robots, small unrealistic red splashes, and a casino-themed zone and boss that nobody can bet in. Skin crates are earned by playing and cannot be bought.

To test co-op, use Studio's Test tab with 2-4 players and a local server.

## Sound and music
Roblox only plays audio you have uploaded, so this is a one-time job:
1. Go to create.roblox.com > Creations > Development Items > Audio > Upload Asset.
2. Upload the 13 `.ogg` files from `audio/`.
3. Copy each asset id into `src/shared/AudioIds.luau`.

Upload from the same account or group that owns the game, or the sounds will not be allowed to play in it. Until then effects use Roblox's built-in sounds and there is no music.

`effects.ogg` and `effects2.ogg` hold every effect; if the second one has no id, older sounds stand in for the ones in it. Each song file holds a calm and a combat version of the same loop, which the game fades between. To add an effect or change a song, edit `audio/sfx2.py` or `audio/music.py` and run `cd audio && python3 build.py` (needs numpy and ffmpeg). It leaves files that already have an id alone. To change one of those, run `python3 build.py <name> --again`, upload the new file and replace its id.

## Controls
| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Move | WASD | Left stick | Left thumbstick |
| Aim / shoot | Mouse / hold left click | Right stick (R2 also fires) | Drag right side |
| Dash | Space or Shift | A or LT | DASH |
| Ability | Q | LB | Its icon |
| Secondary | E or right click | RB | Its icon |
| Reload | R | B | R |
| Interact | F | X | Gold button |
| Taunt | T | D-pad up | |
| Gun setup (read only during a run) | G, or click the gun | D-pad down | tap the gun |
| Pause | P or Tab | Y | II |

Point at anything you carry (hold on touch) to read what it does.

**Training:** a floor of four small rooms, about 2 minutes, that teaches one thing at a time by having you do it. It is offered the first time someone new presses play and always sits on the main menu. You cannot die in it for good. Finishing it pays 5 tickets, once; nothing else in there gives XP or parts. Everyone in training is on a floor of their own, so a run on the same server goes on undisturbed.

Playing alone, pausing freezes the game. In co-op the menu opens but the fight goes on.

**Timed reload:** press R to reload, then R again while the marker is in the gold window. It finishes instantly and that magazine does 30% more damage. Miss and it jams until the normal reload ends.

**Things that work together:** Drum Mag rewards the last third of a magazine, or a gun close to overheating. Tetanus counts as fully hot during Lockdown. Drill Bits add damage for every enemy a bullet already went through. Tuning Fork spreads fire and chill. Brass Knuckles count for dashes and Shotgun Blast.

## Characters
| Coin | Gun | Ability | Core parts |
|---|---|---|---|
| **Cinder** | Scorcher, burn shotgun | Flame Ring | Dragon Throat, Phoenix Heart, Falling Star |
| **Volt** | Arc Rifle, chains every 4th hit | Overcharge | Rail Spine, Tesla Heart, Blink Drive |
| **Mortician** | Cold Slab, piercing and freezing | Last Rites | Avalanche, Open Casket, Dead Winter |
| **Tetanus** | Big Regret, minigun that overheats | Lockdown (turns into a turret until it runs out or the room is cleared) | Second Regret, Meltdown, Red Hot Rounds |
| **Nocturne** | Dead Ringers, twin revolvers | Last Call, drains everyone nearby | Open Vein, Bat Colony, High Noon |
| **Ronin** | Last Warning, a sword | Last Step, crosses the room and cuts everyone on the way | Half Moon, Oni Mask, Mirror Edge |

Cinder, Volt and Mortician are there from the start. The other three have to be found. Until then their coin is a dark silhouette with a clue:

- **Tetanus, restore his power:** he sits in the first room of a Foundry floor with a flat battery, from floor 2. A Car Battery lies in another room of that floor once you clear it. It takes your secondary slot until you hook it up
- **Ronin, earn his respect:** he watches one fight per floor in the Sewer, floors 3 and 4. Clear that room without being hit. Get hit and he leaves until the next one
- **Nocturne, best him in a duel:** he stands in the first room of a Desert floor, from floor 2. Press F to fight him. Losing ends the run

In co-op everyone in the run gets Tetanus and Nocturne, but only players who were not hit get Ronin. Where, from which floor and the clue are in `unlock` in `Cores.luau`, what they do is in `Guests.luau`. Found characters are saved in `cores`.

**Ronin** has no ammo. Hits, kills and cut bullets fill a rage bar that makes him faster, and it drains when he stops. When it is full the super starts by itself: faster, longer cuts that fly off the blade and heal him. Every third cut is a heavy one, and his cuts destroy enemy bullets.

**Nocturne** pays half a health point per shot and that shot does 60% more damage. Below 30% health she stops paying and hits normally. Kills and Last Call give health back. Shooting in a cleared room is free.

## Zones
| Chapter | Zone | Boss | New enemies |
|---|---|---|---|
| 1 | The Foundry | The Grinder | Scuttler, Gunner, Volatile, Rammer |
| 2 | Toxic Sewer | The Rat King | Sludge (splits in two), Sewer Rat (lobs over cover) |
| 3 | Buried Temple (desert) | Old Swallower, a sand worm | Scarab (rushes), Prickler (five needles), Stinger (three globs in a row) |
| 4 | Cold Storage | Motherboard | Freezer (breathes a cone that slows you) |
| 5 | Haunted Casino | Lady Luck | Dealer (deals three cards), Bad Roll (charges three times) |
| 6 | The Strip | The Warden | Boombox (speeds up everyone near it) |
| 7 | Overgrown Greenhouse | Mother Thorn | Flytrap (rooted, thorns through the floor), Hornet |
| 8 | Space Station | The Stowaway | Drifter (blinks next to you), Watcher (beam) |

Each zone has its own floor hazard: steam vents, slime or quicksand that slows, frost vents that chill, or lasers. They hurt or slow enemies too.

## A run
- Picking up a secondary drops your old one on the floor.
- Enemies drop scrap piles that slide towards you when you are close; the whole team gets the scrap. Spend it in the shop (prices 6-15).
- A run is one chapter: 5 floors in one zone. Floors 1-4 end with a random smaller boss, floor 5 with the zone's own.
- Beating a chapter ends the run and unlocks starting from the next one. Past the last zone they repeat, harder.
- Every run starts with nothing, whatever the chapter. Joining a team halfway gives an item choice for each floor they already did.
- Each floor is a random map with combat rooms (two or three waves each, up to four in a Swarm), one item room, one shop and one boss.
- One room per floor has a twist, marked on its door and the map: Swarm, Bounty, Volatile or Blackout. Clearing it pays 6 extra scrap.
- Red barrels blow up when shot. Pits stop feet, not bullets.
- Pause and click a cleared room on the map to teleport there. In co-op the team gets 4 seconds first, same as at a door.
- There are 19 items and 9 secondaries. Hold 5 items and 1 secondary. Finding an item you already hold levels it up, to level 3. Swapping one out gives the new one a level less than what you dropped. With everything maxed you are offered stacking overclocks.
- The item room's chest and the first boss each offer a pick of 3 items. Later bosses upgrade an item.
- Bosses on the way drop a gun part 45% of the time, the last boss of a chapter always does. Parts are yours forever.

## Nightmare, tickets and skins
- **Nightmare** unlocks for each chapter you beat: more and tougher enemies, faster bosses, better part odds, double tickets, and a skin crate for finishing it.
- **Tickets** are scarce: 1 per boss, 8 plus 3 for every chapter after the first for beating a chapter, 2 per character level. They buy skins (150, 450 or 1400).
- **Crates** hold 10-30 tickets 86.5% of the time, a common skin 11%, a rare 2%, a legendary 0.5%.
- Click your character on the main screen for skins and crates. Skins are recolors defined in `Skins.luau`, so a new one takes one line.
- **Selling a skin for Robux:** create a game pass, then add `SkinId = passId` to `robux` in `Skins.luau`. It then sells for Robux instead of tickets. Keep crates and tickets earn-only: selling random items, or a currency that buys them, falls under Roblox's paid random item rules.

## Gun parts
On the main screen, click the gun to edit it. Each character's gun has four slots:

| Slot | Opens at level | What goes in |
|---|---|---|
| Barrel | 2 | Damage, fire rate, pierce, range, damage up close or to bosses |
| Core | 5 | The character's own 3 parts. They change how you play and how you and your gun look |
| Mag | 9 | Ammo, reload, crits, healing, scrap |
| Grip | 14 | Health, speed, dash, ability and secondary recharge |

- Parts are small bonuses; most of your power comes from the run. There are 30 ordinary ones, 10 for each of barrel, mag and grip.
- **Rarities:** common 74%, rare 21%, epic 4.2%, legendary 0.8%. Later floors, chapters and higher levels improve the odds a little. Core parts are always epic or better.
- **Nothing goes on by itself.** A part you never had is offered: what you have now next to the new one, what changes, and two buttons. It is yours either way. Offers wait until the fight is over, and can come up on the results screen.
- The gun setup marks parts you have not looked at yet with a "!".
- Core parts come from the last boss of a chapter (12%, double on Nightmare), and one comes with the core slot at level 5.
- You keep the best copy of each part. Once a drop would be no improvement, you get XP instead.

**Levels.** Beating floors gives XP to the character you play. Going from a level to the next takes 300 + 70 x level XP. Every level pays 2 tickets, every fifth one that opens no slot also a rare or better part. A new slot is a big moment with a screen of its own, and brings a first part if you own none that fits. The main menu and the gun setup show the way to the next one.

- **OP** is a fifth rarity that exists in the data but never drops. `Sim:givePart(player, id, 5)` hands one out, which is where a game pass would plug in.

To try every part and character in Studio, set `TestParts = true` in `Tuning.luau`. It only works in Studio and nothing is saved while it is on.

## Collection
On the main menu and the pause menu: every enemy, boss, item, secondary and gun part you have come across, and how much of it that is. Whatever you have not is a black shape and "???", on this page and everywhere else.

- An enemy or boss counts once you are in the room with it. An item counts when it is on a card in front of you, a secondary when you stand next to it, a gun part when you own it.
- It belongs to your account, not to a character. New ones are saved in `seen` (a set of ids); gun parts are simply the ones you own. The tutorial does not count (`sim.training`).
- What it says about enemies is in `Enemies.luau`: `desc`, `attack` and `tip`. The rest is the same text as on their cards. New enemies, items and parts show up by themselves, enemies once a zone spawns them.
- Any screen that shows gear asks `Game.known(id)` first.

## Where things are
```
art/            Python scripts that draw every sprite. Run `python3 art/build.py` after editing (needs Pillow).
promo/          Icon and thumbnails for the store page.
audio/          Python scripts that write every sound and song, and the finished .ogg files.
src/shared/     Game data. Most balance changes and new content happen here.
  Tuning, Cores (characters), Items, Secondaries, Enemies (and bosses), Rooms, Run (floors, spawns, shop), Parts (gun parts, rarities, drop odds), Progress (XP and saved gear), Zones (chapters), Skins, Options (settings), Geo (math),
  AudioIds (your uploaded audio), Sounds (generated)
src/server/
  Main.server   Remotes, characters, movement checks
  Sim           Floors, rooms, doors, run flow
  Players       Stats, items, gun parts, reload, health, shop
  Combat        Shots, elements, abilities, item effects
  Enemies       Pathfinding, AI, enemy bullets, bosses
  Save          Saved settings and progress
  Training      The training floor: its rooms and steps
  Guests        Characters waiting to be found, and how you win them over
  Arena         Invisible walls
src/client/
  Main.client   Frame loop, aiming, server events
  Draw, Sheet   Sprite renderer and art loading      Art, ArtSheet*   Generated, do not edit
  World, Bullets, Fx, View                           Everything in the room
  Decor         How rooms look: floor, walls, doors, cover, pits, decoration
  Skates        Sliding with Ice Skates
  Gun, GunArt   Ammo, reload, heat and swing prediction; drawing guns with their parts
  Melee         The sword, its cuts, the super, Last Step and the boxing gloves
  Music, Sfx    Song choice and mixing, sound effects
  Tip           Description cards
  Book          The collection
  Input, Game, Settings, Clock (game time, stops while paused; enemies have their own, which a Modified Watch stops)
  Lessons       What the training floor and the first floor say on screen
  Hud, Menu     HUD, arcade menu, item cards, part offers, shop, results, pause, settings, gun parts, skins
```

The client shows shots instantly and reports hits. The server checks ammo, heat, fire rate, timing, range, direction and walls, and calculates all damage.

## Common changes
- **Difficulty:** `Run.luau`. `CountBase` and `HpPerFloor` within a chapter, `HpPerChapter` between them, and `Nightmare`
- **New chapter:** add a zone to `Zones.luau`, its look to `art/zones.py` and `STYLE` in `Decor.luau`, its song to `audio/music.py` and its boss to `Bosses` in `Run.luau`
- **Gun feel:** `Cores.luau`. Reload window: `PerfectFrom` and `PerfectTo` in `Tuning.luau`
- **Part strength and drop odds:** `Parts.luau`
- **New enemy:** a function in `art/creatures.py` and a line in `Enemies.luau` with its `desc`, `attack` and `tip`. `python3 art/creatures.py 3 Name` previews every pose. Add it to a zone in `Zones.luau` with a role
- **Training:** steps and their conditions are in `src/server/Training.luau`, the words for each in `src/client/Lessons.luau`
- **What rooms are made of:** `Mixes` and `ModMixes` in `Run.luau`; `cost` and `most` of each enemy in `Enemies.luau`
- **New room:** add boxes to `Rooms.luau` (edges on multiples of 4). Add "wall" for part of the building or "pit" for a hole

## Tests
Needs [Lune](https://github.com/lune-org/lune).
```
lune run tests/rules.luau          # cheating is rejected; reload, heat, items, parts and drop odds work
lune run tests/save.luau           # nothing is lost or counted twice when saving fails
lune run tests/run.luau 30         # bots play full runs and print win rates
lune run tests/run.luau 12 7       # every character in one chapter
lune run tests/run.luau 10 hunt    # bots go after the characters that have to be found
lune run tests/audit.luau 7 5      # damage of every item, part, secondary and ability in chapter 7, floor 5. Run it after changing numbers
lune run tests/integration.luau    # real client + server scripts through 12 shortened runs covering every chapter (about 6 minutes), saves frames
lune run tests/integration.luau Fire 3   # one character in one chapter, 20 seconds
GEAR=Ball,Skates,Watch lune run tests/integration.luau Fire 1   # the same, with these items and secondaries handed to you
HUNT=1 lune run tests/integration.luau Fire 1   # nobody found yet, and the player finds whoever is in chapter 1, 2 or 3
lune run tests/integration.luau Fire train   # only the training floor, with keyboard, gamepad and touch
python3 tests/shots.py shots       # turns those frames into PNG screenshots
```
