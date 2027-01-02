---
id: "FIX.2522"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ost-in-Edhil worker"
verification: {"visual": "From 13361 looking north and from above the bank reaches the side with no trench"}
topic_plan: "self"
fast_check: "tests.test_cave_shell_overhead"
deep_check: "tests.test_cave_shell_corners"
stage: "handed-over"
branch: "feat/edhil-dry-bank-0101@5921236edc"
worktree: "mume3d-edhil-silver"
stage_note: "for the next planned bake; gate red only for 101801 (MAPEDIT.1857)"
assignment: {"session": "dc73de77-bf43-56c9-b76a-2f66ea4efb29", "name": "Ost-in-Edhil worker", "machine": "archalpha", "worktree": "mume3d-edhil-silver", "branch": "feat/edhil-dry-bank-0101@5921236edc", "started": "2027-01-01T20:56:49Z"}
implementers: ["Ost-in-Edhil worker", "dc73de77-bf43-56c9-b76a-2f66ea4efb29"]
review: {"reviewer": "independent reviewer of FIX.2522 (fresh read-only agent of 2027-01-01; entered by the review round of 2027-01-02)", "model": "not named in the report", "day": "2027-01-01", "sha": "5921236edc", "verdict": "land", "check": ["test_cave_shell_overhead.py"], "remaining": "the look from 13361 and 13386 after the bake; pits stay where a mouth runs over solid rock or a dry room ends short of the side (none on the map today)", "source": "<storage>/topics/reviews-0102/2522-review.md (copy of <storage>/topics/edhil-1230/2522-review.md, moved to cold storage)", "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad"}
---

# FIX.2522 — The opening in the rock under a bridge digs a dry trench into the bank beside the water (13361)
## Goal and scope

Request: found in the look after the bake of FIX.2486 (bridges that look out over their water), 2027-01-01; no words of the user's.
Outcome: the bank over the dry cave 13385 reaches the side of bridge 13361 whole. The view over the water stays. Silverwork and water are not in it.
Depends on: FIX.2486 (landed).
Constraints: ADR 0617 decision 3 ("the rock between them stands a little way in under the bridge, with an upright bank under its edge"); the next
planned bake only; no list of rooms.

Fact and owner: `cave.water_past`, bake/cave_shell/rooms.py water_past(); the ground is laid by bake/cave_shell/mesh.py on_dry_banks()

## Acceptance

- From 13361 looking north and from above, the bank reaches the north side with no trench and no strip missing.
- The water of 13386 is seen past the rail as before; the grotto 13385 stays shut from it.
- Every cave without such a bridge keeps its rock.

## Validation

Capture rooms: 13361, 13386

tests.test_cave_shell_overhead (Mouths), tests.test_cave_shell_corners, tests.test_open_span_sides; a look in the baked game.

## Decisions and evidence

- Cause: the opening FIX.2486 cuts starts 1.0 under the bridge along the whole side, and the bed of the water beside it dug the ground there, also
  over the dry half, up to 4.1 deep. No water is drawn there, so it was a dry trench. Its checks asked only for closed rock.
- Mend: over the dry stretch the ground lies level, 0.05 under the bridge's underside, from the rock behind the opening to 0.3 past the side.
- Tried and dropped: starting the opening at the side itself there fills the trench, but rock rises over the bank and hides that half of the view.
- In memory on the real map (storage/topics/edhil-1230/gap_build.py, gap_down.py, gap_look.py): bank at -0.35 instead of -1.55 to -4.1, 0 holes, 0 folds.
  Of 700 looks from 13361 none falls into the trench (6 before); what the other looks meet is nearly the same.
- The new test fails without the rule and passes with it.
- Not cured: the small dark patch of the rock's top at the very corner (x 7.5 to 8), ordinary bank rock in its dark tone.

- Independent review, 2027-01-01, of 5921236edc (storage/topics/edhil-1230/2522-review.md): LAND. Left as known, none on the map today: a mouth over
  solid rock, or a dry room that ends short of the side, still leaves pits; the test covers one side and one dry room.

### What the bake does (bake rules 8.2 and 8.5)

- Wakes the cave shell, 7k (python3 -m bake.needs), and what reads its result. It asks for no bake of its own.
- Must stay equal: every other cave, all sides, ways, links and sights. Changes: the ground over the dry half of 13361's north side; the upper walls along
  that whole loop (z -40 to 28) are laid anew, moved by 0.28 at most, as their row count follows the tallest column. Expect both in a compare.

## Handoff / resume

Updated: 2027-01-01
Commit: feat/edhil-dry-bank-0101 @ 5921236edc
Implemented: the rule, its test, the fact row
Validation: the Python tests above pass. The landing gate on 5921236edc (storage/jobs/gate-edhil-bank.log) is red only in old_kit_smoke and
test_old_kit_list, room 101801, red on main too (MAPEDIT.1857)
Next action: the coordinator takes it into the next planned bake; then the look from 13361 north, from above and from 13386
Blockers / unverified: not baked, not seen in the game

## Track paused, 2027-01-02

The worker's session is archived. Nobody holds the look after the bake: three views, see docs/plan/ost-in-edhil-handover-0102.md. Merges cleanly with main as of today.

## Independent review 2027-01-01 · 5921236edc · independent reviewer of FIX.2522 (fresh read-only agent of 2027-01-01; entered by the review round of 2027-01-02)

- reviewer: independent reviewer of FIX.2522 (fresh read-only agent of 2027-01-01; entered by the review round of 2027-01-02)
- model: not named in the report
- day: 2027-01-01
- sha: 5921236edc
- verdict: land
- check: test_cave_shell_overhead.py
- remaining: the look from 13361 and 13386 after the bake; pits stay where a mouth runs over solid rock or a dry room ends short of the side (none on the map today)
- source: <storage>/topics/reviews-0102/2522-review.md (copy of <storage>/topics/edhil-1230/2522-review.md, moved to cold storage)
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad
