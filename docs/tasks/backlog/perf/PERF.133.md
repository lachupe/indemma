---
id: "PERF.133"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"test": "A start compiles only the chosen choices' kinds; a switch keeps the old look with the compiling note until compiled"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/warm_pick_smoke.gd and tests/lighting_smoke.gd: off choice left out at start, a switch held at the old look until FeatureWarm is through"
deep_check: "On screen, switch water, clouds and atmosphere in play and read the long-frame log: no pipeline compiled at a draw"
implementers: ["2eb98d2d-f630-56c4-9051-db246642b678", "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485"]
landed: "53e9a60b43 2026-12-18"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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
Land detail keeps LandBake's own warm, which compiles its variants on hidden pieces before the rings bind them.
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
- A switch made while FeatureWarm already compiles another feature is held too and its row shows the note; when the
  compile ends the dialog rows drop the note.

Original acceptance lines (before this refinement) and what became of each; the session (mume-59 with this fixer)
decided, not the user:
- "A minimum-scope cold start compiles no kind of a choice outside its scope." Changed: no scope compiles an off
  choice; the chosen one compiles on every scope (ADR 0420 item 5, derived from the user's "Well, if they are needed -
  warm th3m up" and "I'd say compile them": a chosen row is needed).
- "On a full-scope machine, switching water, clouds, atmosphere or land detail in play compiles nothing at a draw."
  Kept for water, clouds and atmosphere, but through the hold rather than precompiled off choices: the old look shows
  for the compile time instead of switching at once. Land detail kept on LandBake.warm_step (see Decisions).
- "Elsewhere, such a switch keeps the old look until the new kinds are compiled, with the dialog's compiling note."
  Kept, and widened to every scope.

## Validation

method: test
pass: tests/warm_pick_smoke.gd (off choice left out; water feature follows what is drawn), tests/lighting_smoke.gd
(PERF.133 hold checks), tests/warm_kinds_smoke.gd (needs come from the owners), quick gate.

## Decisions and evidence

- PERF.132's probe: the lighting features are engine features; these rows are kinds (a different shader per choice).
- Decided by this session (mume-59), 2026-12-17, not by the user: scopes do not matter for these rows: the scope decides only the screen-wide lighting groups at start. A row's
  choice is the player's own setting, so the chosen one is compiled on any scope and the others on demand; compiling
  the off choices at start on a full scope would be the "compiled everything, even shaders that were disabled" the
  user named.
- Found: the hand-written water needs left out the plain kinds for water low/high, which Compatibility draws.
- Land detail stays on LandBake.warm_step: nothing compiles at a draw there, since the LAND_SAMPLED and LAND_BAKE
  variants compile on hidden pieces in LandBake's own render target before the rings bind them. The old land is not
  kept: on a change release() draws the land unbaked until the new bake fills. The bake pipeline needs its own render
  target, so bringing it onto FeatureWarm is not small; no follow-up is filed by this ticket.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: see branch perf/133-rows-apply-1217
Implemented: choice features in FeatureGroups; `feature` needs from WaterShaders.warm_drawn; hold on Apply through
GraphicsSettings.hold (kept in the project settings); FeatureWarm compiles the feature's kinds; dialog water and clouds rows refresh lighting.
Review fixes: held rows show the compiling note while another compile runs; fill_lighting resets the water and
clouds notes so the note clears; lighting_smoke holds water and clouds too; the registry page regenerated.
Validation: warm_pick_smoke, warm_kinds_smoke, graphics_settings_smoke, shader_warmup_smoke, lighting_smoke pass headless.
Next action: the load test (PERF.18 hand-over 2026-12-18); on screen: switch water/clouds/atmosphere on Forward+ and Mobile and check deep_check (review F6).
Track: Shaders, docs/plan/shader-track.md (2026-12-17)
Blockers / unverified: no on-screen proof that the hidden pieces compile every pipeline (headless compiles nothing);
the proof tour is a separate step (deep check on Forward+ and Mobile).

## Audit 2026-12-20

Cleared deleted branch `perf/133-rows-apply-1217` and stale `gate`: `53e9a60b43` is on `origin/main`; moved to `live` for on-screen proof tour.

## Independent review

Reviewer: a fresh indemma-reviewer session, 2026-12-17. Judged SHA: 139cc36288. That is older than what landed: the landed commit 53e9a60b43 was made on top of it. Verdict: LAND-WITH-NOTES, after FIX-FIRST. Original: <storage>/reviews/perf133-1217.md.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
