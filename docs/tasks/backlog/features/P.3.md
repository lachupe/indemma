---
id: "P.3"
kind: "feature"
status: "superseded"
priority: "P1"
area: "performance"
legacy_id: "P.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4743-4746"
closed: "2026-10-29"
---

# P.3 Room data on worker threads (B2)

## Current triage

Room-plan off-main work partially implemented by fast-rooms/RoomPlans; remaining room sides, tail, props/nodes overlap P19.

Evidence: ["TODO.md:4743 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4743–4746

- **P.3 Room data on worker threads (B2)** (F M · U M · I H · C L). A room costs 4-9 ms, built one
  per frame: 66-74 ms of streaming per open-country step, and 1.3-1.8 s to refill after a
  relocation; towns never catch up. Compute the resolve, boundaries, roads, relief and prop slots
  off the main thread, and only attach nodes on it. Medium-high risk.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
