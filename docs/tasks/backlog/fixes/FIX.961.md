---
id: "FIX.961"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "b298975debea 2026-12-23"
landed_work: "ab81e8e34c24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "ab81e8e34c24", "verdict": "land", "check": ["rules_roundtrip_smoke"], "source": "<storage>/topics/bugfixing-1223/review-client.md; the reviewer judged 592586b9523e, and the ticket's commits in ab81e8e34c have the same git patch-id (compared by the Bugfixing session)", "landed": "b298975debea 2026-12-23", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-23"
---

# FIX.961 — Rule engine hygiene
## Goal and scope

The user (2026-12-06): "Srnd another fable agent to check yhe built in client and its connectivity with the game UI and engine.
What can the user do, what can they redefine?
Is it enough? How to fix?"

From Fable's built-in client review, <storage>/ui/client-review-fable.md, section 5.4 row 7. Section 3.5, 3.6, 3.7 and 2.1 findings and section 5.4 step 7. Four defects of the rule engine: `#import` silently drops the file's buttons, `#list` lines and `#include` lines (command_runner.gd:1024-1033); the echo guard takes a MUME line identical to one of the last 8 sent commands for an echo and no action hears it (command_engine.gd:1189-1192), though MUME does not echo; a half line kept in `_partial` is glued to the first line after a reconnect (command_engine.gd:137, :1177); rule sends are not marked or capped (if FEAT.545 has not done it). 

Priority P2: the review calls the echo guard "harmless in practice"; none of the four is ranked as hurting play.

Deletes: the echo list `_sent_recent`. Fable's decision that binds it (review 5.2): 7.

Place in Fable's order (review 5.4): after FEAT.457 slice 3 (step 1); order 1, then 2 and 7, then 3, then 4, then 5 and 6; 8 and 9 any time after 1. The Coordinator routes the client-language plan, steps 1-8, to Spells and skills as one track.

Fact and owner: the client language's rule engine (FEAT.457); find with tools/facts.py who command_engine.gd.

## Acceptance

- `#import` then `#export` gives the same text (buttons, lists and includes kept).
- A line equal to a recent command still reaches the actions.
- `_partial` is empty after the link goes down.
- A rule's send is marked with its source and counted against the cap.

## Validation

An import/export round-trip test, a rule test on an echo-like line, a link-down test; quick_gate.

Named checks: a new test: rules_roundtrip_smoke.gd (to be written by the fix: #import then #export gives the same text, a line equal to a recent command still reaches the actions, _partial is empty after the link goes down, and a rule's send is counted against the cap).

## Decisions and evidence

- Fable, 2026-12-06 (the user away): <storage>/ui/client-review-fable.md, sections 4, 5.1, 5.2, 5.4.
- ADR 0213, ADR 0214, ADR 0272 item 1.
- The plan was written without a live test; nothing here was run.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: Write the import/export round-trip test first, red, then fix command_runner.gd:1024-1033.
Blockers / unverified: FEAT.457 slice 3 (step 1), and FEAT.545 for the send cap (step 2); in Fable's order it goes with step 2.

### 2026-12-09 (ADR 0302: powwow form stays)

ADR 0302: unblocked (no tt++ slice before it); the echo guard and `_partial` fixes as written.

## Independent review 2026-12-23 · 592586b9523e · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 592586b9523e
- verdict: land
- check: rules_roundtrip_smoke
- source: <storage>/topics/bugfixing-1223/review-client.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-23 · ab81e8e34c24 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: ab81e8e34c24
- verdict: land
- check: rules_roundtrip_smoke
- source: <storage>/topics/bugfixing-1223/review-client.md; the reviewer judged 592586b9523e, and the ticket's commits in ab81e8e34c have the same git patch-id (compared by the Bugfixing session)
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
