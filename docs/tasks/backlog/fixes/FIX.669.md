---
id: "FIX.669"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "b1114585f423 2026-12-04"
stage: "shots"
stage_note: "Proof deferred: native core required; runs on the test machine. town_sides_smoke timed out at 900 s in the shots session; no completed proof. Record-only handoff; no rerun."
---

# FIX.669 — town_sides_smoke: lids missing or wrong at 11905, 1983, 2044, 1389
## Goal and scope

tests/town_sides_smoke.gd fails 4 checks on main 386d411a5 as well (not from branch fix/round-1):
"The lid of <id>, once lifted off its walls by a wall beside or stretched under it, was measured" for 11905, 1983, 2044, 1389.
Likely cause: the test (lines ~233-248) shows each room's neighbour in a window of its own and calls measure_lids(), which
keeps RoofFit.measure() results (tests/roof_fit.gd) keyed by "anchor"; no lid with anchor == id comes back, so either the
lid is no longer built (lid or building changed since FIX.101) or RoofFit now reports a different anchor room for it.
Those four lines print KNOWN FIX.669 and no longer fail; any other room still fails.

## Acceptance

- The lids of 11905, 1983, 2044, 1389 are built and measured with the right anchor; the KNOWN FIX.669 branch in tests/town_sides_smoke.gd is removed.

## Validation

tests/run_all.sh --no-cache town_sides_smoke

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

### Slice lane5a (2026-12-03, branch fix/lane5a-towns): the test was wrong, not the code

Read on the 2026-11-25 map with the shipped layers (a headless probe, each room shown from a room beside it as the test did):
- 11905 Small Wooden Shack now carries a hand's house model (`Small_Cabin.glb`): its lid is the model (`covering` "turf"),
  which `RoofFit.measure()` skips by design (no lid over walls to sit on).
- 1983 In a Tree House, 2044 A Hut and 1389 Hay Storage are each a house drawn as an instance of its own
  (`space:house-1983`, `-2044`, `-1389`): no room stands beside them in their frame, and their lid stands only over the
  body inside, where it is taken off. The situation FIX.101 fixed (a lid lifted by a wall beside or stretched under it)
  cannot arise there, so nothing with anchor == id is measured.
The four ids were map state (AGENTS.md principle 2). The test's pinned list, its window-of-its-own loop and the KNOWN
FIX.669 branch are removed; the rule stays where it was always held, `lid_checks()`: every lid the towns' windows build
sits on its walls and over its rooms. No code change.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no room picture can show this: the ask is a test's pinned list (town_sides_smoke); with the body inside, the lids of 11905, 1983 and 1389 are taken off by design (all their pictures show the rooms open from above), and 2044 has no pictures
Missing view: none: prove by tests/town_sides_smoke.gd on main

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no room picture can show this: the ask is the test's pinned list in town_sides_smoke (lids measured for 11905, 1983, 2044, 1389). All 12 pictures are night shots with the body inside, so each room is open from above with its lid taken off by design (11905 gated yard by the Hoarwell, 1983 tree-house floor with a trapdoor, 1389 hay store with sacks). 2044 has no pictures.
Missing view: none: prove with tests/town_sides_smoke.gd on main (lid_checks green, no pinned ids, no KNOWN FIX.669 branch)
