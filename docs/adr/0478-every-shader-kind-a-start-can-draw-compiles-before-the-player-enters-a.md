# 0478 — Every shader kind a start can draw compiles before the player enters; a warm start is proven by its stamp
Status: accepted, revised in part by 0527, 0536, 0539, 0561 and 0576
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-04 to 2026-12-17); the feature table by its session, from the user's words
Tags: start-up, render, shaders, perf, graphics   Tickets: FEAT.422, FIX.821, PERF.18, PERF.126, PERF.132, PERF.133

Note: Accepted (merges six accepted decisions; no new rule).

## Evidence
- 2026-12-04: "I'd like to do the following - allow to log in after shaders are compiled, do the warm-up with small visual progress
  bar."; "I thought we said we allow users to click on play during warm up. compiling is another story" (0242)
- 2026-12-16: "If its minimal setting startup - do just minimal, and keep it this way." (0410)
- 2026-12-17: "Well, if they are needed - warm th3m up"; "I'd say compile them." (0419); "Disable the LET ME IN button, just hide
  it." (0429)

## Decision
**What compiles**
1. Every drawn kind whose Graphics feature is on compiles before the player enters, on every scope and preset, Minimum included,
   the twins too. A kind whose feature is off stays out. There is one list, `ShaderWarmup.pick`. (from 0419)
2. The needs table holds `heavy` (compiles last, alone in its batch, not kicked ahead) and `{"feature": NAME}`. There is no
   `place` and no `setting` need. The owners' rows in `data/render/warm_kinds.json` are regenerated whole by
   `tools/warm_kinds.sh`; `warm_kinds_smoke` fails when a row and its owner differ. (from 0419, 0420)
3. A Graphics row's choice is a feature in one table, `FeatureGroups.CHOICES`: water plain or SSR, classic or enhanced
   atmosphere (the clouds pair was retired by 0527). It is the feature the renderer actually draws (`shown_word`: water low on Compatibility is
   plain). Owners tag their kinds through `warm_drawn()`. A start compiles the chosen features only. (from 0420)
4. The scope (minimum, laptop, full) decides only the screen-wide lighting groups at start; on Minimum it is `minimum`, without
   them. The choices of 3 compile on any scope. (from 0420, 0410)

**A change in play** (from 0420)
5. Apply has one path: a row whose new feature is not compiled yet is held at its old word (`GraphicsSettings.hold`, read by
   `.live`), FeatureWarm compiles the new kinds in its blind view, the row says "Compiling shaders", then the hold drops.
6. Land detail stays on `LandBake.warm_step`, in its own render target; on a change the land is drawn unbaked until the new bake
   fills. The land's variants (the warm-up's heavy kinds) are compiled before anything is baked (FIX.1415, 2026-12-22, decided by
   the Shaders track lead while the user slept). Ahead: where this start's warm-up showed both variants
   (`ShaderWarmup.compiled_ahead`: shown after a wait that did not time out, or by the plain pass, whose draw compiles them), the
   land bakes at once, and it reads this again every frame it waits. Otherwise LandBake shows hidden pieces of both variants, lets
   2 frames draw and waits two rounds of `CompileWait.begin_rounds()` on every start, warm or cold: a round is one high-priority
   marker task run, then every worker thread broken off once since (`WorkerClock.through()`, item 10); where the threads' clocks
   cannot be read, the marker plus 300 ms. Two, because a pipeline's task waits inside its worker for its shader's source compile,
   and the stamp cannot see an edited shader. What the second round costs on a warm start is not measured yet (expected: tens of
   ms). The wait is capped at 300 s from the land's setup, a queued marker included (`way=capped`; the bake may then compile at
   draw); this replaces FIX.573's "no cap". Never the pool's quiet.

**The stamp** (from 0242)
7. An uncapped pass writes `user://warm_up_stamp.json` for its device: the Godot build, the game's version and shipped kinds, the
   device key (renderer, adapter, driver), the root viewport's pipeline settings, the shader cache's file count and whether the
   pipeline cache is there.
