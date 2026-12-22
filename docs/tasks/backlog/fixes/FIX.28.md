---
id: "FIX.28"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.28"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2584-2586"
closed: "2026-11-02"
---

# FIX.28 No death animation for a rooster

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2584 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2584–2586

- **FIX.28 No death animation for a rooster** (F H · U M · I M · C S) *the user, live test 2026-10-03 (the same
  session)*: "I don't think I've seen rooster dying animation". Check whether small animals (birds) have a death in
  their model's clips or a fallback (fall over, fade), and whether MUME's death line for it reached the client.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
