---
id: "FIX.139"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.139"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1323-1324"
closed: "2026-11-27"
---

# FIX.139 Innkeeper and guild actions hidden behind overflow

## Current triage

Implemented 2026-10-12 (d0bba858): the system strip is Account, Inventory, Info, Trading, Inn and Guild, greyed where the room has none (hud_lower_right_smoke). Needs the user's live-play check.

Newest 2026-10-11 live-play user request; no completion evidence inspected. Preserve separate issue and stated acceptance.

Evidence: ["TODO.md:1323 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1323–1324

- **FIX.139 Innkeeper and guild actions hidden behind overflow** *user report, live play, 2026-10-11*.
  Keep Innkeeper and Guild buttons directly visible in the system buttons list, rather than behind “...”.
