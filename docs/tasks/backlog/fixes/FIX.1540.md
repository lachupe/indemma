---
id: "FIX.1540"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1540 — A profile's high view farther out than 400 comes back at 400
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2026-12-22

CameraController.saved_view() writes the high view's zoom as it stands (seen: 1661.53), restore_view() clamps it to 400.0, while the rig lets the map go out to 12000 (startup_watch.gd). So a profile changed or loaded again brings the camera nearer than it was left. Seen in tests/capture_console_smoke.gd: '#discovery keeps the view and every character setting' and '#discovery off leaves the view and the character settings as they were' (red on fix/crown-dots-1346 at 8029ebd071, 2026-12-22 11:11, and on merge/client-1222; both hold prep/afterbake-1222). The clamp is from before 2026-12-01. Not known: whether the test is red on main alone, and what sets 1661 in that run. Done when saving and restoring use one limit with one owner and capture_console_smoke is green.
