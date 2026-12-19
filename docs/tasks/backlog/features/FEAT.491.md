---
id: "FEAT.491"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "feat-526-491 worker (Laptop stabilization)"
stage: "gate"
branch: "feat/526-491-info-window-1219@0deee6a01d"
stage_note: "handed over 2026-12-19, PLEASE LAND sent; gate passed on the laptop"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T19:01:48Z"}
---

# FEAT.491 — Transcript settings: show boards, show stat, show descriptions (off where the client shows them elsewhere)

## Goal and scope

The user, 2026-12-03 (exact words): "we need additional transcript setting
Show boards,
Show stat
Show descriptions
Things we can possibly remove, because we show them well somewhere else.

Per default: boards off, stats on, description off"

Settings > Log and Transcript gets tick boxes for kinds of MUME output the client shows elsewhere: board and news texts
(the reader, FEAT.467; viewed texts FIX.847), stat (the character sheet and the stat peek, FEAT.479), room descriptions
(the room panel). Off: the kind is left out of the Transcript (still in the session log file). Defaults: boards off, stat on,
descriptions off. One owner decides a line's kind (MMapper's packages and the console's channels already tell most of them);
the Transcript asks it. Until FEAT.467's reader exists, viewed texts stay in the Transcript whatever the box says, so nothing
is lost.

## Acceptance

- Three tick boxes with those defaults, kept per profile; each removes its kind from the Transcript at once.
- A hidden kind is still in the session log and still reaches its own window.

## Decisions and evidence

- 2026-12-19: taken by the FEAT.526/491 worker of Laptop stabilization; no "Release build" session or topic was live.
- 2026-12-19, the coordinator (Laptop stabilization), on the worker's recommendation: ship boards (off as shipped, per
  profile, a menu entry) and leave descriptions as they are; "Show stat" needs MMapper to mark a typed stat reply, filed
  as FEAT.679 (indemma-libs filter key `stat`), with no tick box on the client until then. ADR 0433 item 5.
- Boards and descriptions existed before this ticket (TranscriptFilter, Settings > Log and Transcript); boards shipped on.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: branch feat/526-491-info-window-1219
Implemented: boards and viewed texts off as shipped; the transcript section kept per profile (Settings scope character);
menu entry `view.transcript_boards`. The stat box is FEAT.679.
Validation: see the branch's hand-over (info_window_smoke, menu_smoke, log_settings_smoke on the test machine)
Next action: land with FEAT.526
Blockers / unverified: a player's earlier user-file choice of descriptions is not carried into the profile
