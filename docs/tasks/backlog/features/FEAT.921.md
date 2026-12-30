---
id: "FEAT.921"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Performance tickets"
verification: {"scenario": "A performance report sent from Settings arrives with its frame records"}
topic_plan: "self"
fast_check: "run_report_smoke: records packed, redacted, bounded, uploaded after the report"
deep_check: "node --test in services/requests-worker, tests/test_finds_pull.py"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "handed-over"
branch: "feat/run-report-telemetry-1230@4dbae61f06"
worktree: "mume3d-under-body"
stage_note: "Reviewed LAND, gate passed; the server deploy is the user's step before the release"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "feat/run-report-telemetry-1230@4dbae61f06", "started": "2026-12-30T21:20:04Z"}
---

# FEAT.921 — The performance report carries the frame records
## Goal and scope

Request (the user, 2026-12-30, after playing on a Windows machine where the frame rate fell to about 10 after the New Orc Caves):
"How can I easilly sent us the logs? Report button? Extra attachment for the logs zip?", then "For now i just would like to
sent the graphics telemetry and info" and, to the proposal of attaching the frame records to the performance report, "Yes, please, build it".

Outcome: Settings › Profiles & Data › Send performance report… also sends the frame records of this run and the last ones
(`frames.jsonl`, `frames.history.jsonl` and the older file of each), beside the system and graphics details of FEAT.695.
Not included: console logs, chat, commands, character names, screenshots.
Depends on: FEAT.695 (the report), FEAT.363 (the server's picture route and bucket).
Constraints: ADR 0298 (privacy); the report itself keeps its 16 KiB limit; the attachment keeps the route's size cap.

Fact and owner: performance.run_report, `src/runtime/core/run_report.gd`; the records are packed by `src/runtime/core/run_telemetry.gd`.

## Acceptance

- The dialog says what is sent. Cancel sends nothing; the sharing choices stay as they are.
- The records go compressed after their report, at most 1 MB, whole lines, the newest kept, retried when offline.
- The server takes gzip only for a performance report and WebP only for a map request, and deletes both with the record.
- `tools/finds.py pull` stores the records before it deletes the report, and lets a report wait up to a day for them.

## Validation

`run_report_smoke`, `finds_share_smoke`, `request_picture_smoke`, `menu_smoke`, `dialog_size_smoke`, `tests/test_finds_pull.py`,
and the server's own tests (`node --test test/*.test.js` in `services/requests-worker`).

## Decisions and evidence

- Real records of the laptop and the desktop hold no file path and no name; lines holding a path are redacted all the same.
- Packing about 9.5 MB of real records takes 0.35 s on the desktop, on the background writer.
- The server needs a deploy, no migration. The deploy is the user's own step (services/requests-worker/README.md). Before it, the
  upload is refused with 415 and the report arrives without the records.

## Handoff / resume

Updated: 2026-12-30
Commit: branch feat/run-report-telemetry-1230
Implemented: game, server, puller, tests and documents
Next action: review, gate, handover; then the user deploys the server
Blockers / unverified: a real upload to the deployed server

## Note 2026-12-30

The user asked on 2026-12-30 that the coordinator (Orga) reminds them of the server deploy before the next release; asked on the board.
