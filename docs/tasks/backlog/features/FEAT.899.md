---
id: "FEAT.899"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI"
verification: {"scenario": "6 right-column buttons open their windows, dialog queries filter cleanly, News unread updates on read"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke,wave4_text_core_smoke,info_window_smoke"
deep_check: "landing gate + live check"
track: "UX & UI track"
review: {"reviewer": "indemma-reviewer agents (34b29989 core FEAT.899/FIX.2199, 4d75ad0e follow-ups & rebase through 7e9455dbba; identical code on 8456c26c09)", "model": "inherit", "day": "2026-12-29", "sha": "8456c26c0914", "verdict": "land", "check": ["wave4_dialogs_smoke", "wave4_text_core_smoke", "info_window_smoke", "login_dialog_smoke", "start_screen_smoke", "offline_world_smoke", "menu_smoke", "architecture_smoke"], "source": "storage/topics/ux-ui/review-899-phase2-1229.md", "topic": {}, "recorded_by": "140bbc14-855d-4f52-bd66-7b31a4632148"}
implementers: ["140bbc14-855d-4f52-bd66-7b31a4632148", "UX & UI"]
stage: "handed-over"
branch: "feat/899-ux-phase2-1229@8456c26c0914c88d17d6811157deef447ffee031"
worktree: "mume3d-lookup-right"
stage_note: "rebased onto 031bf3b53e, landing gate green (16/16 + 12/12 py), reviewed LAND; NO BAKE"
assignment: {"session": "140bbc14-855d-4f52-bd66-7b31a4632148", "name": "UX & UI", "machine": "archalpha", "worktree": "mume3d-lookup-right", "branch": "feat/899-ux-phase2-1229@8456c26c0914c88d17d6811157deef447ffee031", "started": "2026-12-29T15:49:03Z"}
---

# FEAT.899 — Trim right column to 6 window buttons, sync News unread on read, and filter dialog queries
## Goal and scope

Request: the user, 2026-12-29 (UX & UI Phase 2):
- Right column (13 -> 6 buttons): "Agreed, this looked unusable"
- Auto-commands & dialog-button output filtering: "1 Yes, this is already fixed, i guess" (keep FEAT.874; treat dialog-button queries like quiet UI reads, while typed commands stay in Transcript)
- News unread count: "1 Mmm, but when the user reads something, the number changes. This needs to be updated. Commands are allowed."
- Order: "1" (run a short read-only live probe with Idwar first, then build Phase 2 + any live bugs found in one branch).

Outcome:
1. Collapse `SideColumn` from 13 buttons down to 6 window-level buttons: `Comms`, `Group`, `News` (News, Justice, FAQ, Help, Maps, Weather), `People` (Who, Where, Whois), `Journal` (Quests, Achievements), and `Field` (Track, Locate, Scout).
2. Keep `FEAT.874` (`ADR 0565`) for background auto-commands; route dialog-button queries so replies stay out of Log and follow `AutoFilter.transcript_shown()` in Transcript, while typed commands keep their replies in Transcript.
3. Keep passive login unread detection and update unread counts (`News`, `Justice`, `FAQ`, badge, `UnreadBanner`) whenever a post is read, sending a quiet check/refresh command when needed (finishing `FIX.2199`).
4. Fix any bugs found during the 2026-12-29 live probe with Idwar (including the weather map bug).

Depends on: FEAT.895 (`feat/lookup-window-right-1229`), FIX.2237 (`fix/ux-open-tickets-1229`).
Constraints: ADR 0595, ADR 0593, ADR 0565, ADR 0433. Check file claims on `console_panel.gd` (`fix/2290-2293-auto-answers-1229`) before editing.

Fact and owner: `hud-and-input`, `session-and-protocol` (UX & UI track).

## Acceptance

- `SideColumn` shows exactly 6 window-level buttons (`Comms`, `Group`, `News`, `People`, `Journal`, `Field`), each opening its window/tab group with a clear icon and tooltip.
- Replies triggered by clicking a dialog/toolbox button stay out of Log and obey `AutoFilter.transcript_shown()` in Transcript; typed commands always keep their replies in Transcript.
- Reading a post (by click, number, or `news next`), catching up, or quitting a paged unread list updates `global_unread`, the News badge, and `UnreadBanner` accurately (refresh/check command sent quietly when allowed and needed).
- Weather and map commands work cleanly inside `GlobalReaderWindow` based on live MUME replies.

## Validation

- `wave4_dialogs_smoke`, `wave4_text_core_smoke`, `info_window_smoke`, `hud_smoke`, `hud_corners_smoke`, `auto_transcript_smoke`.
- Landing gate (`quick_gate.sh --landing`) and independent review.
- Live read-only probe with Idwar before building (`storage/topics/ux-ui/live-probe-2026-12-29.md`) and screenshot look for the new 6-button right column.

## Decisions and evidence

Recorded in ADR 0595 (2026-12-29). Code audit pending in `storage/topics/ux-ui/phase2-audit-1229.md`.

## Handoff / resume

Updated: 2026-12-29
Commit: none yet (waiting on live probe + coordinator landing of FEAT.895 / FIX.2237)
Implemented: ticket and ADR 0595 filed; audit and live probe in progress.
Validation: pending.
Next action: finish live probe with Idwar and `phase2-audit-1229.md`, then implement on one branch off updated `main`.
Blockers / unverified: live probe waiting on Arch `godot_slot.sh` queue.

## Independent review 2026-12-29 · 8456c26c0914 · indemma-reviewer agents (34b29989 core FEAT.899/FIX.2199, 4d75ad0e follow-ups & rebase through 7e9455dbba; identical code on 8456c26c09)

- reviewer: indemma-reviewer agents (34b29989 core FEAT.899/FIX.2199, 4d75ad0e follow-ups & rebase through 7e9455dbba; identical code on 8456c26c09)
- model: inherit
- day: 2026-12-29
- sha: 8456c26c0914
- verdict: land
- check: wave4_dialogs_smoke, wave4_text_core_smoke, info_window_smoke, login_dialog_smoke, start_screen_smoke, offline_world_smoke, menu_smoke, architecture_smoke
- source: storage/topics/ux-ui/review-899-phase2-1229.md
- recorded_by: 140bbc14-855d-4f52-bd66-7b31a4632148
