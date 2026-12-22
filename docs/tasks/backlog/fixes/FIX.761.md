---
id: "FIX.761"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.761 — Instance cache: a window built ahead by the reach and then shown keeps its sides hidden (instance_cache_smoke cached != fresh)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: the coordinator (runtime; no block).

instance_cache_smoke "cached == fresh in the world far from the frame that was kept (95 rooms)": rooms 543, 744, 760 kept with
wall shells and long-side pieces hidden (`walls 00,p0,00,p0`) where a window made afresh shows them (`10,p1,10,p1`). Out of an
instance at its own door far from the kept window round the gate, the window built ahead by the reach (ReachPreload) is
shown with the side visibility it had when built ahead. A rule (cached equals fresh), red. Owned: src/runtime/world/
(map_window.gd, the reach and FrameCache), tests/instance_cache_smoke.gd (`far()`).

## Acceptance

- instance_cache_smoke green; the check unchanged. No ratchet ceiling raised; a check that turns out to assert map state is removed or made a warning (AGENTS.md
  principle 2), not re-recorded.

## Validation

`tests/run_all.sh --no-cache NAME_smoke ...` for the smokes named above.

## Decisions and evidence

Logs: `stab/map-main/` and `stab/map-main2/` in the scratch folder (SCRATCH, machine.conf) (NAME.log), main 8aab442da, 2026-12-01, found by FIX.746.

Cause (2026-12-01, fix/stabilize-1201): the other way round from the title. 744 and 760 are rooms under hobbit-house lids
(MapRoof.build_turf_model(), `turf_model`), whose walls stand only while the body is in them (MapWindow.turf_walled()). The
game's window was right (walls hidden); the window made afresh was stale. Which walls such rooms show was asked again only by
the camera's pass over the lids (WindowRoofs.update_roofs(), LocalSpaceRoot.update_lids(), the `walls_shown` meta), and a
window's lids are built after its rooms were asked (update_owners()), so a window no camera looks through kept the walls its
rooms showed before their lid stood (543 shares a side with 744). Shown by a debug print in `far()`: both windows held the
turf lids of 744 and 760, the game's with `walls_shown` false, the fresh one's never set.

Fix: one rule, WindowRoofs.follow_turf_walls(window, roof, inside), asked where a lid is built (WindowRoofs.add_roof(),
LocalSpaceRoot.add_lid_for()) and by both camera passes; the two inline copies are deleted. The same class as the shells'
fix (LocalSpaceRoot.apply_shell(): "no camera in it").

## Handoff / resume

Updated: 2026-12-01 CET
Commit: see fix/stabilize-1201
Implemented: WindowRoofs.follow_turf_walls(), called from add_roof(), add_lid_for(), update_roofs(), update_lids()
Validation: instance_cache_smoke `--cases=far` red before, green after; the whole instance_cache_smoke, smial_roofs_smoke,
edge_owner_smoke, buildings_smoke, local_spaces_smoke; tools/quick_gate.sh
Next action: the coordinator lands fix/stabilize-1201
Blockers / unverified: no look in the game (the walls under a hobbit-house model when the body is outside, as before)
Closed/marked by the wide round 2026-12-03: WindowRoofs.follow_turf_walls() src/runtime/world/window_roofs.gd:469 (called :123, :320) and local_space_root.gd:1190; visible, the user's look closes it. Status needs-verification.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/stabilize-1201
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you look at room 543 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

The user's words (status board answer bca22b3a0969, 2026-12-17 23:08):

> close
