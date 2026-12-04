---
id: "FIX.844"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
landed: "7e4f9d0368b5 2026-12-03"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.844 on a main checkout with a Godot slot"
prove_by: "carried_light_smoke"
---

# FIX.844 — The player figure draws a lantern it does not carry in the real game
## Goal and scope

The user (2026-12-03, relayed by the coordinator): "So nit render the lantern on a figure in real game, may be unless char is holding a
lantern for real. Other light sources are magic staff, red ruby (on belt for example)".

In the real (online) game the player's figure drew the trial's lantern (FEAT.373, map_explorer) whatever the character carried. Now the
figure's carried light comes from MUME's equipment listing (MMapper.Char.Equipment): the thing used as light (MUME's light slot), or a
light held or worn on the belt, drawn as what it is by the item catalogue's kind (data/items/categories.json): a lantern, a torch, a staff
whose head glows, a gem glowing in its colour (a red ruby red); on the belt at the hips, else in the hand. Nothing used as light, nothing
drawn. Offline and in the demo, before any listing, the trial's lantern stays (INDEMMA_TRIAL_LANTERN=0 still takes it away).

Owned paths: src/runtime/bodies/carried_light.gd (the one owner), EntityView.set_carried_light(), BodyProps (belt mount, gem, glowing staff
head), RoomOccupantsBodies.set_player_equipment(), EquipmentDoll.dress_figure().

Fact and owner: new: figure.carried_light (src/runtime/bodies/carried_light.gd:of).

## Acceptance

- Online, a character with no light in its equipment shows no lantern; one using a lantern, a torch, a staff or a gem as light shows that
  thing; a light on the belt hangs at the belt. The paper doll shows the same.
- Offline and in the demo the trial's lantern is as before.

## Validation

tests/carried_light_smoke.gd (fast tier): the rule on made-up listings and the carried light's mount on a built figure (replaced, removed,
kept through rebody). quick_gate.

## Decisions and evidence

- The room's light, answered by the user (2026-12-03): "It is the other way around really. The symbol in the promot is the truth. If
  someone in the room has light - it shows this. Read the promot documentation of mume, make sure you understand it . For example a
  sneaking enemy eith lught source will light your room :)". MUME help PROMPT (https://mume.org/help/prompt, read 2026-12-03; kept copy
  keep/mume-help/change_prompt.txt), the `light` field:

  | Symbol | MUME's words | The room |
  |---|---|---|
  | `*` | Sunlight, either direct or indirect | lit by the sun |
  | `!` | Artificial light | lit by a light, anyone's in the room (ours, a friend's, a sneaking enemy's), a lamp, a fire |
  | `)` | Moonlight, either direct or indirect | moonlight |
  | `o` | Darkness | dark |

  Slice 2: MapLighting.lantern_need() reads the symbol alone once MUME has given one; the trial lantern no longer overrides it (it drew
  the pool under `o` and `)`). Before any symbol (offline, the demo) lit, as before.
- The carried light's state, the user (2026-12-03): "And chars light may be on the belt, but covered, snuff, out of oil etc". MUME help
  LIGHT/LANTERN/TORCH/SNUFF/COVER/FILL (keep/mume-help): lanterns are held or worn on the belt, lit and snuffed, covered and uncovered
  (`cover ruby`), refilled when out of oil. Census of 2,054 kept logs (<storage>/cities-icons/fix844-light-study.md): "; it is lit" or
  "a lit lantern" lit; no flag unlit (snuffed, out of oil); a ruby's "; it has a soft glowing aura" its light; "..., but is covered" and
  "a lit, covered lantern" covered. Slice 2: the words are data (data/items/categories.json `light_states`) read by one reader,
  ItemClassifier.light_of(), from MMapper's item flags; CarriedLight draws the item where it is and glows only while lit. Slice 1 drew
  every carried light lit and missed the ruby on the belt (category gem).

## Handoff / resume

Updated: 2026-12-03 (Cities)
Commit: fix/held-light
Implemented: slice 1 (1073808a8): CarriedLight.of() decides; EntityView.set_carried_light() draws one at a time; the explorer starts with
CarriedLight.TRIAL; the equipment listing (world figure, its ghost, the doll) replaces it. Slice 2 (fix/held-light-2): the room's light is
the prompt symbol's alone; the carried light's lit/covered state from ItemClassifier.light_of() (light_states in the item table).
Validation: tests/carried_light_smoke.gd 27 checks (the census lines as fixtures; lantern_need against each symbol).
Next action: gate, PLEASE LAND.
Blockers / unverified: no live check with the character (the user is away; live tests need the user).
