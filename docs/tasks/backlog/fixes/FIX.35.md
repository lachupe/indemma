---
id: "FIX.35"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.35"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2627-2634"
closed: "2026-10-12"
---

# FIX.35 Does looking around collect all six exits?

## Current triage

2026-10-03 check confirms collector requests all six listed directions, skips secret/known exits and stores empty answers; no implementation gap remains.

Evidence: ["TODO.md:2627", "FIX.27 storing empty exit responses"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2627–2634

- **FIX.35 Does looking around collect all six exits?** (F H · U L · I S · C S) *the user, 2026-10-03*: check that the
  collector's looks cover every exit a room has (n, e, s, w, u, d), not only the four flat ones or the ones already
  known, and that each answer is stored in data/world/exits.json. Read with FIX.27 (30 of 34 looks came back empty in
  the live test).
  **Checked 2026-10-03**: the collector asks every exit Room.Info lists in the order n, e, s, w, u, d, leaving out
  only the hidden ones (MUME's rules) and the ones already known; no room in the live test had an up or down exit
  (the Crown's "stairs up" is no exit on the map either). Each answer is filed in data/world/exits.json, now the
  empty ones too (FIX.27).
