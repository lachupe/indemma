---
status: current
checked: 2026-10-30
---
# Animation library

What a figure plays for each thing MUME tells: by category, armed or unarmed, weapon style and phase, with
stable random variety across all our clip libraries. Data, not wired yet: the game still plays
`EntityView.ACTION_CLIPS` / `POSE_CLIPS` (src/runtime/bodies/entity_view.gd). Tasks: FEAT.98 (this library), FEAT.99
(wiring it in), FEAT.100 (the MUME data it lacks), FEAT.101 (where missing clips could come from; parked).

| File | What | Made by |
|---|---|---|
| `data/animations/inventory.json` | every clip we have: pack, length, loop, fingers, root motion, M/F take, armed/unarmed and weapon style, rig, notes, copies folded | `tools/animation_inventory.gd` (Godot, on the desktop) then `tools/animation_inventory.py` |
| `data/animations/skeletons.json` | which clips play on which skeleton: every body by rig family (Meshy, Tripo unreal/Mixamo, Quaternius modular, UAL) with the packs that play on it and the bodies whose fingers move; animals and beasts with their own packs | `tools/animation_inventory.py` |
| `data/animations/library.json` | the categories and their pools (by hand) | hand |
| `data/animations/coverage.json` | per pool: clips for players and mobs, playing time in seconds, fingers; the gap list | `tools/animation_library.py` |

Regenerate:

```bash
./run.sh --headless --script tools/animation_inventory.gd -- --out=$TMPDIR/clips.jsonl --extra=<keep>/tripo,<keep>/meshy
tools/animation_inventory.py $TMPDIR/clips.jsonl
tools/animation_library.py          # --check only validates the ids
```

## Skeletons

Every humanoid pack plays on every humanoid body through the retarget; fingers move only where the body has finger
bones. From `skeletons.json` (2026-10-23, the store's creatures): Meshy rig 143 bodies (fingers: only
Man_Warrior_Male_Fists_Meshy), Quaternius modular people 6 (fingers), Tripo Mixamo-named 2 (Durin's Bane, Ranger;
no fingers), Tripo rig v3 unreal 1 (Noldo_Warden_Tripo, fingers), UAL rig 1 (Puglin, fingers). 54 animals and
beasts play only their own clips.

Face and beard (FIX.917, `HeadTies`, fact `figure.skin_ties`): Tripo's and Meshy's auto-rigs skin the chin, mouth and
beard partly (about 0.6 on the dwarves) to the neck, chest and collarbones, so a clip that turns the head left the mouth
and beard behind under a turned face. As a body is built for the retarget, its skin in front of the neck above the neck
joint becomes the head's, fading back to the rig's own weights at the shoulders' line; measured per body from its own
joints (Head, the joint it stands on, the upper arms) and the skin the head already holds. Once per mesh, in the game
(about 10 ms for a dwarf); the model files are not changed. For a body `RigPool` makes ready, a worker reads the model's
file and ties the skin (`HeadTies.Job`), and the main thread only sets the finished surfaces (PERF.205); a body built
directly does both at once. `tests/head_ties_smoke.gd` holds it over two bodies of each kind of rig, and at night
(`@full`) over every installed body.

## What we have (2026-10-24)

