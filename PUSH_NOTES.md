# Push notes

**Commit message**
```
Rework into MORE ROUNDS!: pixel art, floors, items, reload, new character, bosses, endless
```

**Description**
```
- Full pixel-art look: characters, guns, enemies, bosses, tiles, effects, UI and font
- Arcade cabinet menu with a coin for each character
- New character Tetanus: minigun that overheats
- Timed reload on every other gun, animated gun panel with ammo or heat
- Floors with connected rooms, item room, shop and boss; one wave per room
- 16 shared items with 3 levels, 3 uniques per character (replaces upgrades)
- Bosses: The Warden, The Grinder, Motherboard
- Endless mode
- Enemy pathfinding around cover
- Tests updated, plus screenshots rendered from real game frames

Not included yet: saves, permanent upgrades, Robux purchases, final sound.
```

**If you already pushed the first version**, copy these files over your repo folder (delete the old `src` and `tests` first), then:
```
git add -A
git commit -m "Rework into MORE ROUNDS!: pixel art, floors, items, reload, new character, bosses, endless"
git push
```

**If the repo is still empty**, run this inside the unzipped folder (use your own URL):
```
git init -b main
git add .
git commit -m "Add MORE ROUNDS!"
git remote add origin https://github.com/YOUR_NAME/more-rounds.git
git push -u origin main
```
