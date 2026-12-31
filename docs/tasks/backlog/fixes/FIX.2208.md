---
id: "FIX.2208"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "lid_height_map_smoke measures a named house by its own walls and roof, and a floating one is still red"}
topic_plan: "self"
fast_check: "lid_height_map_smoke great_house_group_smoke"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing worker (Sonnet)", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "c6f6974a5cec 2026-12-31"
review: {"reviewer": "Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "9bcb438582f3", "verdict": "land", "check": ["lid_height_map_smoke"], "source": "storage/topics/bugfixing-1230/review-304.md", "held_by": ["Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)"], "answers": "the hold at fb886824cf: the measure takes the walls along the roof's edge, no chimney; 68 of 68 real models with the roof lifted by 1.0 are told; built on FIX.2392's tower part", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "c6f6974a5cec 2026-12-31"}
stage: "live"
stage_note: "Missing to close: a review of what landed (10 commit(s) with changes after the judged 9bcb438582f3) \u00b7 planned: scenario \u00b7 lid_height_map_smoke measures a named house by its own walls and roof, and a floating one is still red"
---

# FIX.2208 — The Mayor's Office 2217: the roof stands 1.44 above its walls
## Goal and scope

lid_height_map_smoke. 2217 is squeezed to half a cell (MAPEDIT.289, 290) and wears the named model great-house.json; lid_placement.gd keeps a named model at full scale while the walls shrink. Whether a player sees the gap is not known: look first. No bake expected.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- A picture shows what is seen today, before any change.
- The roof meets the walls of 2217, 110143 and 2219, by a rule for named models in squeezed rooms.
- lid_height_map_smoke and great_house_group_smoke are green. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

lid_height_map_smoke, great_house_group_smoke; pictures of the house.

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

28 Dec: looked at from four sides and from inside (2208-sheet.png): no gap; the great house stands on its own walls and the smoke measures a general eave height instead (2208-findings.md). Proposal to the user: measure a named house by its own walls and eaves. Seen beside it: torn stone trim inside 2217 and 110143, see FIX.1469.

## Decision 2026-12-30 (the user)

Asked: 'May I change the test so that it measures a finished house model by its own walls and roof?' (1 measure by its own walls and roof, 2 shrink the house). The user: '1'. So lid_height_map_smoke measures a named model's own eaves over its own walls; ordinary lids stay as they are, the tolerance stays, a named model whose roof floats must still go red (a red proof in the test). No bake.

## Independent review 2026-12-30 · fb886824cfb1 · Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)

- reviewer: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: fb886824cfb1
- verdict: hold
- check: lid_height_map_smoke
- remaining: the measure takes chimneys for walls: a lifted roof of 15 of 72 models stays green; 101440 is FIX.2392's
- source: storage/topics/bugfixing-1230/review-304.md
- holders: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Independent review 2026-12-30 · 9bcb438582f3 · Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)

- reviewer: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 9bcb438582f3
- verdict: land
- check: lid_height_map_smoke
- source: storage/topics/bugfixing-1230/review-304.md
- held_by: Opus reviewer a1aa2ddd42fb4d5f8 (independent, read only)
- answers: the hold at fb886824cf: the measure takes the walls along the roof's edge, no chimney; 68 of 68 real models with the roof lifted by 1.0 are told; built on FIX.2392's tower part
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
