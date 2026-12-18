# 0419 — Every drawn shader kind compiles before the player enters; LET ME IN lets them in early
Status: accepted, revised in part by [0420](0420-a-graphics-row-s-choice-is-a-feature-the-chosen-one-compiles-at-start.md), [0429](0429-the-let-me-in-button-is-hidden-every-start-waits-for-its-warm-up.md); revises [0243](0243-a-first-start-waits-for-the-shipped-kinds-and-its-first-view-kinds-fro.md) in part
Date: 2026-12-17   Decided by: the user via the coordinator
Tags: perf, shaders, start-up   Tickets: PERF.126, PERF.132, PERF.18

## Evidence
The user, 2026-12-17, on the kinds that were drawn but not held: "Well, if they are needed - warm th3m up".
The user, 2026-12-17, on whether they hold the load or compile after it: "I'd say compile them. LET ME IN should for
sure allow already logging in before they finish".

## Context
ADR 0243 held the load only for the shipped kinds and the first view's kinds; the twins and the kinds tied to a place
compiled in a tail after the view, under its own time cap. PERF.126's first part named the kinds drawn but not held
and put them in the generated table with place and heavy needs, so a Minimum start held 129 kinds and left 106 to
the tail. The kinds in the tail were drawn in play, so each one compiled under the player's feet.

## Decision
1. Every drawn kind whose Graphics feature is on compiles before the player enters, on every scope and preset,
   Minimum included; the twins are drawn kinds and compile with the rest. A kind whose feature is off stays out
   (PERF.132).
2. LET ME IN lets the player in before the compile finishes; what is left compiles in the background after the view.
3. There is one list (`ShaderWarmup.pick`): no held set beside a tail. The tail runs only after LET ME IN or on a
   start proven warm (ADR 0242), and it has no time cap of its own.
4. The needs table holds two needs. `heavy` paces the compile: a heavy kind compiles last, alone in its batch, and
   is not kicked ahead with the light ones. `setting` names the Graphics row whose value leaves the kind out. The
   `place` need is removed, with the start room's place ordering.
5. The owners' rows in `data/render/warm_kinds.json` are regenerated whole by `tools/warm_kinds.sh`, so a need an
   owner withdraws leaves the table; `tests/warm_kinds_smoke.gd` fails when a row and its owner differ.
6. The start ladder's warm-pass rung "without the heavy kinds" and the device proof behind it are removed: a pass
   that died comes up with the warm-up off, then Minimum, Mobile, Compatibility.

## Why
The user's words above: the kinds are needed, so they are warmed; the player need not wait for all of them.

## Consequences
- Revises ADR 0243 in part: the first view's kinds are no longer the whole hold; every drawn kind is.
- A cold Minimum start on the shipped table compiles 235 kinds (93 materials) before entry and leaves out 2 whose
  feature is off, of 237 drawn (`tests/warm_pick_smoke.gd` prints these). The earlier split was 129 held and 106 in
  the tail; a figure of 307 with 72 left out counted the 70 twins twice.
- The `--warm-twins` flag, `held_and_later()`, `start_place()` and the ladder's `WARM_LIGHT` rung are gone.
- Load time on a cold start grows by the kinds that were in the tail; LET ME IN is the way in meanwhile.

## Sources
PERF.126 (Decisions and evidence, 2026-12-17); src/runtime/render/shader_warmup.gd; src/runtime/render/start_ladder.gd;
tests/warm_pick_smoke.gd; tests/shader_warmup_smoke.gd; the coordinator's notes, 2026-12-17.
