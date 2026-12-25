# Push notes

**Latest: ready to publish**

- Cinder no longer has a lit match in his mouth, Nocturne drinks from a juice box instead of a glass, and the skin Absinthe is now called Nightshade. Roblox does not allow anything that looks like tobacco or alcohol
- Icon and three thumbnails in `promo/`. The first one shows the Motherboard fight on a dark blue wall, with Ronin and Nocturne in it
- Publishing steps in the README
- Pushes to `main` now publish to Roblox by themselves, once the `ROBLOX_API_KEY` secret is set

**Characters to find**

- Tetanus, Ronin and Nocturne are locked at the start. Their coins are dark silhouettes with a clue. Cinder, Volt and Mortician are open
- Tetanus: find a Car Battery on his Foundry floor and hook it up to him
- Ronin: clear the Sewer room he is watching without getting hit
- Nocturne: beat him in a duel in the Desert. Losing ends the run
- New screen when somebody joins you
- Skin crates and the skin and gun pages leave out characters you have not found
- **Everyone starts with those three locked, old saves included.** XP, parts and skins for them are kept and come back when you find them
- Desert song and second effects file connected. No uploads needed

**Ronin, a harder game, the collection and a polish pass**

New
- New character: Ronin, a samurai with a sword and no ammo. Hits and kills fill a rage bar that makes him faster. When it is full his super starts by itself. He can cut bullets out of the air. 3 core parts and 4 skins
- Training floor: 2 minutes, offered the first time you press play, then always on the main menu
- Collection, on the main menu and pause menu: every enemy, boss, item, secondary and part. Anything you have not found is a black shape with no name, stats or description
- 5 secondaries: Electric Guitar, Boxing Gloves, Modified Watch, Returning Saw and Proximity Mines. There are 9 now
- 3 items: Ice Skates, Spike Ball and Magnetized Bullets. There are 19 now
- 30 ordinary gun parts instead of 12, plus 3 core parts per character

Balance
- Gun parts give a few percent instead of large bonuses, drop less often, and are mostly common. Core parts and items carry a run
- A part you never had is offered with a before and after. Nothing swaps by itself
- Levels cost much more. Slots open at level 2, 5, 9 and 14, each with its own screen and a part. **You keep your XP, so slots you had open can be locked again**
- No free items for starting at a later chapter. Later chapters are scaled for that
- Enemies hit harder, act faster and have new attack patterns. Big bosses have more health
- Tickets and skin crates are much rarer
- Tetanus: weaker Lockdown on a longer cooldown. Venting is a lot faster than waiting out an overheat
- Cinder: larger Flame Ring
- Gun items weaker. Utility items and secondaries stronger

Polish
- Guns, enemies, bosses, characters, rooms, HUD, menus, hit effects and sound all got their own pass
- Less work per frame for the renderer

Fixed
- Answering an item or part offer after the training floor could leave a black screen
- Teleporting right after a boss did nothing. It now waits for the parts to finish dropping
- Joining a second server quickly could load an old gun setup

**Desert, better maps, better fights**

New
- Chapter 3 is now a desert: the Buried Temple, with 3 new enemies, quicksand, its own song and a sand worm boss that dives under the floor and comes up beneath you. **Cold Storage and everything after it moved up one chapter**
- Every enemy and boss redrawn or reworked with real walk cycles, a wind-up and a strike. Mother Thorn has actual petals
- Lady Luck's reels spin and stop on what she rolls. The outer two spin back to eyes, the middle one keeps the number
- Rooms that are not rectangles, pits you can shoot over, exploding barrels, a hazard for each zone, and one room per floor with a twist
- Click a cleared room on the pause map to teleport to it
- New scrap: piles of gears, bolts, springs, plates and circuit boards that slide towards you
- Descriptions for secondaries, gun parts, items and abilities: on pickup, on the floor, and when you point at them
- See your gun setup during a run (G). It cannot be changed there
- A new secondary drops the old one on the floor
- First-run tips

Changed
- Combat rooms come in two waves. Elites have traits: Bomber, Splitter, Shielded
- Bosses rear back before they shoot
- Abilities and secondaries grow with the floor, so they stay useful
- Sawn Barrel and Hair Trigger are worth taking, overheating is worth avoiding, late items can still pay off
- You walk faster in cleared rooms. Doors wait 4 seconds for the team
- Levels past 4 pay tickets and parts

