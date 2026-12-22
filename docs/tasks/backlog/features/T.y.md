---
id: "T.y"
kind: "feature"
status: "done"
priority: "P1"
area: "tests/tooling"
legacy_id: "T.y"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5841-5848"
closed: "2026-11-02"
---

# T.y The ThinkPad crashed twice on 2026-10-07

## Current triage

Old ThinkPad shutdown cause unresolved; shared queue/thermal/import safeguards built, current machine limits must remain process contracts.

Evidence: ["TODO.md:5841 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5841–5848

- **T.y The ThinkPad crashed twice on 2026-10-07** while a worktree re-imported about a thousand new assets and three map
  tests ran right after (`--jobs=3`). Until the cause is known: import alone, tests `--jobs=1`. A logger of load,
  memory and temperature writes /home/db/mume/storage/perf/crash-watch-2026-10-07.log.
  Since the evening (the dev-speed report's measures 1 and 2, branch `slot-helper`): `tools/godot_slot.sh` queues first
  come first served, staggers the starts by 20 s, waits while a sensor is hot, allows one Godot under the
  `performance` profile and takes imports alone; the machine's limit is `.git/godot-slots/limit` (3);
  `tools/thermal_log.sh` logs every zone. archive: handovers/handover-2026-10-07/meshy-batch.md (git tag docs-archive-2026-10-21), "Machine". Open: the cause of the
  shutdowns is still not known; a session whose worktree has not merged main runs the old helper.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
