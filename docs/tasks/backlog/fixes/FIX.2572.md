---
id: "FIX.2572"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "2df17935-ca0a-5be5-bd43-f9da1a2ce625"
verification: {"visual": "Found, the panel is a metal leaf on the bed of 13386 and closes the ceiling of 13387; open, the shaft is clear"}
topic_plan: "self"
fast_check: "tests.test_door_look_panel"
deep_check: "tests.test_cave_shell_panel"
implementers: ["2df17935-ca0a-5be5-bd43-f9da1a2ce625"]
stage: "in-progress"
branch: "fix/edhil-silver-panel-0102"
worktree: "mume3d-edhil-panel"
assignment: {"session": "2df17935-ca0a-5be5-bd43-f9da1a2ce625", "name": "2df17935-ca0a-5be5-bd43-f9da1a2ce625", "machine": "archalpha", "worktree": "mume3d-edhil-panel", "branch": "fix/edhil-silver-panel-0102", "started": "2027-01-02T15:34:30Z"}
worker_size: "large"
---

# FIX.2572 — The hidden panel on the bed of the Fluvial Aqueduct is a plank lid on the water over a black square (13386 down, 13387 up)
## Goal and scope

Request: found in the look of 31 December 2026 (storage/topics/edhil-1230/landed-verdict-1231.md, views 28 to 30: "a black pit with a plank lid and
loose stones at the water's surface, half inside the rock"); no words of the user's on this panel. The user on design, 31 December: "Take over more
style designing please. Do some design, architecture and well, building blocks design instead of opus please" (to the Codex architect 01a2c13c).
Released by the architect on the board, f86dba72c8f2 (2 January 2027), after the study storage/topics/edhil-1230/panel/study.md (board 20c67a607886).
Outcome: once found, the way between the Fluvial Aqueduct (13386, down) and the Siphoning Chamber (13387, up) is one square leaf of silver-iron
metal lying in a flush rebate on the aqueduct's bed, under unbroken water; opened, it slides east out of sight and the shaft is clear. Not found,
the bed is as today.
Depends on: none. FIX.2522 (bank at 13361) is in package bake0102 and touches other rock of the same city.
Constraints, the architect's words: "Choose 2.20 m square outer leaf centred on the shared way, 0.033 m bevel, slide world east on both sides. Fit
the rebate to the measured bed variation, enough overlap to seal closed and enough travel to hide the leaf open. One matched shaft, neither cap may
intrude into the opposite view. Preserve existing hidden/discovered, open, reverse, FLOW and collision semantics. Narrow evidence rule only: paired
vertical passage under water with explicit silver-iron alloy and sliding panel evidence, propagate to other face. No room ID switch, hand layer or
global change to eight metal lids, water rooms or LINING_UP." "Stop and report if ambiguous, other doors affected, unsafe clearance or broader
change needed." "No change to running bake0102, no separate bake or panel captures." Look (c153e6018998): "a single unbroken silver-iron leaf
recessed at the actual bed, flush stone rebate, narrow bevel 1.5% short span capped at 0.035 m. Satin #A4BED6 roughness .50 metallic .50, bevel
#B1C2CE, restrained #384752 folded underside." "No knob, marker, glow, new label, timbers or splinters. No changes to west door."
ADR 0185 (the shell cuts the ways' openings), ADR 0610 and 0617 (this city's rock); the bake decides a door's look, the game its state.

Fact and owner: the look of a door (bake/edges/door_look.py) and the opening of a way up or down (bake/ways, bake/cave_shell/ways.py); check
`tools/facts.py who` for both before editing.

## Acceptance

- Not found, seen from the water and the banks: the bed, its depth, shadow and reflection are unchanged. Proof: the city's rock tiles are byte-equal
  before and after; only the two patches 13386:down and 13387:up differ.
- Found and closed, from 13386: a metal leaf 2.20 square with a 0.033 bevel lies on the bed (2.71 to 2.78 at the spot), in a stone rebate, with
  no plank, rail, ring, strap, black sheet or gap round it; nothing of it stands at the water's surface.
- Found and closed, from 13387: the same leaf closes the opening in the ceiling with its dark underside; no black sheet.
- Open, from both rooms: the leaf has slid east in the world and is hidden in the rock; the shaft is one clear opening from the bed to the chamber's
  ceiling, its lining whole, no look into nothing and no pocket seen.
- The rule is met by this pair alone: a door up or down between two rooms of water, whose reading states a silver and iron alloy, and whose other
  room's words give a sliding panel. The list of matches in the world is printed by a check and holds exactly 13386 down and 13387 up.
- Every other door up or down in the world keeps its record byte for byte; so do all way records but these two ends; no other frame's rock changes.
- Discovery, the label, the reverse exit, FLOW, door states and movement behave as before (their code is not touched).

## Validation

Fast: tests/test_door_look_panel.py (new): the rule's matches in the shipped map, the two faces' records, and that no other vertical door changes.
Deep: tests/test_cave_shell_panel.py (new): the two patches built in memory: one shaft of one size from bed to ceiling, no dark sheet above the
bed or under the ceiling, no loose edges; the tiles equal. A headless Godot smoke for the lid's place, leaf, slide and no rails (name it on build).
Visual: after the next planned bake, 13386 found from above and at eye height, and 13387 looking up, closed and open. No capture before that.
Capture rooms: 13386 13387

## Decisions and evidence

- Study with measures and causes: storage/topics/edhil-1230/panel/study.md (archived with the topic folder on the WD, see MOVED.txt there).
- Traced before code, 2 January: the hole in the bed is 0.61 wide because a way of kind `water` cuts no hole (data/props/way_shapes.json `holes.water`
  is `none`) and only the margin of 0.3 each side is opened. The black sheets are the linings' ends (`lid`, bake/cave_shell/ways.py `lining()`,
  LINING_DOWN 4.6, LINING_UP 3.0), drawn unlit and two-sided (packing.BATCHES `lid` with `dark`, CaveLight.lost_ceiling()). The rails are two boxes
  of the room's trim beside every plank lid (src/runtime/rooms/room_exits.gd `build_vertical_door()`).
