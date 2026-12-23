---
id: "FIX.1126"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
landed: "43dd80cfeb61 2026-12-22"
landed_work: "1565c3f21482"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["crowd_wells_smoke"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "43dd80cfeb61 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1126 --session=NAME)"
implementers: ["Big Stabilization"]
---

# FIX.1126 — figures_ground_smoke red at 7829: a goblin behind stands in the stairwell at rest (allowed in 0.2.1)
## Goal and scope

`figures_ground_smoke` is red on main: "a goblin in 7829 (behind) stands stairwell at rest, at 112.259033203125". A mob figure placed behind the body in 7829 (High in the Dark Mountains) stands in a stairwell instead of on the room's ground, although the furthest figure off the drawn ground is 0.000 at rest. Red in the map-tier records of ca67ec5aba (v0.2.0) and 028fef2d33 (v0.2.1); allowed by the user for both releases.

Fact and owner: where figures stand (`tools/facts.py who figure`).

## Acceptance

- No figure's spot at rest falls in a stairwell or other way shape; the placement rule decides it for every room, not a fix for 7829.
- `figures_ground_smoke` green on the map tier.

## Validation

`tests/crowd_wells_smoke.gd` (fast tier, the rule on a made-up map); `tests/figures_ground_smoke.gd` with `tools/figures_ground_probe.gd` (map tier); `tools/quick_gate.sh`. Fighters' places are FIX.1323.

## Decisions and evidence

Map-tier record of 028fef2d33: logs the scratch folder indemma-gate-3546350/main-map (survey at `tools/figures_ground_probe.gd:169`). Earlier reds: `<storage>/release-train/v020-maptier-reds-1211.md`.

## Handoff / resume

Updated: 2026-12-12 Europe/Berlin
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: find the root cause
Blockers / unverified: none

## Handoff 2026-12-21

Branch fix/1126-figure-off-stairs-1221 @ f05cddcae4, test only: tests/crowd_wells_smoke.gd, its .uid, tests/tiers.txt. The cause is already fixed on main by 1a16dba29e (Navigator.room_dressed() lays the crowd again when occupants.ground_view is not the window's view). FIX.1105 names the same fault (same line, room, figure and height) and closes with this ticket. Ran: Python tests test_tiers_declared, test_shared_helpers, test_uid_check, test_file_sizes, test_tools_conventions, test_gdlint_check, test_smokes_end_test, all exit 0. NOT run: every Godot check; the smoke has never been parsed or run. To run when Godot is free: (1) ./run.sh --headless --import; (2) tools/quick_gate.sh crowd_wells_smoke, expect green; (3) the red, never committed: sed -i '372s/ or occupants.ground_view != ports.map.window().view_of(id)//' src/runtime/app/navigator.gd, git diff must show that one line, tools/quick_gate.sh --no-cache crowd_wells_smoke, expect FAIL lines 'once the room is dressed nobody stands in a well' and no others; (4) put the condition back: git restore src/runtime/app/navigator.gd, git diff --exit-code, then (2) again; (5) tools/quick_gate.sh figures_ground_smoke --map=MAP, green on the map tier; (6) tools/quick_gate.sh --landing --add-test=crowd_wells_smoke. The Fixes: trailer goes on the last commit after that.

## Carried over from FIX.1105 (2026-12-21)

Capture rooms: 7829. Capture set-up: #mobs theory. Look from the south at the stairwell. Red since 9e6194950. Named check to keep: a new test mob_rest_off_stairs_smoke.gd (no mob at rest stands in a stairwell).

## Handoff 2026-12-21, after review

Branch now @ f468357443 (test only). Review's risk was real for small wells, by another cause than the depth score: the first figure goes to the free place nearest FIRST_DEPTH, the well's middle, but walker.doors_of() counts the way's mouth as a door, whose 1.5 clearance can cover a ladder's, trapdoor's or climb's whole well. Each room of crowd_wells_smoke now also keeps a 5 x 5 well in its middle; 'someone stands in a well' is asked only there (12 set-ups), 'nobody after dressing' at all 30. A Python copy of the placement found no miss at the middle well for 3, 10 and 30 figures, map and eyes, with the up and down mouths anywhere within 4.5 of the middle. In the red run the 12 middle set-ups must fail 'once the room is dressed nobody stands in a well'; the others may. The rest of the earlier hand-off note stands. No Godot check has run.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: crowd_wells_smoke
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
