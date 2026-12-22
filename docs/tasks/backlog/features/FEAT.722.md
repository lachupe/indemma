---
id: "FEAT.722"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "Client"
verification: {"scenario": "#inspect shows what the attach shows, link up or down"}
topic_plan: "self"
fast_check: "tests/client_verbs_smoke.gd"
deep_check: "quick_gate with the inspector's stand-in test"
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client"]
stage: "in-progress"
branch: "feat/722-inspect-tests-1222"
worktree: "mume3d-c722"
assignment: {"session": "8cebbf57-8189-506f-ad28-233e17b8a30d", "name": "Client", "machine": "archalpha", "worktree": "mume3d-c722", "branch": "feat/722-inspect-tests-1222", "started": "2026-12-22T01:32:16Z"}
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
