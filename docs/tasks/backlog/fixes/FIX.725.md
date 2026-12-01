---
id: "FIX.725"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.725 — stairs_smoke red on main: ways up in tunnels and caverns reach about 5, not a storey (105740, 105370, 100835)
## Goal and scope

tests/stairs_smoke.gd is red on main (seen 2026-11-30 night, on main and on fix/opening-dark-715 alike) for three ways up under rock
whose drawn top stands about 5 over their bottom, not a storey (4.6):

- 105740 End of a Small Tunnel, climb up, TUNNEL: top 5.02, bottom 0.52; also drawn outside its footprint.
- 105370 Humid Pit, hole up, TUNNEL: top 5.23, bottom 0.73.
- 100835 Small Cavern, tree up, CAVERN: top 5.08, bottom 0.58; also drawn outside its footprint.

Each bottom stands about half a unit over its floor (0.52 to 0.73), so the whole way is lifted, as if laid on a raised cave floor.
FIX.177 (done) was an older red on 100835 (its slope down: no way built). The other red the same night, door_ways_down_smoke's
"12926's trapdoor opens", is FIX.430's (open, its verification failed 2026-11-27).

## Acceptance

- stairs_smoke green on main: every way up under rock reaches its storey from its room's floor, inside its footprint.
- The fix at the source (the floor the way is laid from, or the footprint), never a tolerance or a room list.

## Validation

`tools/godot_slot.sh ./run.sh --headless --script tests/stairs_smoke.gd -- --map=$(tools/store_paths.py map)`; quick gate.

## Decisions and evidence

- Filed by Cities Icons, 2026-11-30, at the Coordinator's ask while gating FIX.715 (both reds shared with main, not FIX.715's).

## Handoff / resume

Updated: 2026-11-30 CET
Commit: docs only (branch fix/opening-dark-518)
Implemented: nothing
Validation: red on main as above
Next action: find where the three ways' bottoms take their half-unit lift (the cave floor under rock?), owner to be set
Blockers / unverified: none
