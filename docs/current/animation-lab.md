---
status: current
checked: 2026-10-30
---
# Animation lab

A bare stage for comparing animation packs on our own bodies: any rigged model we have, any clip of any pack, what it
wields, an opponent, and a scripted demo battle. No map, MMapper or profile. It is not the demo studio: `./demo.sh`
stays the place to see mobs walk in and out of rooms at game size. Task: FEAT.90.

## Start it

```bash
./animlab.sh
```

It opens a window (ask first when that is someone else's screen). Arguments choose what it opens with, e.g.
`./animlab.sh --model=Orc_Warrior_Meshy --opponent=Man_Warrior_Male_Fists_Meshy --pack=kevin_melee --weapon="engraved broadsword" --fight`;
`tools/animation_lab.gd`'s header lists them, and how to take off-screen pictures under xvfb (`--capture=DIR`).

## Using it

- **Editing**: the top list chooses which figure the panel sets, A or B (the opponent). "Show the opponent" stands B
  facing A.
- **Model**: every rigged body under `assets/creatures` (not the `low` texture copies) and the Mesh2Motion
  animals (the stock Quaternius bodies and the Pirate Kit characters were deleted by FEAT.399). Filter by use in the game (the creature catalogue's pools, notables, races, mob pins in
  `data/mobs/mobs.json`, as the demo studio gathers them), by source (meshy, tripo, quaternius, ...), by rig (humanoid,
  with fingers, own rig) and by name or use ("orc", "player elf", "named gandalf"). Each row says where the game uses
  the body. Height: the game's for that body, else 1.8 m for a humanoid.
- **Wields**: a weapon by its MUME name (the kinds' examples in `src/runtime/data/weapon_kinds.gd`), "In both hands", and a
  shield, hung by `WeaponProps.attach()` as in the game.
- **Animation**: the packs that fit the body; its clips with their length, "fingers" where the fingers move and "loop"
  where the clip loops. A click plays it on the figure being edited; Loop decides whether it repeats. Speed scales
  both figures and the battle (combat in MUME is quick).
- **Demo battle**: Fight closes the two in and plays a fixed exchange: engage, a hit, a parry, a miss and a dodge, a
  bash, a spell cast, the one struck incapacitated, a death. Each beat's clip is the figure's pack's (by name: what
  it wields picks the one-handed, two-handed or unarmed take), else the game library's; the log names every clip.
  Reset stands them apart again, to try other bodies, packs or weapons.
- **Camera**: drag with the left or right button to turn, the wheel to come closer, the middle button to pan.

## The packs

`data/animation_packs.json` lists them. The game's own library (UAL1 and UAL2 Pro, the baked KayKit clips, the
grips and held poses) is shown whole and by source. The others are baked once by `tools/bake_animation_packs.gd`:

| Pack | Clips | Rig | Notes |
|---|---|---|---|
| Mesh2Motion human base, addon, mocap | 87, 75, 16 | the library's own, with fingers | CC0 |
| Kevin Iglesias Melee, Archer, Soldier, Throwing, Crafting, Spellcasting, Basic Motions, Dwarf Melee | 94, 136, 128, 103, 62, 90, 118, 96 | 56-bone "B-" rig with fingers (`RetargetedBody.KEVIN_BONES`) | male `M`, female `F`; `Pose ...` are hand poses that key only the hands; no redistribution of the files |
| Mesh2Motion fox, horse, spider, snake, shark, dragon, bird, kaiju | 14, 14, 10, 8, 7, 5, 5, 10 | their own | only on their own body (or a body with the same bones) |
| KayKit Character Animations 1.1 (all eight Rig_Medium files; the game uses only the bow and the 28 Adventurers clips) | 131 | KayKit's (`KAYKIT_BONES`) | CC0; baked from the repository's own files (`"source": "res://..."`) |
| Mixamo | none yet | Mixamo's (`MIXAMO_BONES`) | the slot for clips fetched by hand |

A humanoid pack is carried onto the animation library's rig the way KayKit's clips are (`RetargetedBody.bake_rig_clip()`:
each mapped bone's turn from its T-pose rest, in model space), so any humanoid body the retarget knows plays it, its
fingers too where the body has finger bones. A Meshy body has none (24 bones); a Tripo rig v3.0 body has them
(FEAT.89's `Man_Fingers_Tripo`, `Elf_Fingers_Tripo`, listed where installed), and so do Quaternius's Bestiary bodies.

### Adding clips

1. Put the source under `keep/animation-packs/` beside the checkouts (Mixamo: FBX files in `keep/animation-packs/mixamo/`,
   "Without Skin" is enough; any T-pose rig the pack's `rig` names).
2. Bake: `./run.sh --headless --script tools/bake_animation_packs.gd -- --only=mixamo` (`--from=DIR` for another
   folder; an animal set's body then needs `./run.sh --headless --import`).
3. `tools/store.sh push --only=animations`, then commit `data/store.json` (and the pack's row and provenance) on
   your branch.

Check: `./run.sh --headless --script tests/animation_lab_smoke.gd`.
