---
id: "FIX.150"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.150"
closed: "2026-11-02"
---

# FIX.150 — Dungeon draw distance shows false openings past the next room
## Goal and scope

Underground, the far end of a tunnel or hall shows a wide, bright, empty
expanse: a flat floor running into a dark band with a lit horizon line under the
vault, as if the passage opened onto a big cavern or the outside. In the game
there is just another room and another tunnel beyond. Reported 2026-10-13 in
Felak Barazinkheled (Hall of Rubies, room #33, exits `[north], west`): looking
down the hall, the vault ends in a broad opening with a pale strip of floor and
a black slab, which reads as a huge open space.

Likely causes to check: the camera far plane or fog/visibility range ends the
drawn rooms abruptly, so the space past the last drawn room shows the
background (sky/ambient) instead of a wall or darkness; rooms beyond the view
range are culled without a closing wall, end cap or fade to black.

Owned paths: whatever sets the draw distance / far culling and the
underground fog or background (camera, environment, room streaming).

## Acceptance

- In an underground place, the end of what is drawn reads as continuing tunnel
  or darkness, never as an open expanse, horizon or bright gap.
- Rooms actually in view (the next room and its tunnel) are still drawn.
- Surface views keep their current draw distance.

## Validation

Visual check at Felak Barazinkheled #33 looking north/east (screenshot before
and after), plus one other long tunnel (e.g. Moria). Quick gate on the touched
scripts.

## Decisions and evidence

- Screenshot: `docs/tasks/backlog/evidence/FIX.150/felak-barazinkheled.webp`.
- Cause, found off screen with `tools/fix150_probe.gd` (adra.xml, room 33, first person
  looking west down the hall, Forward+ in a headless compositor): the pale strip is the
  distant map's own tiles of the place (`MapHorizon`, the instance's batch). They are drawn
  unshaded at half their colour under rock, which is *brighter* than the rooms' lit floor
  (the rooms are lit by the rock's fill alone, at 0.55 ambient, with no sun), so they read
  as a lit flat floor where the tunnel should continue. The dark band and the black slab
  above them are the instance surround's rock, which is meant to close the view
  (`InstanceSurround.SKIRT_RISE`); hiding the tiles removes the strip, hiding the surround
  removes the slab. Neither the camera's far plane (12,000) nor the fog took part.
- Through the eyes the window builds only `EYES_REACH_INSIDE` (2) cells round the body, while
  the tiles went out at `DARK_REACH` (120 units, seven cells): five cells of lit plan past the
  end of what is drawn. `MapLighting.darkness_reach()` now caps the reach at
  `DARK_REACH_PAST` (1.5) times the rooms drawn in detail, at a play framing only; the whole-map
  view keeps its widened reach, so the plan of a place still reads.
- Before/after at room 33, and Moria's First Hall (34063) unchanged beside them, are in the
  run folders under `/tmp/opencode/` (`fix150` against `fix150-fix`, `moria-before` against
  `moria-after`); Moria's rows are the same numbers either way, the hall ending at the rooms
  drawn rather than at the tiles.

## Handoff / resume

Updated: 2026-10-14
Commit: none yet (branch `opencode/fix-150`, worktree `mume3d-fix150`)
Implemented: `src/runtime/render/map_lighting.gd` (DARK_REACH_PAST, darkness_reach(framing, drawn)),
`src/runtime/app/map_explorer.gd` (passes the window's reach_for()), and the regression checks in
`tests/lighting_smoke.gd`; `tools/fix150_probe.gd` is the off-screen probe that found and
shows it.
Validation: lighting_smoke green (256 checks) run on its own; through the gate (which lays the
real map under it) its one red is pre-existing on main: "goblin_caves has 1 rooms that are not
under rock" (765712b1 fails it identically, another map-tier red like FIX.148's). scripts_compile,
architecture and overlay_source smokes green; 5 python modules green.
Next action: the user's own visual check at Felak Barazinkheled #33 and one long tunnel, then
a landing on main by the integrator.
Blockers / unverified: nobody has seen it in the live game yet; only the forward-plus
renderer was measured, as the desktop uses.
Proposed TODO / changelog text: Underground halls no longer look like they open onto a big space at the edge of the draw distance.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
