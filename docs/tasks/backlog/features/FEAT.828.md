---
id: "FEAT.828"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "Communications window"
verification: {"scenario": "Pinned Communications stays through Escape and a restart, half transparent at its place"}
topic_plan: "self"
fast_check: "comms_window_move_smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Communications window"]
stage: "in-progress"
branch: "fix/comms-window-moves-1227"
worktree: "mume3d"
assignment: {"session": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "name": "Communications window", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/comms-window-moves-1227", "started": "2026-12-27T13:14:53Z"}
---

# FEAT.828 — Communications can stay on screen, half transparent, where the player puts it
## Goal and scope

Request (the user, 2026-12-27, passing on another player's suggestion): "make comms panel possible to set it "permanent", place somewhere as half transparent."
Outcome: the player pins Communications: it stays where they put it, half transparent, while they play.

## Acceptance

- A pin on the window's head turns it on and off; pinned state, place and size are kept between starts.
- Pinned: Escape and Close dialog pass it by, it takes no key focus until its reply line is clicked, and it is half transparent with readable text; under the pointer it is solid.
- Unpinned it behaves as now.
- Its controls fold away while pinned and not under the pointer, so that the lines have the room.

## Validation

A smoke: pin, Escape, restart, unpin; a picture for the user before it lands (first visible change).

## Decisions and evidence

Builds on FIX.2072 (the window moves), branch fix/comms-window-moves-1227. The folding of the controls and "solid under the pointer" are the session's choice, easy to change.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FIX.2072, on top of its branch
Blockers / unverified: none
