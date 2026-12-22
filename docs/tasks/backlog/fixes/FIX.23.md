---
id: "FIX.23"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.23"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2541-2547"
closed: "2026-11-02"
---

# FIX.23 Scrolling past a list's end scrolls the game

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2541 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2541–2547

- **FIX.23 Scrolling past a list's end scrolls the game** (F H · U H · I M · C S) *the user, live test 2026-10-03
  (release build of main 61e160a6 with the mapper 5b4d827d)*. When the mouse wheel reaches the end of a scrollable list
  (the account's character list, and likely every scrollable window: the transcript, the room card's lists, the
  inventory, shops), the wheel passes on to the game behind it, which scrolls and zooms the camera in or out. Expected:
  a wheel event over a panel or window is consumed there, at its end too (accept the event in the panel's
  gui_input / mouse filter STOP, so _unhandled_input never sees it). Check every ScrollContainer and the custom-drawn
  RoomList. Capture to come from the user.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
