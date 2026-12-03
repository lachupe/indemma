---
id: "FEAT.492"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.492 — Group manager window: core avatars, small bars, hidden, capacity, scale and where each card stands

## Goal and scope

The user, 2026-12-03 (exact words), answering Fable's question about a large group and a window at 1280x800: "for the group
we need a manager dialog window, where you can select who is shown and not.
You can setup how many may be shown as big avatar plus notification bar (core group)
Who will be shown as little hp, mana bars
Who eill not be shown.
And how much to show max.

New joiners are checked against max capacity.
User can set up capacity, scale and setup whete each card appears.
All in this one dialog."

Today GroupFrames decides the tiers by group size (up to 3 full, 4-5 compact, 6+ list) with pinned / auto / hidden per member
by right-click. One Group window replaces that choice: each member is core (a big avatar with its status row), small (thin HP
and mana bars), or hidden; the number of core places and the most shown are set there; a new joiner takes the first free
place within capacity, else small, else hidden; the cards' scale and where each card stands (the column, or placed) are set
there. Kept per profile (profile_group_frames.gd). The window area (ADR 0229) keeps windows clear of the cards as placed.

## Acceptance

- One window lists every member with core / small / hidden, the capacity numbers, scale and placement; changes show at once.
- A joiner beyond capacity does not grow the column; the window says where they went.
- Right-click on a frame opens the same window at that member.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after the UI package lands (group_frames.gd, the window area)
Blockers / unverified: none