1701 clips, 1208 on the humanoid library rig (892 distinct after folding Kevin's repeated idles/walks and
Mesh2Motion's copy of UAL), 493 on their own animal rigs. The base library is the paid UAL Pro tier since
2026-10-24 (UAL1.glb 119 clips, UAL2.glb 133; every Standard clip name is kept; Pro has no root-motion copies).
Folded away: the Quaternius people's shared set (120), the
Quaternius people's shared set (120), Tripo/Meshy rigging drafts in keep/ (152), source GLBs beside their bakes.

| Library | Clips | Fingers | Strengths | Limits |
|---|---|---|---|---|
| Quaternius UAL1+UAL2 Pro (game base) | 252 | yes | sword slash/heavy/light combos, casts, hits, deaths, swim, sit, interact, kick, bow (notch, aim, shoot), sword draw/sheathe, crouch, crawl, climb, fish, mine | no polearm/spear, no dual-wield |
| Mesh2Motion human base/addon/mocap | 167 | partly | 3 directional dodges, ladder/wall/rope climb, 4 deaths, sneak walk/run, defend, hurt idle, emotes | base is mostly a copy of UAL |
| Kevin Iglesias (8 packs, M and F takes) | 595 | bones yes; weapon clips keep the hand still | 1H/2H/polearm/shield attacks and guards, dwarf set, spell enter/loop/exit/damage + target/area/call casts, bow load-hold-release, draw/sheathe, mining, gathering, fishing, deaths, damage | many modern (guns) clips: never used |
| KayKit (baked + Character Animations 1.1 source) | 34 baked + 131 unbaked | no | dodges, many tools (dig, pickaxe, lockpick), skeleton rise/death, spawns | arms spread, head turns, feet slide on our bodies: unarmed mobs only |
| Grips (UAL swings with the left hand on the grip) | 5 | partly | two-handed blows | few |
| Own rigs: Tripo beasts, Quaternius animals, Mesh2Motion animals | 493 | n/a | attack/death/hit per beast; super mobs' specials (fire breath, wing buffet, tail sweep, web, poison bite, grab, slam, claw rake) | play only on their own body |

## How the library is shaped

- **Category** (attack, parry, dodge, hit, death, cast, delayed, bash, backstab, door, loot, climb, fall, ride,
  swim, mine, sneak, ... 40 in all). `kind`: `once`, `process` or `loop`.
- **Once: already happened.** MUME tells most things after the fact (a blow, a parry, a death). One clip, drawn
  fast: sped so contact lands within `policy.once_budget` (0.6 s), as the swing plan does today.
- **Process: under way.** `start`, then `loop` until MUME says how it ended, then `finish` / `fail` / `interrupt`
  (cast also `backfire`, `finish_target` / `finish_self` / `finish_area`). A process whose start line never came
  plays its `once` or `finish` alone.
- **Pools** per style: `unarmed`, `armed`, the weapon styles (one_handed_slash/chop/thrust/crush, two_handed,
  polearm, dual, shield, bow, crossbow, thrown, spell), falling back style -> `armed` -> `any`.
- **Variety:** a stable random draw, hash(figure, category, phase, event count): a fight varies, a replayed log
  plays the same. Same-kind clips from several libraries sit in one pool. `weight` biases, `who` limits to mobs or
  players, `from`/`to`/`speed` cut a clip. Bodies with finger bones draw finger clips first.
- **Race overrides** (`races`): dwarves take Kevin's dwarf set (attacks, guard, damage, death); trolls the
  heavy walk and ground pound; orcs the scratch and brawl; hobbits throw stones and run stealthily. Female bodies
  take Kevin's F takes and Mesh2Motion's female walk/run (`sexes`).
- **Mob-only pools**: `who: "mob"` (KayKit), `mob_kinds` (undead die by collapsing), `spawn`, `taunt`,
  `mob_special`.
- **Death variety:** nine humanoid deaths for players and mobs, the killing blow's band picking `massive`
  (thrown back); undead collapse; animals their own.
- **Hits by damage band:** MUME's quality word (barely/lightly -> light; none/strongly -> medium; hard/very hard
  -> heavy; extremely hard/brutally/savagely/incredibly -> massive; a tickle drops a band, shatter raises one)
  picks flinch, hit, stagger or reel.

## Timings (seconds at speed 1; coverage.json has every pool)

| Category | Once | Start | Loop | Finish/fail |
|---|---|---|---|---|
| attack 1H / 2H / polearm / unarmed | 0.4-2.0 / 0.5-1.6 / 1.4-1.6 / 0.9-1.7 | | | |
| parry / block / dodge | 1.0-1.2 / 0.8-1.2 / 0.8-1.0 (KayKit 0.4) | | | |
| hit light / medium / heavy / massive | 0.2 / 0.3-1.0 / 0.9-1.1 / 0.5 | | | |
| death | 0.7-4.5 | | | |
| cast | | 0.5-2.1 | 0.7-2.1 | target 0.5-1.0, self 0.8-1.2, area 0.5-4.3, fail 2.4-2.9, interrupt 0.3-1.1 |
| delayed (focus, corrupt, search) | | 0.7-0.8 | 1.5-3.4 | 1.0-1.2 |
| bash / backstab | 1.1-1.8 / | 0.3 / 2.9 (crouch) | | 1.1 / 1.6 |
| climb ladder / rope / wall | | 0.6 | 3.6 / 1.9 / 2.1 | 0.7 (top out), fall 1.0 |
| fall | | 1.0 | 2.5 | 1.3-1.4, hard 0.8 |
| door open / heavy / pick | 0.8-2.0 | 0.6 / 0.8 | 2.7 / 2.3-3.4 | 0.7 / 1.0 |
| loot / gather / mine | 0.8-2.0 / 1.0-2.5 / | 0.8 / / - | 3.4 / / 1.0-3.7 | 1.0 / / 0.8 |

