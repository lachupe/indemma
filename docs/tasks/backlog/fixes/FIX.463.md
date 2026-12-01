---
id: "FIX.463"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.463 — People and things in the room do not come back after the void (FEAT.195 live fail)
## Goal and scope

Live check 2026-11-12 (FEAT.195): after `look` on return from the void MUME's text listed the innkeeper and the mule,
but neither came back in the room panel or the scene (still missing 25 s later); the Inn icon then did nothing.
Evidence: storage-notes/live-checks-2026-11-12/ (arch, the ThinkPad live checks with Idwar on main 223cde48a) 41-after-void-look.png, 42-after-void-10s.png, 43-inn-window-before-rent.png.

Owned: MMapper src/frontend/FrontendReplayState.*, FrontendPublishers.cpp (session handlers), tests/TestFrontend.*.

## Acceptance

- Back from the void (MMapper `game` void -> playing) the frontends get the room's people (Room.Chars.Set) and
  contents (MMapper.Room.Contents) again, whatever command brought the character back.
- What MUME says of a room while in the void is not kept as the room's state.

## Validation

MMapper TestFrontend::replayVoidTest (rule: void-time room state not folded; the return replays the held room);
ctest on arch. Live re-check: idle Idwar into the void at the Crown of Arnor Inn, `look`: innkeeper and mule shown,
Inn icon works.

## Decisions and evidence

- Cause: the client forgets the room's people and things in the void (Fable's FEAT.195 decision 2) and waits to
  re-read them; MUME sends no Room.Chars.Set on the return nor on a `look` in the same room, so nothing came. Things
  came back only because MMapper re-parses them from the `look` text. MMapper never re-sent its held state.
- Decided by Fable, 2026-11-12: MMapper re-broadcasts its held Room.Chars.Set and Room.Contents on void -> playing
  and does not fold void-time Room.Chars into the held state (MMapper owns the folded room state and the replay path;
  a client copy would be a second model). The client stays as it is. People who left during the void stay shown
  until MUME's next Remove/Set: accepted. If MUME moves the character on return, its own Room.Info/Set comes after
  the replay (the replay goes out when the command is sent) and wins.

## Handoff / resume

Updated: 2026-11-12 (ThinkPad liveworld worker)
MMapper: https://github.com/lachupe/MMapper.git fix/void-return-room cca18520a4d5ad7e4fb55341b7f173efac96df05
Implemented: FrontendReplayState setInVoid()/isRoomState()/replayRoom(); the session handler replays the room on
the way back.
Validation: see the PLEASE LAND line (ctest on arch).
Next action: live re-check above.
Blockers / unverified: no live test.
