---
id: "PERF.60"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "f337bc74b7a9 2026-12-08"
proven: "65ce7a779dea 2026-12-08 test_shader_inputs.py"
closed: "2026-12-08"
---

# PERF.60 — A rule test over every shader: texture inputs, with the land's counts as a falling ceiling
## Goal and scope

Source: draft ticket T2 and piece S6 of the hardening plan (`docs/plan/hardening-old-gpus-draft.md` on branch `docs/hardening-old-gpus`; ADR 0292: the tester's Intel MacBook Pro with a Radeon Pro 5300M is the lowest bar, and macOS OpenGL gives a fragment shader 16 textures).

The counting script behind PERF.15's table lives under `tools/` (`tools/shader_inputs.py`), follows includes and defines, knows the variants made in code (`LandBake.variant()`; named in `tests/shader_inputs_ratchet.json`), and a test (`tests/test_shader_inputs.py`) runs it over every shader for both renderer families. Rule: no variant declares more than 16 texture inputs. The land's variants are exempt by name with their present counts as ceilings that may only fall; the exemption list must be empty when PERF.15 slice 2 and plan ticket T3 have landed. **PERF.15 lowers the ceilings**, in the change that lowers each count.

The rule is decided: ADR 0293 (the user, 2026-12-08: "Ok, lets do for 16 always"), on the lowest-bar decision of ADR 0292. The manual says so (`docs/manual/tests-and-gates.md`, "shader_inputs.py").

Fact and owner: none (a rule over the tree, not a fact the player sees).

## Acceptance

- A new shader with 17 texture inputs fails the gate with its name and count.
- A land variant that gains an input fails; one that loses inputs passes and the ceiling is lowered in the same change.
- The test reads rules, not a recorded table of today's counts for shaders under the limit.

## Validation

`python3 -m unittest tests.test_shader_inputs`; `tools/quick_gate.sh`. Counts checked against the plan's: land 30 (base, LAND_LIT, LAND_BAKE) and 42 (LAND_SAMPLED) on Forward+, 23 and 35 on Compatibility; every other shader 7 or fewer.

## Decisions and evidence

Counted declared inputs agree with the plan's section 2.2 on every row.

## Handoff / resume

Updated: 2026-12-08
Commit: the branch named by the stage
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: tool, data file, test, manual lines.
Validation: unit tests green; gate record on the hand-over.
Next action: land; PERF.15 lowers the ceilings.
Blockers / unverified: none.
