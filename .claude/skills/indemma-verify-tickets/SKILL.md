---
name: indemma-verify-tickets
description: >-
  Check landed Indemma tickets by off-screen pictures before they reach the user (stage shots: verify_tickets.py
  capture, a verifier reads every picture, verdicts, apply). Use after each landed package as coordinator, when asked
  to verify or judge tickets, or when acting as the verifier agent.
---

# Verify tickets

Runs: the capture in the coordinator's session; the judging by a fresh verifier (Opus, high effort; Fable for a disputed room) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands: docs/manual/landing.md, "Screenshot check"; rule: AGENTS.md "Integrate" and docs/manual/landing.md "Coordinator rules and lessons" (no ticket reaches the user unchecked; judge the WHOLE room).

1. After a package: `python3 tools/verify_tickets.py capture --stage=shots` (one Light job on the test machine; waits for a running package). After every LANDED: `python3 tools/verify_tickets.py capture --queue` takes the oldest landing's own `Fixes:` tickets still at shots (each landing queues them, tools/land_stages.py; FIX.791 step 10), tens, not the stage; `verify_tickets.py debt` (also in tools/coordinator_status.sh) lists the tickets at shots past 3 landings, a debt, never moved by hand.
2. The verifier (Opus or Fable) gets `python3 tools/verify_tickets.py judge DIR`, Reads every picture against the user's words, and writes `DIR/verdicts.json`: `{"ID": {"verdict": "pass"|"fail", "reason": "...", "look_at": "..."}}`. The brief names the player's own picture when asking where the ticket kept one (`## Request picture`, keep/finds/request-pictures, FIX.791): the room after the fix must differ from it as the words ask. Pass only when the room matches the words, every side, floor and look; unsure is a fail naming what to look at.
3. `python3 tools/verify_tickets.py apply DIR/verdicts.json` on a branch: pass moves to `user`, fail back to `fixing` with the reason and pictures. A pass on a ticket whose rooms the landing did not change is refused (`tools/room_changes.py show ID`; FIX.791). A pass keeps its pictures with the ticket (keep/finds/after-pictures/<ID>/, a `## Verification DATE: passed` section; FIX.791 step 6) so the acceptance page shows them beside the request picture.
4. A ticket that is no map edit and whose proof is a test (a red test, a tool): `python3 tools/verify_tickets.py prove ID` on a clean checkout at origin/main runs the tests its record names and, all green, writes `proven: "<sha> <day> <tests>"` and stage `user` (FIX.791: the one lawful route besides pictures; nothing else puts a ticket at `user`).
5. Never mark a map edit verified from a green gate. Only `user` tickets reach `tools/accept.py`.
