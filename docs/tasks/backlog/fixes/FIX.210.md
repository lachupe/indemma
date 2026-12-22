---
id: "FIX.210"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.210"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.210 — plans_late_smoke red on main: the Treetop Enclave a storey over the grove since FIX.111
## Goal and scope

`plans_late_smoke` (map tier) red on main 87a13c42d, also alone
(`/home/aza/mume/storage/final-87a13c42d/plans-rerun/plans_late_smoke.log`): "the grove and the rooms round it stand
drawn (missing: [110653])", and the same in the starved half. Owned path: `tests/plans_late_smoke.gd`.

## Acceptance

- The test still proves that an upper storey over the grove gets drawn when its plan is late, and passes alone on
  `/home/aza/mume/adra.xml`.

## Validation

`GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/plans_late_smoke.gd -- --map=/home/aza/mume/adra.xml`:
ok, 10 checks (was 2 failures of 7).

## Decisions and evidence

Cause: 082648103 (FIX.111) moved the Treetop Enclave (110653) from MMapper's cell beside the Dense Grove (storey 0,
raised) to a storey over the grove (world frame, storey 1). MapWindow draws the body's storey and those under it
(`window_rooms()`), so from the grove the enclave is no longer in `window.views`. A headless probe (not committed)
with the pool free and starved:

- body in the grove: 110653 not a view; built ahead, hidden, in the FrameCache entry (world, storey 1), free and
  starved (starved: within 2.9 s, 106 rooms finished late);
- body stepped up to 110653 (free and starved): drawn in the step, `drawn_storey` 1.

So 110653 is drawn, under another cache entry than the test looked in. Test change: NEAR keeps the grove's own
storey (110653 out of it, citing 082648103); new checks that the enclave stands a storey over the grove in its frame,
that with the pool starved it is built ahead into that storey's cache entry, and that a step up (pool still held)
draws it in the step and the window stands whole. The "missing" of the starved message is taken before the step.

Finding, not fixed here (needs MapWindow, outside this task's allowance): with the body on the enclave the window
holds ONE view (`views=1`, `lowest_storey` 1): the grove under it and the forest round are put away into the cache's
storey-0 entry, not drawn. `key_storey()` returns a world room's own storey (`frame == MapLayout.WORLD`), so the
FIX.71 rule that draws a storey standing over its town from the town's storey up does not reach the world frame.
What is needed: `MapWindow.key_storey()`/`floor_storey()` (or `Storeys`) to give a world room standing over a world
room below (a stacked hand line like FIX.111's) the storey under it, so the window draws the grove's storey up to the
enclave's, as it does for Atop the City Wall (FIX.71). Before FIX.111 the enclave stood on the grove's storey and the
window drew both. Unverified in the game (no capture asked).

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/final-three (the commit named "FIX.210")
Implemented: plans_late_smoke follows FIX.111 (test only).
Validation: plans_late_smoke alone: ok, 10 checks.
Next action: none here; the finding above is FIX.211 (night/storey: MapWindow.key_storey() keeps a world storey over
the ground under storey 0).
Blockers / unverified: the finding (the grove not drawn from the enclave) is from a headless probe of `window.views`.
Proposed TODO / changelog text: "plans_late_smoke follows FIX.111 (FIX.210): the Treetop Enclave, now a storey over
the Dense Grove, is checked as built ahead into that storey and drawn by the step up, the pool starved, instead of
among the grove's rooms. Found: standing on the enclave the window draws it alone (the grove's storey put away); a
MapWindow change is needed for stacked world storeys."
