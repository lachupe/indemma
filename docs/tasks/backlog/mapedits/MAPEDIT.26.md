---
id: "MAPEDIT.26"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.26"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "313-318"
closed: "2026-11-02"
---

# MAPEDIT.26 Dunland: the Natural Bridge over the fissure

## Current triage

Natural Bridge stack implemented; owed found refresh satisfied by farm-and-directions refresh; game visual still unverified.

Evidence: ["TODO.md:313", "git 39bdc00d 2026-10-11", "git 70c32096 2026-10-11 found refresh"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 313–318

- **MAPEDIT.26 Dunland: the Natural Bridge over the fissure** *the user, 2026-10-11: "Room 17898 must be above room
  13812. Its a bridge above a "tunnel", just move it, place the bridge, even without the water"*. **Done 2026-10-11,
  branch farm-and-directions** (39bdc00d): a hand line stands 17898 in 13812's cell with `over: true`, and
  LayoutLand.rivers_under() puts the dry room under its deck as a river under its bridge (no water); 13823 and 13783
  meet it north and south without moving; 4 arrows gone. Owed: found.json's `under` takes 13812 at the next found
  refresh.

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.26.
Pictures: MAPEDIT.26-17898-play, -17898-low, -17898-wide, -17898-eyes, -13812-eyes, -13812-up, -13812-play.
Reading: placed right, drawn wrong. 17898 stands over 13812 as asked. But the bridge is a paved square deck with a parapet (readings.json mume:15351741 `bridge:stone@north`); its words say "Natural rock arch twenty feet wide, grass and flowers on top". From the fissure the way under it is a flat grey wall with straight edges (-13812-up), not an arch over a "tunnel"; from above a straight dark band crosses the fissure's floor along a cell line (-13812-play). No bridge variant draws a natural rock arch (ObjectView.build_bridge(): stone, marble, rope, log, iron, silver, covered), so this needs code (a natural-arch build and its underside as rock), not a data edit.
Status then: open (a real fault, not fixable as data). No edit; undo: none.

### 2026-10-15 code-mapedits (batch code-mapedits: MAPEDIT.13, 25, 26; branch worktree-agent-a6bb10c2b0f258f05)

Change: the bridge is drawn as natural rock. data/overlays/readings.json mume:15351741 `bridge:stone@north` -> `bridge:natural@north` (note says why). New code look "natural": RoomObjectView.build_bridge_natural() (src/runtime/bodies/object_view.gd), one mass of rock with turf on top, no paving and no parapet; its waist about 6.4 wide (the words' "twenty feet"), wandering, widening to the deck's 12 at the banks (which hold the deck's height across that width); thin at the crown (about 0.9) and deepening into haunches at the ends (about 4.3); rough underside; its ends dip into the banks. Under it BridgeAbutment.add_leg() (src/runtime/rooms/bridge_abutment.gd) replaces the flat masonry walls for a natural look: rough legs of dark rock against the north and south banks, their foot flaring out over the fissure's floor and wandering off the cell line, leaning in as they rise under the haunches, their top a broken line. Other bridges unchanged (only this room says natural). tests/bridges_ground_smoke.gd counts "natural" as stone (its words say rock).
Adviser (opus): same split (span in the prop, legs in the abutment), full width at the ends, only this room.
Pictures (off screen, xvfb, Forward+ on the RTX 3060 Ti, noon, the user's overlay as committed) in /home/aza/mume/captures-2026-10-15/code/, each `-before`/`-after`: MAPEDIT.26-17898-side (new view, orbit 90 0.15 35: an arch over the fissure, turf on top), -17898-play, -17898-low, -13812-up (a rough rock leg, no flat wall), -17898-eyes, -17898-wide, -13812-eyes, -13812-play. The before pictures are the eye-mapedits ones (same code), -17898-side-before taken with the changed files set back.
Reading: a turf-topped natural arch over the fissure, rough rock under it; no paving, no parapet, no flat wall. Still seen: from under the deck the arch is seen through (MapWindow.update_bridge() fades a bridge over the body's room, a standing choice), so in first person under it only the legs show solid. The "straight dark band" of -13812-play is the north-facing slope of the south bank (13783 at 23.7, 13 over the fissure floor) in shade along the cell row: the land's shape (the bake's), not the bridge's; recorded, not changed.
Checks: deck_level_smoke natural_checks() (no box of paving or parapet, top at the floor, an arch, a wandering waist narrower than the deck; legs off the cell line, wandering foot, leaning in), farm_house_smoke (17898 drawn as bridge:natural), bridges_ground_smoke (material).
Undo: readings.json mume:15351741 back to `bridge:stone@north` (the code look stays unused).
Other natural rock bridges whose words say so (readings.json notes "Natural rock slab ... river gorge", "Natural rock arch carved by the Bruinen", "Natural rock span across a stinking canyon", the "natural rock spur" cantilever) are still stone; candidates if the user wants them alike.
Found refresh: not needed (no position, frame or bridge/under fact changed).
Gate (batch, once): tools/quick_gate.sh deck_level_smoke farm_house_smoke falls_hand_smoke waterfalls_smoke bridges_ground_smoke under_bridge_smoke props_smoke great_gates_smoke: FAILED, 10 of 11; the one red, bridges_ground_smoke (113774 stranded, 118068 hanging: two rope bridges), fails the same on the base 6c2398c13 with this change set back, so it is not this batch's.
Status then: needs-verification. For the user's eye: J-MAPEDIT.26's views, -17898-side and -13812-up first.

### 2026-10-25 no-arch (branch mapedit/26-no-arch)

Ask (the user, verbatim): "mapedit 26. nice jobs, remove the archway from the room though. The bridge is the archway".
Found: no archway prop (the props dump of 17898 holds only flowers and bridge:natural@north). The brown arch block at the room's north-east corner is the cave kit's `arch` (gate-rock) of the land features drawer (FeatureDressing), from the feature catalogue entry `arch` (source sides, quote "natural bridge ... several dozen feet" ) of 13812 Dark Depths of the Fissure, which stands in the same cell under the deck (17898's own `arch` entry, "bizarre natural bridge over the fissure", is the same thing).
Change, as a rule (src/runtime/rooms/feature_dressing.gd, FeatureDressing.bridge_is_the_arch()): a room whose bridge is the arch (a bridge prop in room_items(), or a room under a deck, LayoutLand.deck_over()) takes no separate `arch` of the dressing. No data change; tests/feature_dressing_smoke.gd check_bridge_is_the_arch().
Other rooms it changes (dressing arch, not doubted, with a bridge prop or under a deck): 8088 A Sloping Bridge, 7014 A Natural Bridge, 115356 Natural Bridge (each a rock bridge named a bridge, the bridge is the arch), 13812 (under 17898), 8207 Ledge (under 8088).
Pictures (off screen, Forward+ on the RTX 3060 Ti): /home/aza/mume/storage/tmp/mapedit26/before/ and after/, 17898-play and 17898-side (orbit 90 0.15 35); 17898-close in probe/.
Undo: drop the bridge_is_the_arch() test in FeatureDressing.entries_for().
Status then: needs-verification.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
