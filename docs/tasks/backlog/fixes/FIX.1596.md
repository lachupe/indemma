---
id: "FIX.1596"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "figure_states_smoke: every state of every distinct figure draws only held kinds"}
topic_plan: "self"
fast_check: "figure_states_smoke"
deep_check: "warm_kinds_smoke, tools/warm_kinds.sh --check"
implementers: ["Shader", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"]
landed: "d580a3dedc0e 2026-12-24"
landed_work: "b03f239a6a0a"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1596 — A hidden or sneaking figure compiles a shader in play: the veil's depth pass is held on no skinned format; close the gap for every state of a figure
## Goal and scope

Request: "find a way to pre-compile all shader before normal player logs into the game" and "We have to make sure issues like
todays test do not happen anymore, when I had to recompile shaders during play" (the user, 2026-12-23).
Outcome: every kind a figure draws in any of its states (hidden, sneaking, a spirit, a shell, a tint, a pulse, hovered,
with a prop, a light or a weapon) is in the held set, by rule: the plain figure and worn kinds times what the states'
owners declare. No look changes. Excluded: how long the warm-up may take (PERF.18), kinds that are no figure's.
Depends on: PERF.18 (the branch stands on its connection gate)
Constraints: ADR 0271 (the held set is written by `tools/warm_kinds.sh` and checked), ADR 0478; no hand-kept list of formats.

Fact and owner: start.warm_kinds, `tools/warm_kinds_census.gd:held_set`

## Acceptance

- For each distinct kind signature among the player bodies and the creatures, dressed, every state draws held kinds only.
- A new `set_*` of a figure or of its parts under `src/runtime/bodies/` that the test has no value for fails by name.
- A new weapon model in `data/weapons.json` or a new prop kind is held without a list being edited.
- `data/render/warm_kinds.json` is what `tools/warm_kinds.sh` writes.

## Validation

- `figure_states_smoke` (fast): the states above on real figures; made to be red on the code before this ticket.
- `warm_kinds_smoke`: a look and an over reach a worn piece and not an unworn one; the held set is not stale.
- `tools/warm_kinds.sh --check`: the rows of the json.
- Regression: `figure_stage_smoke body_view_smoke weapons_smoke weapon_assets_smoke carried_light_smoke socials_smoke
  group_figures_smoke shader_warmup_smoke architecture_smoke`.
- In play: hide and sneak on a warmed client, the pipeline counter stays still.

## Decisions and evidence

- The rule is the census's (`put_over`): `{"look": F, "on": [ON_FIGURES]}` for a state that turns one material into
  another (the veil), `"worn": true` for a piece that hangs on a figure. Rejected: a list of formats.
- Held before for the veil's depth pass: cull 2 on primitive meshes and one kit format, nothing for cull 0, no skinned
  format. Also not held: the tint and pulse overlay, a glowing prop, the dots of a social's trail.
- 249 kinds before, 268 after, by an emulation of the census, not by a run.

## Handoff / resume

Updated: 2026-12-23
Commit: the head of `perf/18-figure-kinds-1223`
Implemented: the rule, the owners' declarations, the test, 19 rows
Validation: Python tests, gdlint and the facts check only; no Godot run
Next action: run the smokes above and `tools/warm_kinds.sh --check` on the branch
Blockers / unverified: the json's text, the new smoke green here and red on the old code, the counter in play

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
