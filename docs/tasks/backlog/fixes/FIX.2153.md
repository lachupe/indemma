---
id: "FIX.2153"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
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

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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
