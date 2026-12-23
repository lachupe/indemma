---
id: "FEAT.548"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["window_registry_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:05:02Z"}
---

# FEAT.548 — Every window and setting is a command
## Goal and scope

The user (2026-12-06): "Srnd another fable agent to check yhe built in client and its connectivity with the game UI and engine.
What can the user do, what can they redefine?
Is it enough? How to fix?"

From Fable's built-in client review, <storage>/ui/client-review-fable.md, section 5.4 row 6. Section 4 row 7 (commands for the rest of the UI: all windows, settings, tabs, logging, connect) and section 5.4 step 6. The user's ADR 0148 words, "everything may be a binding and a command", hold for half the UI today. Windows register name -> toggle in one registry (`#window` lists them); `#config {ID} {VALUE}` over MenuRegistry's entry ids; `#log {on|off}`; `#zap` / `#connect`.

Deletes: the match in input_controller.gd:292-310 and the per-window toggle code paths that bypass the registry.

Place in Fable's order (review 5.4): after FEAT.457 slice 3 (step 1); order 1, then 2 and 7, then 3, then 4, then 5 and 6; 8 and 9 any time after 1. The Coordinator routes the client-language plan, steps 1-8, to Spells and skills as one track.

Fact and owner: the UI command registry (the client language's verb registry, FEAT.457); find the owner with tools/facts.py who input_controller.gd.

## Acceptance

- Every registered window opens by `#window`.
- Every Settings entry has an id that `#config` accepts.
- The old match in input_controller.gd is gone.

## Validation

Registry tests over all windows and Settings entries; quick_gate.

## Decisions and evidence

- Fable, 2026-12-06 (the user away): <storage>/ui/client-review-fable.md, sections 4, 5.1, 5.2, 5.4.
- ADR 0213, ADR 0214, ADR 0272 item 1.
- The plan was written without a live test; nothing here was run.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: Read input_controller.gd:292-310 and MenuRegistry, and list the windows and entries that have no id.
Blockers / unverified: FEAT.457 slice 3, and step 5 (FEAT.547) before it in Fable's order.

### 2026-12-09 (ADR 0302: powwow form stays)

Shrunk by ADR 0302 item 4 (the user: "a bit more minimalistic client for now"): the windows only (`#window` over one registry); `#config` for every Settings entry is later.

## Refresh 2026-12-22

The block is over: FEAT.457 is superseded, and ADR 0302 item 4 left only the windows (`#window` over one registry). The title still promises every setting. Next action as written, for the windows alone.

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
- check: window_registry_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
