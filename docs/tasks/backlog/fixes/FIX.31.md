---
id: "FIX.31"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.31"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2608-2612"
closed: "2026-11-02"
---

# FIX.31 The air and the shadows tremble at sunrise and dusk

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2608 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2608–2612

- **FIX.31 The air and the shadows tremble at sunrise and dusk** (F H · U M · I M · C S) *the user, live test
  2026-10-03 (the same session; release build, NVIDIA, Forward+)*: while the sun is low the sky's light and the
  shadows flicker. Likely suspects: the sun's direction stepped per frame or per MUME tick instead of smoothly; shadow
  maps swimming at a low sun (cascade split or bias, the shadow camera's texel snapping); fog or sky colour re-set
  each frame. Check src/runtime/render/map_lighting.gd and the sky/sun code against the clock's updates.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
