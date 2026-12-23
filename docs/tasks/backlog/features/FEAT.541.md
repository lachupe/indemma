---
id: "FEAT.541"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["client_events_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:04:51Z"}
---

# FEAT.541 — Event rules (#event): a player's rule that wakes on a typed event or a GMCP package, in the client language after the line engine
## Goal and scope

ADR 0272 decision 2. A player's rule that wakes on a typed event (MMapper.* packages) or a MUME GMCP package
(`Char.Vitals` and the rest), tt++'s `#event` form, on the one line engine's rule store (ADR 0213, 0214). A GMCP-only fact
never becomes a line, so `#action` cannot react to it (sound review 3, C). Shipped behaviour does not move into such rules
(ADR 0272 decision 1).

Fact and owner: new: client.event_rules, owner the client language's rule store (FEAT.457)

## Acceptance

- `#event {Char.Vitals} {...}` runs when that package arrives; the names are one written list of event names.

## Validation

Rule tests on made events; quick_gate.

## Decisions and evidence

ADR 0272 (the user, 2026-12-06, on Fable's sound review 3, section E).

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: none until FEAT.456 and FEAT.457 are built
Blockers / unverified: FEAT.456 (the line engine), the language's conditionals

### 2026-12-06 (Fable client review)

- Fable's client review (<storage>/ui/client-review-fable.md, 4, 5.2 item 2 and 5, 5.4 step 3): this ticket no longer waits for FEAT.456; the blocker line was a mistake of bundling. Blockers now: FEAT.457 slice 3 and the conditionals of step 2 (FEAT.545). Events come from `PackageRouter.on_every` and the client's own list, not from lines. Event names are the package names as written (`Char.Vitals`, `MMapper.Combat.Event`, the list in `src/runtime/session/protocol.gd`) plus `connected`, `disconnected`, `playing`, `left`, `room`, `target`; payload read as `$event.<field>`, sub-kinds tested with `#if`. Tests guard: a made package runs the rule once; an unknown name is a diagnostic; no shipped file holds `#event`.

### 2026-12-09 (ADR 0302: powwow form stays)

Form by ADR 0302: `#event >label NAME=COMMANDS`, fields as `$event.FIELD`. Names: the package names as written, the client's own list, and every catalogue kind id once FEAT.456 gives them. Blockers now: FEAT.545's `#if` only.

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
- check: client_events_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
