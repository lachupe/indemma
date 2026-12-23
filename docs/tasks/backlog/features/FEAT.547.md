---
id: "FEAT.547"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["reactions_smoke", "log_hookup_smoke"], "source": "side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
stage: "handed-over"
branch: "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23 01:06, gate --landing 90 of 90 at f7f6e15f43, no bake"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "fix/carried-doubt-1222@f7f6e15f43feca112553509d645df1c6bf744695", "started": "2026-12-23T00:04:57Z"}
---

# FEAT.547 — Shipped reactions have ids and a player switch
## Goal and scope

The user (2026-12-06): "Srnd another fable agent to check yhe built in client and its connectivity with the game UI and engine.
What can the user do, what can they redefine?
Is it enough? How to fix?"

From Fable's built-in client review, <storage>/ui/client-review-fable.md, section 5.4 row 5. Section 4 row 6 (shipped reactions cannot be switched off, moved or re-voiced one by one) and section 5.4 step 5. One table of shipped reactions (event, place, sound) with ids, read by the notice, banner and sound owners; the sound catalogue's `on` column is already half of it. A player line `#route {ID} {off|ZONE}` and `#sound {ID} {SOUND|off}` overrides one. Removes "decided twice" (review 3.5) for the player who writes their own reaction.

Deletes: each owner's hard-coded "which event shows where". Shipped behaviour stays code and data (ADR 0272 item 1). Fable's decision that binds it (review 5.2): 6.

Place in Fable's order (review 5.4): after FEAT.457 slice 3 (step 1); order 1, then 2 and 7, then 3, then 4, then 5 and 6; 8 and 9 any time after 1. The Coordinator routes the client-language plan, steps 1-8, to Spells and skills as one track.

Fact and owner: new: client.reactions (one table of reactions, one owner); the building branch adds the facts.json row with its drawn_check. Find others with tools/facts.py who.

## Acceptance

- A reaction switched off shows and sounds nowhere.
- The facts.json row names one owner, the other writers deleted or calling it.
- No shipped file holds `#event` (ADR 0272).

## Validation

Rule tests on a reaction switched off in each place; facts check; quick_gate.

## Decisions and evidence

- Fable, 2026-12-06 (the user away): <storage>/ui/client-review-fable.md, sections 4, 5.1, 5.2, 5.4.
- ADR 0213, ADR 0214, ADR 0272 item 1.
- The plan was written without a live test; nothing here was run.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: List every shipped reaction with its event, place and sound, and give each an id.
Blockers / unverified: FEAT.541 (step 3), and so FEAT.457 slice 3.

### 2026-12-09 (ADR 0302: powwow form stays)

Form by ADR 0302 item 6: one `#reaction ID level=N zone=ZONE colour=C sound=ID|off` line an id, the shipped table in the system layer (`reactions.txt`), a player's line of the same id overrides it. The Log level joins the table. Built with FEAT.456 (the kind ids are its keys).

### 2026-12-09 (ADR 0304)

The Log level is set by `#level` (ADR 0304 items 1-2); `#reaction` keeps zone, colour and sound. A right click on a Log line offers "Set level" and writes the `#level` line into the player's file.

## Refresh 2026-12-22

The block is over. FEAT.457 (its slice 3) is superseded by ADR 0302, and FEAT.541 (event rules) is no condition for listing the shipped reactions. The "Next action" can start as written. It would also carry FEAT.395 (heard group calls as a shipped action), whose code still sits in group_calls.gd.

## New lead 2026-12-22

Taken over from the session "Client" by the session "UX & UI track: finish and land" (edit machine), at the word of the user. The work is on merge/client-1222 @ cd504c9ae9, not final; 407759b05b is not to be landed. Fresh reviews per ticket run now; the full Godot run follows about 16:00.

## Exception 2026-12-22

#reaction link.lost off keeps the Transcript line "Disconnected.": a lost link is always said. Told in reactions.txt and the manual, tested in reactions_smoke and log_hookup_smoke. It is the one exception to "a reaction switched off shows and sounds nowhere".

## Tested 2026-12-22

On merge/client-1222 @ a5b0c00eb3 the touched smokes are green (line_fates, log_hookup, rule_save, fight_sounds, reactions, first_setup, client_settings, architecture, scripts_compile and 21 more; logs in <storage>/client-1222/touched). Open: the full Godot run at the word of the coordinator, a last look at the final commit, PLEASE LAND.

## Note 2026-12-23

The user looked at the seven Client pictures (New profile form, setup page, aliases list, place buttons, event rules, timers, long Sell button) and was asked whether the Client branch may land with this look once its tests are green. Answer, relayed by the session Wrapping up in the night of 2026-12-22 to 23: "Yes, land it". Pictures: <storage>/client-1222/pictures/1222-2325 and 1222-2110.

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: reactions_smoke, log_hookup_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
