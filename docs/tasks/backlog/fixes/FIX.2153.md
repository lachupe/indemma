---
id: "FIX.2153"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "No rock spur stands past the end of the 13 short cave sides"}
topic_plan: "self"
fast_check: "cave shell smoke"
deep_check: "quick_gate --landing"
landed: "ac0fd947d9b6 2027-01-01"
landed_work: "e86bed2c3f62"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "closing reviewer", "model": "opus", "day": "2027-01-01", "sha": "b23d4ebf76", "verdict": "land", "check": ["test_side_kits.py"], "source": "<storage>/topics/bugfixing-1230/REVIEW-closing-0101.md", "landed": "ac0fd947d9b6 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.2153 — 13 short cave sides get rock spurs that stand about 2 past their end
## Goal and scope

Request: found by Bugfixing as a red of tests/test_side_small.py OwnStretch.test_the_shipped_sides_have_no_piece_past_their_stretch on the baked map:
13 sides stand in side_pieces.bin's past_stretch, all rest sides of caves.
Outcome: no piece of a side stands past its side's stretch.
Depends on: none.
Constraints: no opening into a built room gets lower or narrower; loose edges of the shell stay as they were.

Fact and owner: the stretch a side's pieces stand on (bake/side_pieces/side_frames.py rests()); find the owner before the change.

## Acceptance

- side_pieces' past_stretch is empty for these sides when the changed part is run on the kept bake's files.
- Sides that are within their stretch keep their pieces.

## Validation

`tests/test_side_small.py`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-31

Already cured: d3a74ae3a3 (spurs only at joins the side has) is in main and in fix/bugs-bake-1231; main's bake of 2026-12-30 has an empty past_stretch in side_pieces.bin (red runs of 12-30 had 13-14 sides). Nothing built here.

## Independent review 2026-12-31 · d3a74ae3a3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: d3a74ae3a3
- verdict: land
- check: test_side_small.py
- source: <storage>/topics/bugfixing-1230/review-336.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2027-01-01 · b23d4ebf76 · closing reviewer

- reviewer: closing reviewer
- model: opus
- day: 2027-01-01
- sha: b23d4ebf76
- verdict: land
- check: test_side_kits.py
- source: <storage>/topics/bugfixing-1230/REVIEW-closing-0101.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
