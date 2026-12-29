# 0595 — Six right-column window buttons, quiet dialog queries, and live unread News counts
Status: accepted
Date: 2026-12-29   Decided by: the user
Tags: hud, windows, log, transcript, ui   Tickets: FEAT.899, FEAT.877, FEAT.874, FIX.2199

## Evidence
The user, 2026-12-29, during Phase 2 UX & UI review:
- On collapsing the 13 vertical right-edge buttons (`SideColumn`) to 6 window-level buttons:
  > "Agreed, this looked unusable"
- On keeping FEAT.874 for background auto-commands and making dialog-button queries quiet (out of Log, and out of Transcript under the same switch while typed commands stay in Transcript):
  > "1 Yes, this is already fixed, i guess"
- On keeping passive login unread detection and updating unread News counts when a post is read (refresh/check commands allowed):
  > "1 Mmm, but when the user reads something, the number changes. This needs to be updated. Commands are allowed."
- On live verification order:
  > "1" (run a short read-only live probe with Idwar first before building Phase 2).

## Context
After FEAT.877, the lower-right `SideColumn` grew to 13 vertical icon buttons (`Who`, `Where`, `Whois`, `Comms`, `Group`, `Quests`, `Achievements`, `News`, `Maps`, `Weather`, `Track`, `Locate`, `Scout`) — 8 opening tabs of the same lookup window and 3 opening tabs of `GlobalReaderWindow`. Meanwhile, dialog-button queries sent ordinary commands whose replies could spill into Log and always appeared in Transcript, and `FIX.2199` left unread News count drift when reading posts (e.g., `news next` followed by another post).

## Decision
1. **Six window-level buttons in `SideColumn`:** Collapse the 13 vertical buttons down to `Comms`, `Group`, `News` (News, Justice, FAQ, Help, Maps, Weather), `People` (Who, Where, Whois), `Journal` (Quests, Achievements), and `Field` (Track, Locate, Scout). Keep the 9 bottom-row `SystemButtons` as they are.
2. **Quiet dialog-button queries:** Keep FEAT.874 (ADR 0565) as-is for background automatic commands. Queries started by clicking a dialog/toolbox button stay out of the Log and follow the same Transcript visibility switch (`AutoFilter.transcript_shown()`) as automatic commands; commands typed by the player always keep their replies in the Transcript.
3. **Live unread News counts:** Keep passive login unread detection and update the displayed unread count (`News`, `Justice`, `FAQ`, badge, and `UnreadBanner`) whenever the user reads a post. Sending a quiet check/refresh command when needed to stay in sync with MUME is allowed.

## Why
13 vertical buttons beside 9 bottom-row icons crowded the right edge and duplicated tabs of the same two windows. Matching dialog-button filtering to FEAT.874 avoids noisy Log/Transcript output from UI clicks without hiding typed commands. Updating News unread counts on read keeps the badge truthful across sessions and fixes FIX.2199.

## Consequences
Revises FEAT.877's 13-button `SideColumn` layout. Extends ADR 0565 (FEAT.874) to dialog-button queries. Finishes FIX.2199's live unread count edge cases. Exact MUME replies for weather, maps, News, and smaller dialogs are verified first in a read-only live probe with Idwar before building `FEAT.899`.

## Sources
FEAT.899, FEAT.877, FEAT.874, FEAT.895, FIX.2199, ADR 0565, ADR 0593.
