---
id: "Y.5"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5515-5539"
closed: "2026-10-29"
---

# Y.5 Light tint per place

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5515–5539

- **Y.5 Light tint per place** (4.6; S; medium): per-room palette/saturation from the readings' light look, by place,
  never darker than today.
  Step 2 built 2026-10-04 (CHANGELOG, branch y5-lights): the readings' named light sources as room lamps (182 rooms
  drawn: torch, fire, campfire, lamp, fungus; DARK rooms keep exactly today's lamp, the flag standing, their 261 named
  sources kept in the layer as `dark` data only), golden, green and red tints and bright or glowing looks as palette
  nudges (380 rooms), and step 1's saturation fixed.
  Open questions: under rock the lamps are kept low (x0.75), since lamps in caves once read "way too obvious": right,
  or should glowing fungus not glow at all? Other tints (silver 27, white 26, blue 25, grey, pale) are left out:
  wanted? Lamps in DARK rooms whose words name a fixed fire: held by the flag rule; wanted?
  **The user's answers, 2026-10-04 (to the Coordinator):** keep the lamps as built until the user looks, "however the lamp model we use it
  way too modern. IS there anything more fitting to the style and time?" (A.10); add the silver, white, blue, grey and
  pale tints, muted; DARK: "DARK flag means that there is no sunlight, that the room is genuinely dark. If you come
  without light (campfire, stone fireplace etc) you see nothing as man, elf etc. Orcs do see in such rooms ... But if
  the description says lamp or lantern or fireplace - add them, with light source." So the 261 held DARK lamps are
  drawn (with their light), the room keeps no daylight.
  **Step 3 built on branch y5-dark-lamps (2026-10-05), for landing; unseen** (nothing rendered): 223 of the 261 DARK
  rooms' named sources drawn as lamps with their light (torch 72, fire 71, lamp 40, fungus 23, campfire 10, lava 7;
  under rock x0.75 as built; the room's sky and gloom untouched, so no daylight comes with them); 38 skipped as no fixed
  light: 16 a player's small campfire in the contents alone, 16 lit from the next room, 2 carried ("your torch"),
  4 out or unlit (tools/readings_light.py DARK_NOT_LIT). Silver 31, blue 31, white 26, grey 16 and pale 15 rooms
  tinted, muted (12% toward a stone-grey shade of each, never darker). tests/room_lamps_smoke.gd, test_readings_light.py.
  - Open questions: the 182 non-DARK lamps had no such check (some may be lit from the next room); lava and glowing
    fungus in DARK rooms are drawn too (not a lamp, lantern or fireplace): right?
  **The user, 2026-10-05:** "YES": lava and glowing fungus in DARK rooms stay lit as built. Circular Chamber 116943
  ("a musty cave amidst the collapsing ruin") stays under rock (the Coordinator's call, left to it by the user).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
