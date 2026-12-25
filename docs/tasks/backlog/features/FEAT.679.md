---
id: "FEAT.679"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "TestFrontend and TestMumeCore leave stat lines out with the key and send them whole without; the client box hides the reply"}
topic_plan: "self"
fast_check: "tests/transcript_filter_smoke.gd"
deep_check: "ctest in indemma-libs"
implementers: ["0de121d9-d16e-46da-8f0c-a10920a0c98e", "d4d7765a-d1bc-46f5-8b82-d239f08c7618"]
landed: "c6c5398dec49 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.679 — MMapper.Terminal.Filter key stat: leave a typed stat reply out of a frontend's terminal (indemma-libs, for FEAT.491's Show stat)
## Goal and scope

Request: FEAT.491's third switch, the user 2026-12-03: "Show stat" (default on), off where the client shows stat elsewhere
(the character sheet, the stat peek). The coordinator, 2026-12-19: file the indemma-libs filter key as its own ticket,
no dead tick box on the client until then.
Outcome: `MMapper.Terminal.Filter` learns a key `stat`: a frontend that sets it is not sent the terminal chunks of a
typed `stat` reply (the chunks MMapper's parser tags `stat`, the reply it reads into `MMapper.Char.Stat`); every other
frontend gets the stream whole. `MMapper.Session.State` `hidden` goes to 2 so a frontend knows the key. Then the client
adds Settings > Log and Transcript > "Stat in the transcript" (default on, per profile, menu entry
`view.transcript_stat`) beside `view.transcript_boards`, sending `{"stat": not shown}` with the filter where `hidden` >= 2.
Depends on: nothing; FEAT.491 (boards) landed the settings rows beside it.
Constraints: spec section 9.3 (the filter is per frontend connection; an unknown key is ignored); MUME text parsing
lives in indemma-libs (AGENTS.md); new MMapper data is wired end to end in the client in the same change.

Fact and owner: none new on the client; the cut is MMapper's (mumecore FrontendServer::publishTerminal).

## Acceptance

- With `stat` set, a typed `stat` reply is not in that frontend's terminal output; `MMapper.Char.Stat` still comes.
- A frontend without the key and MMapper's own client get every chunk, byte for byte as before.
- The client's box hides and shows the reply from the next `stat`, is kept per profile and is a menu entry.

## Validation

indemma-libs: TestFrontend cases for the key on and off, and for a frontend that never asked. Client:
transcript_filter_smoke, menu_smoke. quick_gate on both branches.

## Decisions and evidence

- Split out of FEAT.491 on 2026-12-19 by the coordinator (Laptop stabilization) on the worker's recommendation.
- Where the cut goes: mumecore/src/frontend/FrontendServer.cpp publishTerminal() already builds a spared copy of a
  chunk for `roomDescriptions`; the stat reply needs the chunk marked in TerminalOutput the same way.

- Split on 2026-12-19 (Laptop stabilization, on the worker's recommendation): part 1, indemma-libs and MMapper (the
  filter key `stat`, Session.State `hidden` 2), is handed over now; part 2, the client box "Stat in the transcript"
  (`view.transcript_stat`), follows as a small branch on main right after FEAT.526 lands, so the two do not conflict.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: libs 9bb2206; client none yet
Implemented: the filter key `stat`; MumeXmlParser (mumecore and MMapper) reads CharLinesTracker before sending a line and marks a stat line on TerminalOutput; publishTerminal spares it per frontend; Session.State hidden 2. Indemma's Session.State fixtures say hidden 2 (on the FEAT.681 branch).
Validation: TestFrontend key and output tests, TestMumeCore end to end (stat lines out with the key, Char.Stat still sent, prompt kept; whole with the key off).
Next action: land part 1; then part 2, the client box Settings > Log and Transcript > "Stat in the transcript" (view.transcript_stat), after FEAT.526 lands (it adds view.transcript_boards and moves the transcript settings per profile).
Blockers / unverified: FEAT.526 landing; no Terminal.Hidden for a spared stat line (Char.Stat carries it); a blank line after the reply stays.
indemma-libs: https://github.com/lachupe/indemma-libs.git feat/681-679-677-mmapper-1219 9bb2206 (32/32 ctest, clang-format clean)
MMapper: https://github.com/lachupe/MMapper.git feat/681-679-677-libs-1219 873286ac
MMapper notes: submodule at 9bb2206; 24/24 ctest

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
