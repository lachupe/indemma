---
id: "FEAT.722"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "UX & UI track: finish and land"
verification: {"scenario": "#inspect shows what the attach shows, link up or down"}
topic_plan: "self"
fast_check: "tests/client_verbs_smoke.gd"
deep_check: "quick_gate with the inspector's stand-in test"
stage: "handed-over"
branch: "feat/722-inspect-merged-1222@ca0eda53cd66748d34a23d81b60b02cc177eb38b"
worktree: "ux-ui-track-5f190c"
stage_note: "PLEASE LAND sent 2026-12-23, gate --landing 101 of 101 at ca0eda53cd, no bake; lands after FEAT.725"
assignment: {"session": "f708b176-5c50-4943-8d0a-8f53ec85d8a5", "name": "UX & UI track: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "ux-ui-track-5f190c", "branch": "feat/722-inspect-merged-1222@ca0eda53cd66748d34a23d81b60b02cc177eb38b", "started": "2026-12-23T00:50:08Z"}
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client", "Client session, UX & UI track session", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), three rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "4c7db895513c", "verdict": "land", "check": ["client_inspect_smoke"], "source": "side-session notes: review-722.md (HOLD, then LAND after db37e5c439), review-deltas-1222.md section 5; since then merges of the reviewed stack and Developer page, and one help word the review asked for", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
---

# FEAT.722 — #inspect: read the game's inspector from the built-in client, and #gd's value for the attach
## Goal and scope

The user, 2026-12-22: "all of this should be available via the built in client, or godot. OR built in client AND godot
scripting. THis time align with the Clent session" and "Reaching everything from the client is normal mode."

Agreed with MUME Testing, who builds the Inspector and the attach (<storage>/topics/inspector/design.md, feat/720-inspector):

- `#inspect WHAT [ARGS]`, one command, the draft's reading (L) rows only; `moment`, not `mark`; `save` takes a bare name.
- Script API `inspect(what, args)` and `on_flow(handler)`, over `Inspector.ask(word, args)` (awaited) and `Inspector.flowed`.
- `ClientScripts` stays the one evaluator: a form of `#gd` that returns {value, faults}; it refuses while Player scripts is off.

Fact and owner: none new here; reads the Inspector's.

## Acceptance

- `#inspect` changes nothing, sends nothing to MUME and works with the link down; an unknown word is a notice.
- With Player scripts off the evaluator refuses for the attach too.

## Validation

Rule tests; the registry walk in tests/client_verbs_smoke.gd; quick_gate.

## Handoff / resume

Updated: 2026-12-22 CET
Next action: after feat/client-script-1221 and feat/720-inspector have landed
Blockers / unverified: both branches

## Note 2026-12-22

2026-12-22: the tests land with feat/client-language-1222 @ 407759b05b; the command #inspect is feat/722-inspect-1222 and lands after feat/720-inspector.

## Note 2026-12-22

Independent delta review 2026-12-22 at 4c7db895513cc303482c6336e4514fa67bcea5c0: LAND once green (scripts_compile, client_inspect, inspector, client_verbs, client_effects, client_scripts, client_manual smokes, then the gate). Whichever of FEAT.722 and FEAT.725 lands second also changes the words 'Developer menu' in inspect_command.gd to 'Developer options', the name FEAT.725 gives the switch.

## Independent review 2026-12-23 · 4c7db895513c · fresh reviewer agents (indemma-reviewer), three rounds

- reviewer: fresh reviewer agents (indemma-reviewer), three rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: 4c7db895513c
- verdict: land
- check: client_inspect_smoke
- source: side-session notes: review-722.md (HOLD, then LAND after db37e5c439), review-deltas-1222.md section 5; since then merges of the reviewed stack and Developer page, and one help word the review asked for
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
