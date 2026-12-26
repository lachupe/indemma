---
id: "FIX.1895"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"scenario": "no stretch of water rises along its course in the whole-map count; the stream at 118797 falls all the way after the bake"}
topic_plan: "self"
fast_check: "python3 tests/test_water_direction.py"
deep_check: "python3 tools/uphill_water.py on the next kept bake"
implementers: ["Bugfixing laptop", "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0"]
stage: "in-progress"
branch: "claude/fix-1895-1890-water-course-fa5a6d"
worktree: "perf-outdoor-shaders-1226-8df02f"
assignment: {"session": "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-outdoor-shaders-1226-8df02f", "branch": "claude/fix-1895-1890-water-course-fa5a6d", "started": "2026-12-26T18:06:47Z"}
---

# FIX.1895 — Water runs uphill where no flow fact says which way it goes, the stream at 118794 by 5.9
## Goal and scope

Request: the orchestrating session, 2026-12-26, after the climb from 118795 to 118794 was found under FIX.1845: "water that climbs 5.9 from 118795 (17.05) to 118794 (22.98) is a fault on any reading"; count the whole map and file it. Not words of the user.
Outcome: water nowhere rises along its course. Every stretch of water gets a direction (from the map's flow facts, or from the words where there is none) before any pass lets a level down, and the passes follow that direction instead of reading the higher room as upstream. Rivers come down, banks are not raised into aqueducts. Excluded: hand heights set room by room.
Depends on: nothing. FIX.1845's build of the stream at 118814 depends on this ticket: it needs a direction for that stream.
Constraints: ADR 0033 (the user: "If we only raise the banks, we will get aqueduct style rooms surrounding rivers. Rivers must be dropped, where they overflow."); ADR 0050 (water levels are carved first).

Fact and owner: to be named at pickup (`tools/facts.py who bake/land/bank_levels.py`); the flow direction of water with no FLOW exit has no owner today: "new: water.direction".

## Acceptance

- The whole map is counted by one written rule, before and after: water rooms within 0.3 of each other as one stretch, a stretch with 2 or more water neighbours outside it, all higher by more than 0.3. Each one left is named as a real end of water or with its cause.
- By the words the stream 118770, 118771, 118772, 118797, 118795, 118794, 118798, 118819, 118820, 118787 falls all the way, with no fall that no words name.
- The pairs with a FLOW fact still rise nowhere by more than 0.3.
- A rule test on a made-up stream with no FLOW exit is red before and green after.

## Validation

A rule test on a made-up map, then the count over the whole map. Visual: the stream at 118797 after the bake that builds it.

## Decisions and evidence

Kept bake 20261226-023043, read only, 2026-12-26:

| Count | Value |
|---|---|
| FLOW pairs rising by more than 0.3, before the plane solve and after | 0 of 989 |
| Water exit pairs with no flow fact | 1265 of 2258 |
| Stretches water must climb out of by more than 0.3, final levels | 61 (48 with no flow fact) |
| Of those, climbing out by more than 1 | 18 |
| Of the 61, already there at entry to the plane solve | 57 (3 made after it, 1 deepened) |

The 61 is a lower bound and some may be real ends of water.

Cause: where there is no flow fact, `bank_levels()` (`orig[n] <= orig[k]`) and `step_rivers()` (`level[b] > level[a]`) read the higher room as upstream, so a rise that is already there is never seen.

The stream of 118771: levels entering the plane solve 27.59 25.19 22.80 20.39 20.39 22.98 18.19 17.88 17.88 16.64 (climbs 2.6 at 118794). Final 118797 and 118795 are 17.05, so it climbs 5.9: `step_rivers()` put 118797 0.1 under its land neighbour 118814 (solved floor 17.16), took 118795 along as joined at the same level, and left 118794 as upstream because it was higher.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Count and cause, 2026-12-26 (kept bake 20261226-023043, read only)

Fault: the map's water climbs along its course. 'The water never rises downstream' holds on the 989 FLOW pairs (0 rise by more than 0.3, before the plane solve and after). 1265 of 2258 water exit pairs have no flow fact; there every pass reads the higher room as upstream (bank_levels(): orig[n] <= orig[k]; step_rivers(): level[b] > level[a]), so a rise that is already there is never seen. Count, a lower bound that needs no direction (water rooms within 0.3 as one stretch, with 2 or more water neighbours outside it, all higher by more than 0.3): 61 stretches in the final levels, 48 with no flow fact, 18 climbing out by more than 1. Some may be real ends of water. 57 stand at entry to the plane solve, 3 are made after it, 1 is deepened by it. The stream of 118771: by the words it runs 118770, 118771, 118772, 118797, 118795, 118794, 118798, 118819, 118820, 118787. Levels entering the plane solve: 27.59 25.19 22.80 20.39 20.39 22.98 18.19 17.88 17.88 16.64 (already climbs 2.6 at 118794). Final: 118797 and 118795 are 17.05, so it climbs 5.9. step_rivers() put 118797 0.1 under its land neighbour 118814 (solved floor 17.16), took 118795 along as joined at the same level, and left 118794 as 'upstream' because it was higher.

## Banks that do not rise to it, 2026-12-26 (FIX.1842's cure)

The plane solve raises no bank to a water that stands over a stretch with no FLOW exit saying it feeds it (room_planes.water_over_low_spots(), fact water.over_low_spot). On the kept bake: 125 water rooms, 416 bank rows of 348 dry rooms, among them 118799 at 118794. This costs 11 of 36 rooms FIX.1842 would cure: 100982, 118799, 14024, 14066, 14546, 14604, 14608, 14612, 14899, 16310, 16380. Both sides of a low spot yield, the true upstream one too, because nothing says which is which: with a direction for these stretches, only the wrong side yields.
