---
id: "PERF.133"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.133 — Graphics rows that swap shaders (water, clouds, atmosphere, land) warm by the machine's scope and compile before they show on Apply
## Goal and scope

Request: the user, 2026-12-16 (verbatim, PERF.132): "We nee to find out which shaders are in use and pre-compile all
of them. Considering possible live graphics change this becomes even more challenging." and the scopes: "If its
minimal setting startup - do just minimal, and keep it this way. If its something like arch our around that - compile
the full pack." Split from PERF.132 by its independent review (2026-12-16, finding 3).
Outcome: the Graphics rows that change which shader a surface draws with (water, clouds, atmosphere, land detail)
follow PERF.132's scopes: the warm-up holds the kinds of every choice inside the machine's scope (`warm_kinds.json`'s
setting-tagged kinds, PERF.18's water tags), and a choice outside it compiles its kinds before it shows on Apply.
Depends on: PERF.132 (scopes, FeatureWarm), PERF.18 (setting-tagged kinds)
Constraints: ADR 0242, 0243, 0271.

Fact and owner: render.warm_features (PERF.132) widened to kinds, or a row of its own.

## Acceptance

- A minimum-scope cold start compiles no kind of a choice outside its scope.
- On a full-scope machine, switching water, clouds, atmosphere or land detail in play compiles nothing at a draw.
- Elsewhere, such a switch keeps the old look until the new kinds are compiled, with the dialog's compiling note.

## Validation

tools/feature_probe.gd extended to the rows; tests/shader_warmup_smoke.gd; quick gate.

## Decisions and evidence

PERF.132's probe: the lighting features are engine features; these rows are kinds (a different shader per choice).

## Handoff / resume

Updated: 2026-12-16 CET
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine
Track: Shaders, docs/plan/shader-track.md (2026-12-17)
Blockers / unverified: none
