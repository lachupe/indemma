---
id: "PERF.133"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"test": "A start compiles only the chosen choices' kinds; a switch keeps the old look with the compiling note until compiled"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/warm_pick_smoke.gd and tests/lighting_smoke.gd: off choice left out at start, a switch held at the old look until FeatureWarm is through"
deep_check: "On screen, switch water, clouds and atmosphere in play and read the long-frame log: no pipeline compiled at a draw"
implementers: ["2eb98d2d-f630-56c4-9051-db246642b678"]
stage: "fixing"
branch: "perf/133-rows-apply-1217"
assignment: {"session": "2eb98d2d-f630-56c4-9051-db246642b678", "machine": "archalpha", "started": "2026-12-17T16:59:20Z"}
---

# PERF.133 — Graphics rows that swap shaders (water, clouds, atmosphere, land) compile the chosen look at start and another before it shows on Apply
## Goal and scope

Request: the user, 2026-12-16 (verbatim, PERF.132): "We nee to find out which shaders are in use and pre-compile all
of them. Considering possible live graphics change this becomes even more challenging." and the scopes: "If its
minimal setting startup - do just minimal, and keep it this way. If its something like arch our around that - compile
the full pack." 2026-12-17: "Previously we compiled everything, even shaders that were disabled". Split from PERF.132
by its independent review (2026-12-16, finding 3).
Outcome (ADR 0419 revised by ADR 0420): a Graphics row's choice (water plain or SSR, flat or volumetric clouds,
classic or enhanced atmosphere) is a feature in one table (`FeatureGroups.CHOICES`). The kinds of a choice that is
off are not compiled at start. Switching such a row in play compiles the new choice's kinds and environment in
FeatureWarm before it shows; the old look stays meanwhile and the dialog row says it is compiling, on every scope.
Land detail keeps LandBake's own warm, which already compiles its variants hidden before it switches.
Depends on: PERF.132 (FeatureWarm), PERF.126 (owners' warm_drawn needs).
Constraints: ADR 0242, 0271, 0419, 0420.

Fact and owner: render.warm_features (FeatureGroups) widened to the rows' choices; start.held_kinds needs are
`heavy` and `feature`.

## Acceptance

- A cold start compiles no kind of a row's choice that is off, on every scope; the chosen one's kinds compile.
- The feature is the one the renderer draws: water low or high on Compatibility compiles the plain water kinds.
- Switching water, clouds or atmosphere in play to a choice not compiled yet keeps the old look until FeatureWarm
  is through, with the dialog's "Compiling shaders" note on the row; then the chosen look shows.
- One Apply path for every row; no per-row case in MapLighting.

## Validation

method: test
pass: tests/warm_pick_smoke.gd (off choice left out; water feature follows what is drawn), tests/lighting_smoke.gd
(PERF.133 hold checks), tests/warm_kinds_smoke.gd (needs come from the owners), quick gate.

## Decisions and evidence

- PERF.132's probe: the lighting features are engine features; these rows are kinds (a different shader per choice).
- Scopes do not matter for these rows: the scope decides only the screen-wide lighting groups at start. A row's
  choice is the player's own setting, so the chosen one is compiled on any scope and the others on demand; compiling
  the off choices at start on a full scope would be the "compiled everything, even shaders that were disabled" the
  user named.
- Found: the hand-written water needs left out the plain kinds for water low/high, which Compatibility draws.
- Land detail stays on LandBake.warm_step: the bake pipeline needs its own render target and the step already keeps
  the old land shown while it compiles. Folding it into FeatureWarm is a follow-up.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: see branch perf/133-rows-apply-1217
Implemented: choice features in FeatureGroups; `feature` needs from WaterShaders.warm_drawn; hold on Apply through
GraphicsSettings.held_words; FeatureWarm compiles the feature's kinds; dialog water and clouds rows refresh lighting.
Validation: warm_pick_smoke, warm_kinds_smoke, graphics_settings_smoke, shader_warmup_smoke, lighting_smoke pass headless.
Next action: review
Track: Shaders, docs/plan/shader-track.md (2026-12-17)
Blockers / unverified: no on-screen proof that the hidden pieces compile every pipeline (headless compiles nothing);
the proof tour is a separate step. Land detail into FeatureWarm is open.
