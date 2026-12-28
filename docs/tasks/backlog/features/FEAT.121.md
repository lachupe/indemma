---
id: "FEAT.121"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.121"
owner: "unassigned"
implementers: ["Testing track", "indemma-fixer subagent 5301a4d6"]
landed: "4dabb4c79cb2 2026-12-26"
landed_work: "4dabb4c79cb2"
review: {"reviewer": "indemma-reviewer subagent 91f4b2b2", "day": "2026-12-26", "sha": "4dabb4c79cb2", "verdict": "land", "check": ["shared_input_smoke", "menu_smoke"], "remaining": "Live play test with a classic client + Indemma on one character", "source": "subagent 91f4b2b2-7564-4527-9e95-feb82a5fa5cf", "topic": {}, "recorded_by": "unregistered", "landed": "4dabb4c79cb2 2026-12-26"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.121 — Shared input: a classic client and Indemma play one character together
## Goal and scope

Most players will want their own client (Mudlet, tintin, MMapper's built-in client)
in the driving seat and Indemma beside it. A third mode next to driving and observing:
the classic client and Indemma both connect to MMapper and both send commands to the
same MUME connection.

Today a frontend *replaces* the telnet client: `FrontendServer::tryTakeSession()`
takes the one downstream slot, and every other frontend gets `read-only`
(MMapper `src/frontend/FrontendServer.cpp`, `src/proxy/proxy.cpp`).

Owned paths: MMapper `src/frontend/`, `src/proxy/` and the frontend protocol spec
(branch `db/frontend-protocol-impl`, never master); Indemma's MMapper client,
session state, order/trade code and HUD layout.

Two pieces, in order: an MMapper session (spec + server), then a Indemma session
on the new spec.

## Acceptance

- MMapper: the telnet client stays the downstream; Indemma's commands go in beside
  its input, the way the path machine sends. Either one may connect first and the
  other joins the running MUME connection.
- The last one to quit ends the session: closing the classic client while Indemma
  is attached hands the connection to Indemma, and the reverse.
- A new command-echo package publishes every line sent to MUME with its source
  (telnet client, frontend, MMapper), never for password-prompt answers' text.
  Indemma's pending orders, trades and follow/protect offers use it, so a `flee`
  typed in Mudlet is not taken as an answer to Indemma's own command.
- The classic client sees each Indemma command as a typed line (`> open door east`);
  an option turns this off.
- Indemma may send any time, login included: character selection and the login
  dialogs keep working, and whichever side answers, the other sees it. Only
  Indemma's automatic sends (quiet reads, trade steps, auto-orders) wait while
  MUME's pager or a login/password prompt is up. Remembering the login still works
  when Indemma answers.
- Movement from both sides interleaving (a speedwalk in the client plus a click-walk
  in Indemma) is accepted as normal; no guard.
- Indemma: a "my client + Indemma" connection setting. While a classic client is
  attached, Indemma's layout hides the text log, the command line and the prompt line
  by default; the 3D view, room panel, minimap, vitals, group and dialogs stay. Each
  hidden panel can be brought back from the menu.
- Driving and observing modes keep working as now.

## Validation

In MMapper: unit tests for both join orders, last-quitter handover, command echo with
source, automatic sends held at prompt/pager. Indemma: smokes for the echo package
feeding pending orders and for the shared-mode layout; quick gate on arch. Live:
the user plays with a classic client and Indemma on one character.

## Decisions and evidence

- 2026-10-27, user: last quitter ends the session; movement collisions are normal;
  Indemma may send during login (character selection dialogs); the classic client
  should show Indemma's commands; some Indemma panels may be hidden in this mode.
- Size estimate (from reading the frontend code, not measured): MMapper 500–800
  lines with tests plus a spec section; Indemma 300–500 lines. The risky part is the
  proxy's downstream handover between telnet and frontend.
- Aliases do not cross: Indemma's commands go to MUME raw, not through the client's
  aliases, and the reverse. The client's triggers may fire on replies to Indemma's
  commands; accepted.

## Handoff / resume

Updated: 2026-10-27 (CET)
Commit: none
Implemented: nothing yet
Validation: none
Next action: MMapper session for the spec and server side
Blockers / unverified: none
Proposed TODO / changelog text: none yet

## Part 1 (MMapper) 2026-12-26

Implemented MMapper shared-input mode on https://github.com/lachupe/MMapper.git feat/121-shared-input @ 30c165e5c833d50a3df376724a2505038c6f85e4: shared role alongside driving/observing, bidirectional live downstream handover (telnet-first, frontend-first, last-quitter), MMapper.Input.Echo with source and non-password guard, > <cmd> echo to classic client (connection.echoFrontendToClient, default on). 6/6 QtTest suites (TestConfigReset, TestProxy, TestFrontend, ProtocolVocab, TestSharedInput, TestSession) passed under ASan/UBSan/LSan; fresh independent review verdict: LAND (subagent ce050cc8). Next: Part 2 in Indemma (protocol spec, shared role + Input.Echo consumer, shared-mode layout).

## Independent review 2026-12-26 · 4dabb4c79cb2 · indemma-reviewer subagent 91f4b2b2

- reviewer: indemma-reviewer subagent 91f4b2b2
- day: 2026-12-26
- sha: 4dabb4c79cb2
- verdict: land
- check: shared_input_smoke, menu_smoke
- remaining: Live play test with a classic client + Indemma on one character
- source: subagent 91f4b2b2-7564-4527-9e95-feb82a5fa5cf
- recorded_by: unregistered

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
