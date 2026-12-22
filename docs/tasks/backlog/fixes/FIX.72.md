---
id: "FIX.72"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.72"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1813-1813"
closed: "2026-10-12"
---

# FIX.72

## Current triage

Live TODO retains an explicit completed history pointer; keep record searchable but exclude from active backlog.

Evidence: ["TODO.md:1813 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1813–1813

- **FIX.72** done 2026-10-04: the room panel names the place a room is drawn in (developer view); see docs/history/todo-done-2026-10.md