## Gaps

`coverage.json` lists 100 (many are "one clip only"). The ones that matter, and where clips could come from if
ever wanted (a reference only: nothing is to be bought or generated unless the user asks, FEAT.101):

| Gap | Best source | Cost |
|---|---|---|
| Two-handed parry; sword parries for variety | Meshy preset Two_Handed_Parry, Sword_Parry, Sword_Parry_Backward 1-5, Block1-10 | 3 credits each |
| More knockdowns; falls; failed climb | Meshy Knock_Down, Knock_Down_1, Fall1-4, Climb_Attempt_and_Fall (5) | 3 each |
| Ladder mount/finish, rope climb, climbing down | Meshy Ladder_Mount_Start, Ladder_Climb_Finish, Climb_Up_Rope, climbing_down_wall | 3 each |
| Door opening (only Interact today) | Meshy open_door 0-4 | 3 each |
| More hits and deaths (variety per band) | Meshy Hit_Reaction, Face_Punch_Reaction, Head_Hold_in_Pain, Dying (8 kinds) | 3 each |
| Backstab victim, stab in the back | Meshy Shot_in_the_Back_and_Fall (victim); a downward two-hand stab: text-to-motion | 3; 10 (prime) |
| Axe chop, heavy hammer, shield push, leg sweep (trip) | Meshy Charged_Axe_Chop, Heavy_Hammer_Swing, Shield_Push_Left, Leg_Sweep | 3 each |
| Self-buff and charged casts | Meshy Charged_Spell_Cast, mage_soell_cast 1-8 | 3 each |
| Mount, dismount, mounted swing | none in the presets: text-to-motion, or Mixamo (fetched by hand) | 10 each (prime) |
| Lockpicking at a door, mining with a pick (players), digging | text-to-motion; KayKit's unbaked Lockpick/Pickaxe/Dig for mobs only | 10 each |
| Diving, drowning, climbing out of water | text-to-motion | 10 each |
| Dual-wield blows; crossbow with fingers | not in UAL Pro either (FEAT.64): text-to-motion | 10 |
| Spear/polearm sweep | not in UAL Pro (FEAT.64); Kevin's polearm set stands in | - |
| Bow, kick, draw/sheathe with fingers | now in UAL Pro (2026-10-24; FEAT.64 lists the clips): Bow_Notch/Aim/Shoot, Kick, Melee_Knee, Sword_Enter/Exit | owned |

Meshy presets play on a Meshy-rigged body (24 bones, no fingers), so each needs a bake onto the library rig through
`RetargetedBody.MESHY_BONES` like the other packs: one rig task (5 credits) for the carrier body, then 3 credits a
clip.

## What MUME and MMapper give (triggers)

Fights come through `MMapper.Combat.Event` (MMapper `src/parser/CombatLines.*`, the spec's Combat section):
kinds blow, flee, refused, bash, backstab, condition, death, cast, self, affect, rescue, assist, with phase,
outcome, detail, verb, part, quality, effect. Each category's `trigger` in library.json names its source. Data
that is missing (FEAT.100):

- **No start or end for non-cast delayed actions** (pick, search, hide, track, corrupt, create focus, bandage):
  only `Char.Vitals.waiting`. Corrupt and create focus are not parsed at all.
- **No start for the player's own bash**; a backstab has its start (`attempt`).
- **No dodge side, no killing-blow marker, no HP numbers** (the quality word is the damage).
- **Others' casts** are seen only when they finish (the incantation line).
- **No mining, digging or herb lines** parsed; looting only as the get outcome; no fall damage or pit falls; no
  delayed doors in MUME (heavy doors are for the player's own command).
- **Mob specials:** `data/mobs/mobs.json` has no skill list (`attacks` is a damage category); specials arrive as
  ordinary blows with natural verbs (bite, sting, claw, gore, trample, burn, freeze) and conditions (poison,
  web). A per-mob specials table (from the wiki/MumeDB and logs) is needed to pick breath, web or tail sweep.
