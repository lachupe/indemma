---
id: "FIX.4"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.4"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2466-2470"
closed: "2026-11-02"
---

# FIX.4 After rent the character is still shown

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2466 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2466–2470

- **FIX.4 After rent the character is still shown** (F H · U H · I M · C S). Done but for live play:
  MMapper's `game` in `MMapper.Session.State` (rented, quit, menu, playing) and the client's quiet
  state (CHANGELOG 2026-09-29). Left: check in play that modern MUME still prints the rent, camp
  rent and quit lines of the old logs, and that its `Account> ` prompt reaches MMapper at once
  (with a telnet GO-AHEAD); if it does not, the menu is only seen with the line after it.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
