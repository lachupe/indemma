---
id: "FIX.87"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.87"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1612-1626"
closed: "2026-11-02"
---

# FIX.87 A hidden door on a way along the ground shows as an opened wall in Discovery mode

## Current triage

Hidden ground-door opening leaks Discovery; retain executable secret-discovery acceptance.

Evidence: ["TODO.md:1612 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1612–1626

- **FIX.87 A hidden door on a way along the ground shows as an opened wall in Discovery mode** (F H · U M · I M · C S)
  *found 2026-10-07 applying the orc mine's layout; read in code, not seen*. The mine's third way up, Collapsed
  Mineshaft (mume:15577975) up to Collapsed Mine (mume:15884516), is a HIDDEN door ("rocks"). Since the layout
  landed it runs north along the ground as a ledge. With Discovery on and the door not found, DiscoveryPolicy.exits()
  drops the exit (no path, arrow, label or upper room), but the lower room's wall on that side is still opened and
  the rock face built: MapElevation.across() reads the map's raw targets (`climb`, map_elevation.gd ~228) and
  RoomSides.build_side() opens the wall on `through` (room_sides.gd ~246) with no Discovery check. A hidden stair
  straight up leaves no such trace. Fix: `through` (and the face) only for an exit Discovery lets the player know;
  a test with a hidden climb on a side, found and not found. Check the same for the other places with ways along
  the ground (the Dwarven hall, the catacombs valley) and any later one. Whether it applies to this very wall is
  inferred (it depends on the side being a kit or stone wall and on `face`).
  **Partly fixed 2026-10-08 (landed with the way kit, cd6deff2):** `through` is now false, and the face plain (no ledge look, no notch),
  where every way up or down joining the two rooms is a secret door not found (`WayOpenings.way_between()`,
  `hidden`); tests/way_kit_smoke.gd builds a hidden climb found and not found. Left: whether the room across is
  built again when the door is found (the copy shown may be its), and the same check in the game at the mine.

## Handoff

### 2026-10-15, night-ways (branch night/ways): what was left, read in code; no change

- The wall and the face with the door not found: done since cd6deff2 (WayOpenings.way_between() answers
  `{"hidden": true}` where every way up or down joining the two rooms is a secret not found,
  DiscoveryPolicy.secret_unknown(); RoomSides keeps the wall whole and the face plain). The way's own model is not
  built either: RoomWaysBuilder and RoomLayout.placed_ways() read catalogue.exits_of(), which leaves a secret not found
  out. tests/way_kit_smoke.gd builds a hidden climb found and not found.
- "Whether the room across is built again when the door is found": yes, in code. DiscoveryController.
  learn_discovery_secret() (src/runtime/app/discovery_controller.gd ~368) learns the door in both rooms when the exit is a
  DOOR with one target and a way back (the rocks of the Collapsed Mineshaft are), and queue_discovery_refresh() ->
  refresh_discovery_now() (~228) rebuilds every built room among `learned` (window.rebuild_rooms()) and refreshes the
  window where one of them is drawn but not built yet; DiscoveryPolicy.learn() grows map_revision so the minimap and
  the distant map follow. The same code serves every way along the ground (the Dwarven halls, the catacombs valley):
  nothing in it is the mine's.
- Not testable headless as a whole (it needs MUME to tell the door found). Status needs-verification: in the game,
  Discovery on, at Collapsed Mineshaft (mume:15577975) under Collapsed Mine (mume:15884516): the north wall whole and
  no ledge before the rocks are found; after finding them the wall's opening, the ledge and the upper room appear
  without a reload.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
