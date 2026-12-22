---
name: indemma-verify-tickets
disable-model-invocation: true
description: >-
  Check landed Indemma tickets whose request stores a camera by off-screen pictures before they close or reach the user (stage shots: verify_tickets.py
  capture, a verifier reads every picture, verdicts, apply). Use after each landed package as coordinator, when asked
  to verify or judge tickets, or when acting as the verifier agent.
---

# Verify tickets

Runs: the capture in the coordinator's session; the judging by a fresh verifier on an available model (ADR 0371) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Commands: docs/manual/landing.md, "Screenshot check"; rule: AGENTS.md "Integrate" and docs/manual/landing.md "Coordinator rules and lessons" (no ticket reaches the user unchecked; judge the WHOLE room).

1. After every LANDED, use one Light job outside a running package. `python3 tools/verify_tickets.py capture --queue` takes the oldest landing's own tickets still at shots (each landing queues them, tools/land_stages.py; FIX.791 step 10): its `Fixes:` tickets AND its tied tickets, the active tickets "Covered by" a root the package's branches named whose rooms' print changed (the tied feed, the review of 2026-12-03 3.A: the package stages them, not a trailer). `verify_tickets.py debt` lists the tickets at shots past 3 landings, a debt, never moved by hand. A ticket with `prove_by:` is test-only: capture skips it (no picture, no room), step 4 proves it.
2. The verifier gets `python3 tools/verify_tickets.py judge DIR`, Reads every picture, and answers ONE question per ticket against the user's EXACT words (quoted in the brief) and the player's own picture when asking where the ticket kept one (`## Request picture`, keep/finds/request-pictures): "is what the words ask visible in this picture, yes or no, where". `DIR/verdicts.json`: `{"ID": {"verdict": "pass"|"fail"|"retake", "reason": "yes/no: where", "look_at": "..."}}`. Pass only when the words' ask is visible, the whole room; no is fail, saying where. **There is no weak pass and no "not judged"**: when no picture shows the place the words name, write `retake` with `look_at` naming the missing view (room, side, eye height); a pass whose reason says weak, unsure, "does not stand out from this eye" is read as a retake (`kind_of()`), and a retake without `look_at` is refused. The 2026-12-02 "PASS (weak)" of MAPEDIT.1322 went to the user and came back "Nothing change".
3. `python3 tools/verify_tickets.py apply DIR/verdicts.json` (written on `ledger` at once, ADR 0400): a pass closes a ticket that holds its review (ADR 0521), else a new ticket waits at `live` for the review and an older one goes to `user`, fail back to the open backlog with the reason and pictures, retake stays at `shots` with a `## Retake DATE` section (`Missing view: ...`), shown to the next capture's verifier; never to the user. A pass on a ticket whose rooms the landing did not change is refused (`tools/room_changes.py show ID`; FIX.791). A request with several asks (the brief numbers them: "move it 1w, then the exit down a slope") passes only with `"clauses": ["yes: where", ...]`, one "yes" per ask in order; otherwise apply refuses the pass (MAPEDIT.1263 passed on its visible ask; FIX.791 step 5). A pass keeps its pictures with the ticket (keep/finds/after-pictures/<ID>/, a `## Verification DATE: passed` section; FIX.791 step 6) so the acceptance page shows them beside the request picture. Each verdict is noted beside the landing's room word, which the package's per-root report counts (`python3 tools/room_changes.py report --package=NAME`: tied changed / pictured / passed / failed / unchanged).
   A trial bake's pictures: `python3 tools/room_changes.py trial NAME --world=OUT BRANCH...` (a Godot: the tickets' prints on the shipped world and the trial's, kept by ticket), capture and judge on the trial, then `verify_tickets.py apply --trial DIR/verdicts.json` keeps the verdicts beside the trial's prints. They stand after the landing for each ticket whose landed print equals the trial's (`land_stages.py feed` applies them); a print that moved is pictured again.
4. Only tickets whose request stores a camera get pictures (ADR 0521). Every other ticket closes on its review and named check,
   PERF on its number, BAKE on either. The rule and `tools/ticket_review.py closing`:
   [when a ticket closes](../../../docs/agents/issue-tracker.md#when-a-ticket-closes). A test-only ticket at `shots` with
   `prove_by:` is proven by `python3 tools/verify_tickets.py prove ID`; it closes once the [review](../indemma-review/SKILL.md) is there too.
5. Never infer a visual pass from a green gate. Only `user` tickets reach `tools/accept.py`.