8. A start is proven warm when every field matches, no fewer shader cache files, the pipeline cache still there (`warm_by()`, the
   one owner). It holds neither the load nor the first view: every kind goes to the tail and the world is built at once. The tail
   runs only on such a start or through the let-in path, with no time cap of its own (0419).
   After an update, items 7 to 9 are revised by 0561.
9. A tail that compiles a shader from source deletes the stamp, and the next start holds again. Cold means no stamp for the device
   or a grown shader cache, never a time.
10. A warm pass moves on from a batch once every worker thread has broken off once since the batch's marker
    (`WorkerClock.through()`); its batches overlap, and only the materials and the last batch wait. A cold start keeps a marker a
    batch and the fixed quiet wait of 1.5 s (`WorkerClock.compiled()`, CLEAR_MS).

**Entry**
11. Play opens once every other start step is done, and waits for compiling, not for a warm re-check: `ShaderWarmup.holds_play()` is true
    while a start not proven warm runs its pass, false on a warm start. The connection to MUME waits the same way for now, and with it a
    typed `play NAME` and MMapper's own login (0539, which replaced "are not held"). Offline never waits. A failed load ends the pass, so it never locks Play. (from 0242)
12. The loading panel never shows LET ME IN; every start waits for its warm-up (confirmed by the user, 2026-12-22; the code still lets a
    start proven warm in at once, item 11). Only the button is hidden: the let-in path stays, so
    showing it again is a one-line change and a new decision. (from 0429)
13. The warm-up's progress is the start's one small line at the bottom ("Compiling shaders · N / M"), the tail's kinds
    included. (from 0242)

**Where it is off** (from 0410, 0419)
14. The Minimum preset does not set the warm-up row; it leaves it at `auto`. An adapter rule may name `warm_up`: Radeon Pro 5300M on
    macOS, a software renderer and a processor device say `off`, written after their preset. The safe start's Minimum rung writes
    it off too, unless a command-line flag forced it on.
15. A pass that died comes up with the warm-up off, then Minimum, Mobile, Compatibility. There is no rung "without the heavy kinds".

## Why
The kinds are drawn, so each one left out compiles under the player's feet: on Minimum without the warm-up one frame held
12.4 s. A warm machine should have the world ready in about the time the map takes to load.

## Consequences
- How the list of kinds is made, and that nothing from earlier play feeds it:
  [0271](0271-the-held-set-is-generated-from-the-game-s-catalogues-a-kind-drawn-but.md).
- What else Play waits for: ADR 0469. Which shaders ship baked: ADR 0477.
- Item 12 is the rule, a warm start included (the user, 2026-12-22: "Play at the moment waits for warm up"). Item 11 says what the code
  does today: it still opens Play on a start proven warm. Bringing the code to the rule is open work.
- A way back into a barely loaded game after a crash is a later talk with the user.

## Replaces
- 0242: carried in 7-11, 13. Dropped: its item 5 (its own item 9 replaced it); the measurements.
- 0243: replaced whole. Item 1 (only shipped kinds hold, twins and recorded kinds in the tail) by 0419; item 2 (recorded kinds) by
  0271, which ended the per-machine record; item 3 (Play waits for the tail) by 0242's item 9 and 0419.
- 0410: carried in 4, 14.
- 0419: carried in 1, 2, 8 (its item 3, the tail), 15. Dropped: its item 2 and the player's use of LET ME IN (0429); the `setting` need (0420); the
  kind counts (they change).
- 0420: carried in 2-6. 0429: carried in 12.

## Sources
ADRs 0242, 0243, 0410, 0419, 0420, 0429; FIX.1415; `src/runtime/render/shader_warmup.gd`, `feature_groups.gd`, `start_ladder.gd`,
`compile_wait.gd`, `src/runtime/world/land_bake.gd`;
docs/current/world-streaming.md; docs/renderer-choice.md.
