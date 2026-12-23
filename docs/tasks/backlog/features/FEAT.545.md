---
id: "FEAT.545"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["client_rules_session_smoke", "client_timers_smoke", "client_conditions_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:04:51Z"}
---

# FEAT.545 — Language core: #if, #math, #delay, #ticker, #class switch
## Goal and scope

The user (2026-12-06): "Srnd another fable agent to check yhe built in client and its connectivity with the game UI and engine.
What can the user do, what can they redefine?
Is it enough? How to fix?"

From Fable's built-in client review, <storage>/ui/client-review-fable.md, section 5.4 row 2. Section 4 rows 1, 3 and 5 (no conditionals or arithmetic, no timers, no rule groups switched as one) and section 5.4 step 2. Builds the client verbs with tt++'s names and argument order (ADR 0214 item 6): `#if {cond} {then} {else}`, `#math {var} {expr}`, `#delay {seconds} {commands}` / `#undelay {name}`, `#ticker {name} {commands} {seconds}` / `#unticker`, `#class {name} {open|close|kill}`. One expression evaluator, used by `#if` and `#math` (comparisons on `$var` and `$gmcp.*`); no string functions and no lists in this step. Timers are owned by one `RuleTimers` node, stopped by SessionLifecycle.

Deletes: the user's split on/off alias pairs become toggles (data, in the shipped and the user's files). Fable's decisions that bind it (review 5.2): 3 (the verbs and their names), 7 (bounds for automation: rules and timers run only while `game` is playing and this client drives; timers cleared on link down; a ticker's interval at least 1 s; one cap on rule sends per second for the whole engine; a rule's send echoed with its source and not counted as the player's own for the auto-command quiet), 9 (never Lua, never a second parser).

Place in Fable's order (review 5.4): after FEAT.457 slice 3 (step 1); order 1, then 2 and 7, then 3, then 4, then 5 and 6; 8 and 9 any time after 1. The Coordinator routes the client-language plan, steps 1-8, to Spells and skills as one track.

Fact and owner: new: client.rule_timers (owner the client language's engine, FEAT.457); the building branch adds the facts.json row with its drawn_check. Other owners: find with tools/facts.py who.

## Acceptance

- A rule whose `#if` condition is false sends nothing.
- A timer never fires after the link goes down.
- The send cap holds: one cap on rule sends per second for the whole engine.
- `#math` and `#if` share one evaluator; no string functions, no lists.
- Every new verb passes `TtLanguage.check_verb`.

## Validation

Rule tests (false condition, timer after link down, send cap), the check_verb run over the registry; quick_gate.

## Decisions and evidence

- Fable, 2026-12-06 (the user away): <storage>/ui/client-review-fable.md, sections 4, 5.1, 5.2, 5.4.
- ADR 0213, ADR 0214, ADR 0272 item 1.
- The plan was written without a live test; nothing here was run.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: Read the review's 5.2 items 3 and 7 and write the evaluator and `RuleTimers` once FEAT.457 slice 3 has landed.
Blockers / unverified: FEAT.457 slice 3 (step 1 of the plan: one argument reader, clashes settled).

### 2026-12-09 (ADR 0302: powwow form stays)

Reworded by ADR 0302 item 4 to powwow's forms: `#if (EXPR) COMMAND` with `#else`, `(EXPR)` as a value in `#var`, `#in LABEL (MILLISECONDS) COMMAND` and `#at`. Not built: `#math`, `#ticker`, `#delay`, `#class` (labels switch). The bounds of the review's item 7 stand. Blocker FEAT.457 slice 3 is gone; nothing blocks it.

## New lead 2026-12-22

Taken over from the session "Client" by the session "UX & UI track: finish and land" (edit machine), at the word of the user. The work is on merge/client-1222 @ cd504c9ae9, not final; 407759b05b is not to be landed. Fresh reviews per ticket run now; the full Godot run follows about 16:00.

## Note 2026-12-23

The user looked at the seven Client pictures (New profile form, setup page, aliases list, place buttons, event rules, timers, long Sell button) and was asked whether the Client branch may land with this look once its tests are green. Answer, relayed by the session Wrapping up in the night of 2026-12-22 to 23: "Yes, land it". Pictures: <storage>/client-1222/pictures/1222-2325 and 1222-2110.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: client_rules_session_smoke, client_timers_smoke, client_conditions_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
