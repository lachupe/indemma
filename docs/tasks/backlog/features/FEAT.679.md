---
id: "FEAT.679"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "TestFrontend and TestMumeCore leave stat lines out with the key and send them whole without; the client box hides the reply"}
topic_plan: "self"
fast_check: "tests/transcript_filter_smoke.gd"
deep_check: "ctest in indemma-libs"
implementers: ["0de121d9-d16e-46da-8f0c-a10920a0c98e"]
stage: "fixing"
branch: "feat/681-679-677-mmapper-1219@9bb2206"
stage_note: "libs @9bb2206 and MMapper feat/681-679-677-libs-1219 @873286ac ready; client box waits for FEAT.526"
assignment: {"session": "0de121d9-d16e-46da-8f0c-a10920a0c98e", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T18:23:51Z"}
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

## Handoff / resume

Updated: 2026-12-19 CET
Commit: none
Implemented: nothing (ticket only)
Validation: none
Next action: mark a stat reply's chunks in mumecore's TerminalOutput and add the filter key.
Blockers / unverified: whether every line of MUME's stat reply is tagged `stat` by the parser (not checked).
