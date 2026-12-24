# MORE ROUNDS!

Pixel-art top-down roguelite shooter for Roblox, 1-4 players. Insert a character's coin, clear floors of rooms, build a loadout, beat three bosses, or see how deep endless goes.

## Play it
**Quick way:** open `MoreRounds.rbxl` in Roblox Studio and press Play (F5).

**Developer way:** install [Rojo](https://rojo.space) and its Studio plugin, run `rojo serve`, then connect from the plugin. Rebuild the place file with `rojo build -o MoreRounds.rbxl`.

**Before publishing**
- Turn on **Allow Mesh / Image APIs** (Studio: Experience Settings > Security). The art is built from code, and without this setting published games show an error screen instead. To avoid the setting, upload the four `art/sheet*.png` images and list their ids in `src/client/Sheet.luau`.
- Set max players per server to **4**.
- Saves use DataStores, which only work once the game is published. To test them in Studio, also turn on **Enable Studio Access to API Services**. Without it everything works but resets each time.

To test co-op, use Studio's Test tab with 2-4 players and a local server.

## Controls
| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Move | WASD | Left stick | Left thumbstick |
| Aim / shoot | Mouse / hold left click | Right stick (R2 also fires) | Drag right side |
| Dash | Space or Shift | A or LT | DASH |
| Ability | Q | LB | Q |
| Secondary | E or right click | RB | E |
| Reload | R | B | R |
| Interact | F | X | GRAB |
| Pause | P or Tab | Y | II |

Playing alone, pausing freezes the game. In co-op the menu opens but the fight goes on.

**Timed reload:** press R to reload, then R again while the marker is in the gold window. It finishes instantly and that magazine does 30% more damage. Miss and it jams until the normal reload ends.

## Characters
| Coin | Gun | Ability | Core parts |
|---|---|---|---|
| **Cinder** | Scorcher, burn shotgun | Flame Ring | Dragon Throat, Phoenix Heart, Falling Star |
| **Volt** | Arc Rifle, chains every 4th hit | Overcharge | Rail Spine, Tesla Heart, Blink Drive |
| **Mortician** | Cold Slab, piercing and freezing | Last Rites | Avalanche, Open Casket, Dead Winter |
| **Tetanus** | Big Regret, minigun that overheats | Lockdown (turns into a turret until it runs out or the room is cleared) | Second Regret, Meltdown, Red Hot Rounds |

## A run
- Enemies drop scrap piles. Walk over them; the whole team gets the scrap. Spend it in the shop (prices 6-15).
- Each floor is a random map with combat rooms (one wave each), one item room, one shop and one boss.
- Hold 5 items. Finding an item you already hold levels it up, to level 3.
- The item room's chest and the first boss each offer a pick of 3 items. Later bosses upgrade an item.
- Every boss also drops a gun part, which is yours forever. The last boss of a normal run drops 2.
- Normal runs end after 3 floors. Endless keeps going and gets harder.

## Gun parts
On the main screen, click the gun to edit it. Each character's gun has four slots:

| Slot | Opens at level | What goes in |
|---|---|---|
| Core | 0 | The character's own 3 parts. They change how you play and how you and your gun look |
| Barrel | 0 | Damage, fire rate, pierce, close range damage |
| Mag | 2 | Ammo, reload, crits, healing |
| Grip | 4 | Health, speed, ability and secondary recharge |

- **Rarities:** common 50%, rare 30%, epic 15%, legendary 5%. Later floors and higher levels improve the odds. Core parts are always epic or better.
- You keep the best copy of each part. Drops are always new or better; once nothing would be, you get XP instead.
- A character's first drop is always a core part. If the slot is free, the part snaps on mid-run.
- Beating floors gives XP. Levels unlock slots and add luck.
- **OP** is a fifth rarity that exists in the data but never drops. `Sim:givePart(player, id, 5)` hands one out, which is where a game pass would plug in.

To try every part in Studio, set `TestParts = true` in `Tuning.luau`. It only works in Studio and nothing is saved while it is on.

## Where things are
```
art/            Python scripts that draw every sprite. Run `python3 art/build.py` after editing (needs Pillow).
src/shared/     Game data. Most balance changes and new content happen here.
  Tuning, Cores (characters), Items, Secondaries, Enemies (and bosses), Rooms, Run (floors, spawns, shop), Parts (gun parts, rarities, drop odds), Progress (XP and saved gear), Options (settings), Geo (math)
src/server/
  Main.server   Remotes, characters, movement checks
  Sim           Floors, rooms, doors, run flow
  Players       Stats, items, gun parts, reload, health, shop
  Combat        Shots, elements, abilities, item effects
  Enemies       Pathfinding, AI, enemy bullets, bosses
  Save          Saved settings and progress
  Arena         Invisible walls
src/client/
  Main.client   Frame loop, aiming, server events
  Draw, Sheet   Sprite renderer and art loading      Art   Generated, do not edit
  World, Bullets, Fx, View                           Everything in the room
  Gun           Ammo, reload and heat prediction
  Hud, Menu     HUD, arcade menu, item cards, shop, results, pause, settings, gun parts
  Input, Sfx, Game, Settings, Clock (game time, stops while paused)
```

The client shows shots instantly and reports hits. The server checks ammo, heat, fire rate, timing, range, direction and walls, and calculates all damage.

## Common changes
- **Difficulty:** `CountBase`, `ClearHeal`, `BossHpPerFloor` in `Run.luau`
- **Gun feel:** `Cores.luau`. Reload window: `PerfectFrom` and `PerfectTo` in `Tuning.luau`
- **Part strength and drop odds:** `Parts.luau`
- **New room:** add boxes to `Rooms.luau` (edges on multiples of 4)
- **Sounds:** `client/Sfx.luau` uses built-in placeholder sounds

## Tests
Needs [Lune](https://github.com/lune-org/lune).
```
lune run tests/rules.luau          # cheating is rejected; reload, heat, items, parts and drop odds work
lune run tests/run.luau 30         # bots play full runs and print win rates
lune run tests/integration.luau    # real client + server scripts through 5 runs, saves frames
python3 tests/shots.py shots       # turns those frames into PNG screenshots
```
