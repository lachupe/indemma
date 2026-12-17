---
id: "FEAT.491"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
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

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after the UI package (the settings rows) and with FEAT.467
Blockers / unverified: none