Fixed
- Progress could be lost when leaving right after a run or when a save failed to load
- Rejoining gave a free revive, a run nobody was in kept going, and Robux-only skins could be bought with tickets
- Large enemies could get stuck behind cover

**Audio connected**
- All 11 uploaded sound files are linked, so effects and music now play

**Nocturne and four new zones (update 3 of 3)**
- New character: Nocturne, a vampire gunslinger whose shots cost health and hit harder for it. Own run, winged dash, fidget, taunt, 3 core parts and 4 skins
- New zones: Toxic Sewer, Haunted Casino, Overgrown Greenhouse, Space Station. The game now has 7 chapters before they repeat
- 4 new bosses: The Rat King, Lady Luck, Mother Thorn, The Stowaway. All 7 bosses can also show up as the smaller bosses on floors 1-4
- 8 new enemies
- Every older enemy and boss redrawn at twice the detail to match the players
- 4 new songs. **Needs 4 more uploads**, 11 in total
- **Chapter order changed.** Sewer is now chapter 2, so Cold Storage moved to 3 and The Strip to 5. Your unlocked chapter number carries over
- Fixed: an enemy standing exactly on top of you could break its own position

**Chapters, nightmare and skins (update 2 of 3)**
- Runs are now chapters of 5 floors in one zone. Beating one unlocks starting from the next, with up to 8 item picks to catch up. This replaces normal and endless
- Difficulty retuned: steadier within a chapter, much gentler between chapters
- Nightmare mode for every chapter you have beaten
- Tickets, skin crates and 16 skins (4 per character), some with an aura. Click your character to open the page
- Game pass hook for selling skins, off until pass ids are added

**Sound, music and character polish (update 1 of 3)**
- 71 new sound effects: soft guns, crunchy hits and kills, its own sound for each rarity, chest, boss and menu action
- 6 songs, each with a calm and a combat mix the game fades between. Music muffles when paused, down or nearly dead, and dips for big moments
- Music volume setting
- **Needs 7 uploads to hear them**, see Sound and music in the README
- Players redrawn with twice the detail and bolder shapes, each with their own run, dash, bored fidget and taunt (T)
- Guns in your hands are now the detailed ones, parts included, and show reloads
- Enemies climb out of the floor, waddle, pull back and lunge when attacking, and tumble away when killed
- Bosses breathe, lean into attacks, glow before they swing, and smoke and burn as they take damage

**Gun parts**
- Uniques are now permanent core parts. They drop from bosses and slot into each character's gun, along with 12 new barrels, mags and grips
- Four rarities (common to legendary), with a reserved OP tier that never drops yet
- Click the gun on the main screen to edit it. This replaces the upgrade points; XP levels now unlock slots and improve luck
- Boss drops land in a beam of their rarity color, then fly to you. Doors wait 5 seconds so nobody misses one
- Slotted parts show on the gun, and core parts change the character on the main screen too
- Starting a run flips the coin into the slot
- Bosses' helpers no longer drop scrap, and later floors drop less per kill (about 20, 30, 45 scrap per floor)
- **Upgrade points from the previous version are gone.** XP carries over

**Pause, progress and effects**
- Pause menu and settings page (sound, shake, flashes, effects, damage numbers, ammo bar, crosshair size), open from the main screen or mid-run
- Main screen: the selected character's coin spins in front of the machine, with arrows to cycle. The character and gun stand on either side
- XP from beating floors, saved between sessions
- Item cards: one plain line, then the stat changes in green or red. All items have new large art and their own color
- Uniques change how the character and gun look, in the room and in the corner
- Burn stacks, freeze build-up and freeze time shown above enemies
- Enemies drop scrap piles you walk over; shop prices are now 6-15
- New ability animations, lighting, bullet trails, scorch marks, boss intro and boss death

**Art pass 2**
- Coins redesigned as struck metal quarters, each tinted for its character
- Thick black outlines on players, enemies, bosses and guns
- Guns redrawn with animated cores: furnace window, sparking battery, ice block, heat gauge
- Slotted flamethrower barrel for Cinder; new silhouettes for Volt and Mortician
- Tetanus is smaller; Lockdown turns him into a turret and ends when the room is cleared
- Smaller plain crosshair with an ammo, reload and heat bar under it
- Timed reload window is wider (18% to 26%) and its bar is taller
- Chest opening animation for items and uniques (click to skip)

**First version**
- 4 characters, 16 items, 12 uniques, 3 bosses, normal and endless runs
- Arcade menu, timed reload, overheating minigun, floors with connected rooms

Not included yet: Robux purchases.