- Matches of the rule in the shipped map: 13386 down and 13387 up only. Of 523 read doors up or down, 13 name metal, iron or a panel; one names
  silver and iron ("silver and iron alloy", metal, stated: 13386 down). Two rooms' words hold a sliding panel or the door name silverpanel: 13386, 13387.
- Affected rock: frame space:ost-in-edhil, patches 13386:down (storey 0) and 13387:up (storey -1). A hidden way is solid in the tiles.
- Architect's choices (f86dba72c8f2): leaf 2.20 square, bevel 0.033, slide world east on both sides.

## Handoff / resume

Updated: 2027-01-02 CET. Worktree mume3d-edhil-panel, branch fix/edhil-silver-panel-0102 from main 3ea7e1d927. Nothing built yet.
Needs a bake (door rows, the city's two patches): rides a normal planned bake, none of its own. Report impact, tests, review and the bake steps and
minutes to the architect 01a2c13c before hand-over.

## State 2 January, before hand-over

Branch fix/edhil-silver-panel-0102 @ 61e990ac0b (main c625f2ff3c merged). Two independent reviews: review 1 fix first (settled in round 2), review 2 clears a Godot run and held the hand-over on a red warm-up listing, fixed in 61e990ac0b. Headless, named tests only: scripts_compile_smoke and sliding_panel_smoke passed. Deferred to the package with the new world: sliding_panel_map_smoke and shell_lid_smoke must run there, not skip. Limitations the architect accepted (board 65398524c504): from the storey of the bridges the bed stays whole, the game draws a hidden way's patch on its own storey only (FIX.2412); open, each room sees darkness at the shaft's far end, the other room is not drawn. Kept: the leaf's height, least cover 0.0147 over the slid leaf with the bake refusing under 0.010: run the cover check of review 2 (review2_tiles.py in the topic's panel folder, 27 s) on the merged package before its bake. Ownership fix in secrets.hidden_ways() kept: one key of 367 changes. Not done: the metal panel plays the wood door sound (as main's silver doors); a later panel with one unhidden end gets the old round cut; bake/ways/way_encode.py line 207 may be dead. Bake wake: 2p, 3, 3l, 3r, 5, 5h, 6c, 6e, 6w, 7, 7k, 7s, 7v, 8, 8f, 8g, 8i, 8r, 8s, 8t, 8w, 8x, props; about 20 to 38 minutes if nothing else wakes them. Hand-over held for the landing gate (gate freeze of 19:14) and the coordinator's planned bake.
