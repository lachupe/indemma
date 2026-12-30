---
id: "FIX.2370"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A shut gate hung from its other side has the size and height of the hinge side"}
topic_plan: "self"
fast_check: "gate_unknown_beyond_smoke"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "a3531d886330 2026-12-30"
landed_work: "20e4c526b1bc"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "a3531d886330", "verdict": "land", "check": ["gate_unknown_beyond_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-177.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "a3531d886330 2026-12-30"}
stage: "live"
stage_note: "Missing to close: a review of what landed (2 commit(s) with changes after the judged a3531d886330); camera unclear: the text of FIX.2370 names MAPEDIT.1768; say whose request it is with task_index.py set FIX.2370 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 A shut gate hung from its other side has the size and height of the hinge side"
---

# FIX.2370 — A shut gate hung from its other side stands in the wrong size or height
## Goal and scope

Request: House kit partner, proofread pass 5B of main df6f5363f5, 2026-12-30 (HKP-P5B-1 and 2). A follow-up of MAPEDIT.1768.
Since 2222124ed5 the other face of a shut gate or door hangs its leaf while the room of the hinge face is not drawn.
`WayObject.hinge_frame()` (src/runtime/rooms/way_object.gd:187) leaves out the ratio of the two rooms' scales and sets the height to 0.
Reported counts, to be counted again: 11 shut ways get a leaf of the wrong size (105465:north 3.0 times, 110582:east 1.98 times,
117674:south 0.33 times); 30 stand more than 0.05 m too high or low (101339:north 4.6 m, 114194:west 2.3 m, 27 in Bree by 0.3 m).
Outcome: a leaf hung from the other side stands where, and as large as, the hinge face would hang it.

## Acceptance

- For every shut way of two faces the leaf hung from the other face has the hinge face's size and foot height; counted before and after.
- A check in tests/gate_unknown_beyond_smoke.gd is red before the cure, with one case of size and one of height.
- MAPEDIT.1768's own case (the East Gate of Bree) stays as it is. HKP-P5B-2 (way_object.gd:1744-1754, 1828) is judged: cured or shown harmless.
- Capture rooms: 105465, 110582, 101339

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

## Decisions and evidence

30 Dec: cure on fix/2370-hinge-frame-1230 @ a3531d8863, no bake. Census in the game of 560 ways, wrong before / after: size 14 / 2, height 7 / 0, place 60 / 18 (up to 1.75 m). Left: boulder 118891 east and thicket 113321 east take the near room's opening. Review 177 under way.

## Independent review 2026-12-30 · a3531d886330 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: a3531d886330
- verdict: land
- check: gate_unknown_beyond_smoke
- source: storage/topics/bugfixing-1224b/review-independent-177.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
