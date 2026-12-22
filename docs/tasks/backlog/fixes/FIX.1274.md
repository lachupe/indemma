---
id: "FIX.1274"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No unwanted crystal clusters appear in Felak Barazinkheled (33) or similar dwarf halls"}
topic_plan: "self"
fast_check: "Focused prop/crystal placement rule test"
deep_check: "quick_gate.sh + bake + visual check"
landed: "9e300a2672d2 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 3e661500 (Antigravity subagent)", "day": "2026-12-19", "sha": "9e300a2672", "verdict": "land", "check": ["test_props_bake.py", "test_props_sky_layer.py"], "source": "reviewer's own transcript, Antigravity session 3e661500 (verdict PASS); it judged the diff of 9e300a2672, compared line by line on 2026-12-22", "landed": "9e300a2672d2 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["c53e824b44415fe14dcfbf107497ad16"]
stage: "shots"
stage_note: "waits for the picture from its request's camera, table picture-orders-1222.md"
---

# FIX.1274 — Crystal clusters still appear on floor in Felak Barazinkheled (33)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Unwanted crystal clusters no longer appear on the floor in Felak Barazinkheled (33) or similar dwarf halls.

Capture rooms: 33

## Validation

- Focused prop/crystal placement rule test
- `tools/quick_gate.sh --landing`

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

## Player request
- Request `c53e824b44415fe14dcfbf107497ad16` (2026-12-18T22:46:25.573Z, install `10947ad3`), rooms: Felak Barazinkheled (33)
  > I thought this crystals were gone

## Request picture

- `<keep>/finds/request-pictures/c53e824b44415fe14dcfbf107497ad16.webp` (Felak Barazinkheled (33))

## Independent review 2026-12-19 · 9e300a2672 · fresh reviewer 3e661500 (Antigravity subagent)

- reviewer: fresh reviewer 3e661500 (Antigravity subagent)
- day: 2026-12-19
- sha: 9e300a2672
- verdict: land
- check: test_props_bake.py, test_props_sky_layer.py
- source: reviewer's own transcript, Antigravity session 3e661500 (verdict PASS); it judged the diff of 9e300a2672, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request c53e824b44415fe14dcfbf107497ad16 (<keep>/finds/remote/records), room 33, camera pose 150.75:-4.72:5.1:16.5:20.9, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 9e300a2672d2 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests c53e824b44415fe14dcfbf107497ad16)
