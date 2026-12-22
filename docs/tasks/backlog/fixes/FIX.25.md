---
id: "FIX.25"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.25"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2554-2559"
closed: "2026-11-02"
---

# FIX.25 Play stuck behind MUME's pager

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2554 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2554–2559

- **FIX.25 Play stuck behind MUME's pager** (F H · U H · I H · C S) *the user, live test 2026-10-03 (the same session as
  FIX.23/24)*: after clicking Play, MUME's pager (the account list's "More", see 11.9's live-test note) held the next
  step; the account window stayed up until the user pressed Enter in the game's command line. Expected: a pager open
  when Play is pressed is answered (or quit) first, so the choice goes through, and the account window closes when the
  game starts (on MUME's first room or the character's prompt, not on a timer). Likely the same root as 11.9's list
  needing Refresh and More: the account menu's pager is left open. Capture to come from the user.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
