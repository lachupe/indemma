---
id: "FIX.429"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/12917"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.429 — The Rests of Argonbar 12917 is broken: murals flicker, columns too massive, floating opening walls and a plank door outside, the hut off its ground
## Goal and scope

The user: The Rests of Argonbar 12917 "is an actual room" (FIX.414's legend home is reverted on fix/414-revert), and it is broken:
- the murals flicker;
- the columns are massive and take too much space (the user's idea: scale the player down, or the room's middle as the landing for players and mobs, as for Durin's Bridge);
- from outside the entrance is broken: opening walls float, and an unneeded plank door blocks part of it;
- the hut isn't on the ground: the ground under it is dropped well down.

## Acceptance

- No flicker (z-fighting) on the murals; the columns leave the floor walkable; the entrance's walls stand on the ground and no plank door stands outside it; the hut stands on its ground.
- Each as a rule where one exists (nothing floats, no coplanar decals, a way in is not blocked by a leaf not on an exit).

## Validation

Off-screen pictures before/after; the smokes for each rule touched.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).

## Handoff / resume

Updated: 2026-11-10 CET (re-check on main ea7b20319, branch fix/429-432-relook)
Note: the user's "12917" is The Rests of Argonbar, 12916 (a TUNNEL room, the rules' cave space space:the-rests-of-argonbar), entered from
12917 An Old Field (its west side).
- Outside: floating opening walls, the plank door, the hut off its ground: DONE by the landings (the FIX.414 revert took the legend
  home's front out). 12917 west is now the cave hole with its boulder ring, nothing floating, no door (storage/captures/relook-1110/before/b429-orbit-w.png,
  b429-orbit-e.png, b429-west.png). Not taken on: the words say "a strange temple stands just west", the front is a cave hole (portal
  icon "cave", edge 12916:east|12917:west); a built temple front would be a layout/portal look change (new ticket if wanted).
- Murals flicker: FIXED (client rule). The room's reading (data/props/murals.json walls mume:2415119) has three pieces on `all`/`any`
  sides (relief, fresco, runes); PropWallArt.place_wall_art() laid each at the same slot, nine murals at four places, three in one plane
  (place_probe: mural, mural5, mural9 all at (-7.48, 0, 0) yaw 90). Rule: PropWallArt.art_over_art(): art that would lie over art
  already laid on the same wall is left out there. Check: tests/murals_smoke.gd.
- Columns massive: FIXED (client rule). "Eight columns in the centre" stood a ring of 8 at RING_INNER 2.6, neighbours 2.0 apart, each
  1.2-1.9 m wide: a fence round the middle where one lands. Rules: PropArrangement.ring_radius() (neighbours of a ring at least
  RING_APART 3.0 apart, at most RING_MOST 5.5 out) and PropArrangement.slim() (a column the words set out no wider than 1.1 m, height
  kept). Check: tests/arrangement_size_smoke.gd (a ring of 4..10). Before storage/captures/relook-1110/before/b429-in-orbit.png, b429-in-eyes.png; after
  storage/captures/relook-1110/after/a429-in-orbit.png, a429-in-eyes.png, a429-in-west.png.
Validation: quick_gate PASSED; murals_smoke, arrangement_size_smoke, doors_smoke, door_leaf_dispatch_smoke ok.
Next action: the user looks at 12916 in game (no bake needed).

(Older handoff below, history.)


Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after fix/414-revert lands; the plank door may be FEAT.217's unbaked stand-in (FIX.428's rebake): check first
Blockers / unverified: none

## Acceptance 2026-11-27: broken

The user's words (tools/accept.py, 2026-11-27-0018.json):

> There is nothing at all to the west now, no entrance, no cave, no hill

Capture rooms: 12917

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit ea7b20319; BUT stage_note: acceptance 2026-11-27: broken, see

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: sweep note: main ea7b20319 landed but acceptance 11-27 broken; none found since
