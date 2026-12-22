---
id: "FIX.173"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.173"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.173 — presentation_smoke@capture red on main: a river's bank by a field is not a hedge (capture tier)
## Goal and scope

`tests/presentation_smoke.gd` fails on main 961b9c1a4 (the capture tier, its `@capture` variant under xvfb), run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=capture --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache presentation_smoke@capture`), the same failure both times:

```
ERROR: A river's bank by a field is a hedge
FAIL: presentation
test_support: FAIL, exit 1 (failed is set; 90 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/capture/presentation_smoke@capture.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/presentation_smoke@capture.log` (the rerun), aza desktop.
Not in the aza desktop verifier's last whole-map runs (the test or this variant is newer than 2026-10-09, or it is a capture-tier variant), so no last green here.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- presentation_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/presentation_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh presentation_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Verdict (2026-10-14, mume-da/reds-ground): a stale test against the room data cache; fixed in the test.** The
test rewrites its made-up map's rooms in place (terrain, exits) after the captures, and asks
MapPresentation.boundary() again. Since fast rooms is on by default (`f0503e3b2`, 2026-10-10) every layout carries
the room data cache (RoomDataCache), which memoises boundary() and is forgotten only when the layout's, the overlay's
or Discovery's counts of change move, never on a hand writing a catalogue's rooms. In the @capture variant the windows
built room 0 for the three captures, so the memo answered room 0's north side as it stood before the rewrite (a cave's
rock), not the field's hedge; without --capture nothing had asked that side yet, which is why only the capture tier was
red. The game changes rooms through the catalogue's own paths; only the test writes `map.rooms` by hand. Fix: the test
drops the memo (`map.layout.data_cache = null`) where its in-place rewrites begin, with the reason; the rule is asked
afresh, nothing weakened.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 35f4956eb on mume-da/reds-ground (tests/presentation_smoke.gd)
Implemented: the memo dropped before the made-up map is rewritten in place.
Validation: `tests/run_all.sh --map=/home/aza/mume/adra.xml --no-cache presentation_smoke@capture` (xvfb, off screen):
before, the old test, FAIL ("A river's bank by a field is a hedge"); after, 1 of 1 passed. presentation_smoke (fast)
in the branch's gate.
Next action: none (test only).
Blockers / unverified: none.
