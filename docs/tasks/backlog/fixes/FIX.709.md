---
id: "FIX.709"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/709-containers"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.709 — containers_smoke: chests stand outside their room and the room menu no longer opens on a chest or corpse
## Goal and scope

`tests/containers_smoke.gd` (fast tier) fails 21 checks on origin/main (d93b03e3b and 41bcf14e3, 2026-11-29, gate map
nazgum-faine-2026-11-25), with no MMapper involved (the test feeds hand-written frames through a fake link). Two causes show:

1. **The spawned chests stand outside the room** (`and inside the room`, twice, spawned_checks): ContainerView puts the
   observed chests ahead of the player, but their x/z lie more than half a cell from `window.center(room)` for the room
   `plain_room()` picks (the first room of the map with no contents and no chest prop). Either the placement or the
   room the test picks changed (a room drawn off the grid?).
2. **The room menu does not open on a chest or corpse through the explorer** once `play|Right on item` is unbound
   (`the room menu opens on the chest`, and the 18 rows after it that use that menu: Unlock/Open targets, Get
   everything, the corpses' menus, the figure reaching for it). The right click still examines (`examine 2.chest`).

Paths: src/runtime/features/container_view.gd, the room menu (app.room_menu, room_context), tests/containers_smoke.gd.

## Acceptance

- Spawned chests stand ahead of the player and inside the body's room, in any room the test may pick.
- With `Right on item` unbound, a right click on a chest or corpse opens the room menu with its name and items.
- The KNOWN rows in containers_smoke are checks again (`KNOWN_FIX_709` removed) and the test passes.

## Validation

`./run.sh --headless --script tests/containers_smoke.gd -- --map=<the gate's map>`; then tools/quick_gate.sh.

## Decisions and evidence

Not caused by MMapper's table-and-desk containers commit of 2026-11-29 nor by feat/server-id-rooms or feat/mume-core-node:
the same 21 rows fail on a main-based worktree without them. Gate logs: storage/tmp/indemma-gate-916094/tests/
containers_smoke.log. Until fixed the 21 rows are KNOWN in the test (printed, not failed), the way ea6f80661 and
fb614dc0f did for entrances_smoke.

## Handoff / resume

Updated: 2026-11-29 Europe/Berlin
Commit: fix/709-containers (test-only; no runtime change)
Implemented: both causes were the test's, not the game's.
1. The chests stand inside the room. plain_room() picks room 1 of the gate map, which the map draws two cells long
   (MapWindow.placement() scales the view by its size, RectIndex.size_basis()); ContainerView put the chests at the
   room's far wall, 12.8 units from its middle, inside the drawn rectangle. The test measured one cell (Grid.SIZE/2)
   about window.center(). It now measures in the room's own rectangle (window.placement(room) inverted), true in any
   room, sized or not.
2. The room menu opens once Right on item is unbound. Since FEAT.365 (17d9bd188, InputBindings the one resolver) a
   right click reads the resolver's laid table, so writing "" into engine.core.bindings changed nothing (the click kept
   running `#examine $item`). The test now lays the Bindings again as the game does after a change
   (CommandRunner.lay_bindings()) and checks Right on item reads unbound before the menu rows.
KNOWN_FIX_709 and check_or_known() removed; all rows are checks again.
Validation: containers_smoke with the gate map (nazgum-faine-2026-11-25): "test_support: ok, 138 checks ran".
Next action: land with the next package (no bake needed).
Blockers / unverified: none.
