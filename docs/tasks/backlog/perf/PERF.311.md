---
id: "PERF.311"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Online, standing still in an empty room before any fight, the pacing is clear and the waiting scene fills"}
topic_plan: "self"
fast_check: "prioritize_play cases with the client's own readers, red before"
deep_check: "stand-in arrivals at laptop frame times, before and after"
track: "Bugfixing"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-30", "sha": "35283c000818", "verdict": "land", "check": ["frame_budget_smoke"], "source": "<storage>/topics/bugfixing-1230/review-319.md", "held_by": ["Reviews (Antigravity)"], "answers": "Round 1 hold met: RoomChars.await_list()/forget() wired into SessionReaders.forget() (LEFT_GAME, IN_VOID, LINK_DOWN), on_link_state, and vitals.character_switched; frame_budget_smoke covers vitals-before-Set and same-room ROOM_INFO across all three paths.", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "perf/311-quiet-known-1230@35283c0008"
worktree: "mume3d-bf-964"
stage_note: "gate passed, PLEASE LAND sent; the measured number is still to take"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-964", "branch": "perf/311-quiet-known-1230@35283c0008", "started": "2026-12-30T23:10:05Z"}
---

# PERF.311 — Quiet play counts as unknown, so the 30 fps fill and the claimed turns almost never switch on
## Goal and scope

Request: found on 2026-12-30 while measuring PERF.308 for the user, who asked: "Would be interesting to see, how much speed up this one
gives. The forced fps drop to 30. Sort of adaptive frame rate with async loading". The user's decision it keeps from working (ADR 0601,
2026-12-29): "let the whole rest budget go into filling the scene", "This should be automatic".
Outcome: standing still online with nobody hostile and no fight counts as quiet also before the first fight and in an empty room.

Cause: `MapExplorer.prioritize_play` calls the moment known only when `enemy_here`, `room_fight` and `fighting` have all been said.
- `fighting` is said only once Char.Vitals has carried `opponent`; in the laptop's record that is after the session's first fight.
- `enemy_here` and `room_fight` stay unsaid while the occupants list is empty (`ActionFacts.gather`), so an empty room is unknown for good.
  `RoomChars._set_seen` already tells a list that came empty from one that has not come.
In "unknown" the reason is not "clear": no 33 ms frame, no claimed turn past the deadline, 4 ms at most, target 12 ms.

Fact and owner: `frame.stream_slice`, `src/runtime/core/frame_budget.gd:stream_slice`

## Acceptance

- Online, vitals said, no opponent ever named, Room.Chars.Set received and empty: the pacing is "clear".
- The same with a friendly occupant and no fight yet: "clear".
- Before Room.Chars.Set for the room, or before any vitals: still "unknown". An enemy, a fight, traffic and a backlog keep their allowances.
- The button rules that read ActionFacts do not change: a fact nobody said still blocks nothing.

## Validation

Fast: those cases against the client's own readers, red before.
Deep: arrive in the Grey Havens, Bree and Rivendell on the stand-in with laptop frame times; everything visible is built within a minute.

## Decisions and evidence

- Laptop record 2026-12-28 to 29 (`<storage>/topics/laptop-1228/slow-build-1229/frames.history*.jsonl`): of 1239 online rows, 26 have all three
  facts said and no fight (2 %), 72 are fights, 1141 lack at least one. Some of those are login screens. Recorded before PERF.308; the rule
  for "known" is older (e733b84f7e) and unchanged.
- The 221 s Grey Havens build lies in the 26 rows, after a fight, so PERF.308's cause stands for it.
- Measured on the test machine, headless, 25 ms of other work a frame, all of it before building starts (the hard case): `<storage>/perf/fill-ab-1230/round1/results.txt`.
  With `known` taken from the vitals alone all three places stood after 21, 26 and 17 s. On today's code and on the code before PERF.308 none
  stood after 60 s: the waiting rooms had not gone down at all in two of them. One run each. The laptop's real frames are milder: Bree took 3 to 32 s there.

## Handoff / resume

Updated: 2026-12-30
Implemented: nothing yet
Validation: none
Next action: any performance session may take it (the user, 2026-12-30: "handover aleftovers if some left to performance tickets, as a ticket").
Before PERF.309, whose turns depend on quiet play. `known` needs: vitals said, and Room.Chars.Set received for this room.
Blockers / unverified:
- Not measured: what the 30 fps drop adds by itself, and a milder frame with part of the work after the building. Ready to run:
  `<storage>/perf/fill-ab-1230/run.sh` with KINDS="quiet-mild new-mild oldquiet-mild oldquiet-hard" (the names need `-`, not `_`: change
  `${kind##*_}` to `${kind##*-}`), in a detached worktree at 882021c157 named as in the script, about 6 minutes a kind.
- The test's frames were about 40 ms while filling, over the 33 ms aimed at: which queue overruns is not known.

## Independent review 2026-12-30 · 7cdac3d9e1f7 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-30
- sha: 7cdac3d9e1f7
- verdict: hold
- check: frame_budget_smoke
- remaining: Reset RoomChars._set_seen/_room_shown/_room_id on SessionReaders.forget() (LEFT_GAME, IN_VOID) and vitals.character_switched, and cover re-entry/character-switch vitals-before-Set in frame_budget_smoke.
- source: <storage>/topics/bugfixing-1230/review-319.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-30 · 35283c000818 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-30
- sha: 35283c000818
- verdict: land
- check: frame_budget_smoke
- source: <storage>/topics/bugfixing-1230/review-319.md
- held_by: Reviews (Antigravity)
- answers: Round 1 hold met: RoomChars.await_list()/forget() wired into SessionReaders.forget() (LEFT_GAME, IN_VOID, LINK_DOWN), on_link_state, and vitals.character_switched; frame_budget_smoke covers vitals-before-Set and same-room ROOM_INFO across all three paths.
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
