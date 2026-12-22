---
id: "FIX.129"
kind: "fix"
status: "done"
priority: "P2"
area: "assets"
legacy_id: "FIX.129"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6045-6045"
closed: "2026-10-12"
---

# FIX.129 rider_combat_smoke red on main

## Current triage

Fixed 2026-10-12 (d0bba858): rider_combat_smoke green in the quick gate (7/7, adra.xml).

Rider combat stoop failure documented; reproduce current model/clip before threshold changes.

Evidence: ["TODO.md:6045 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6045–6045

- **FIX.129 rider_combat_smoke red on main**: "the rider stoops to one on foot: 0.17 rad". Owner: none yet.
