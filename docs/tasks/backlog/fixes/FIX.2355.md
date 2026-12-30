---
id: "FIX.2355"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A long Route run and its stop, then a third-person run across the screen"}
topic_plan: "self"
fast_check: "travel_zoom_smoke"
deep_check: "third_person_camera_smoke"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
landed: "cc957c354044 2026-12-30"
landed_work: "3b51652d2659"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3b51652d2659", "verdict": "land", "check": ["travel_zoom_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-zoom.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "cc957c354044 2026-12-30"}
stage: "live"
stage_note: "Missing to close: the rest of the work: none; camera unclear: the text of FIX.2355 names MAPEDIT.1686; say whose request it is with task_index.py set FIX.2355 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 A long Route run and its stop, then a third-person run across the screen"
---

# FIX.2355 — The camera zooms out too far and too fast while walking (Route up to 69, Two heights at 59 a second)
## Goal and scope

Request: MAPEDIT.1686, second half: the camera "still sometimes zooms out too far and too fast". 45 and 30 a second are Hardening's numbers.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A walk in the Route view opens to 45 at most, and every moving view changes size by at most 30 a second, out and back.
- Third person keeps its own reach (36 to 54 as made); wheel and resting heights stay as they are.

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

## Note 2026-12-29

Split from MAPEDIT.1686 (its second half); the running ahead is cured there. Waits for the user: Route at most 45, at half the speed? (recommended yes). Numbers: storage/tmp/hardening/review-cam.md finding 3

## Note 2026-12-29

Review of cc957c3540: HOLD, third person was capped at 45 too; corrected in 3b51652d26 (45 is the route's alone). The user reported too far and too fast (MAPEDIT.1686) and has not confirmed 45 and 30 a second: they are Hardening's numbers.

## Independent review 2026-12-29 · 3b51652d2659 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3b51652d2659
- verdict: land
- check: travel_zoom_smoke
- remaining: none
- source: storage/tmp/hardening/review-zoom.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
