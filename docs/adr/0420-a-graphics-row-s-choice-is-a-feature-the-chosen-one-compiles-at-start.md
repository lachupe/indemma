# 0420 — A Graphics row's choice is a feature: the chosen one compiles at start, another on Apply behind the old look
Status: accepted, revises [0419](0419-every-drawn-shader-kind-compiles-before-the-player-enters-let-me-in-le.md) in part
Date: 2026-12-17   Decided by: this session (mume-59), derived from the user's words below
Tags: perf, shaders, start-up, render   Tickets: PERF.133, PERF.132, PERF.126

## Evidence
The user, 2026-12-17: "We nee to find out which shaders are in use and pre-compile all of them. Considering possible
live graphics change this becomes even more challenging."
The user, 2026-12-17: "If its minimal setting startup - do just minimal, and keep it this way. If its something like
arch our around that - compile the full pack."
The user, 2026-12-17: "Previously we compiled everything, even shaders that were disabled".
The user, 2026-12-17: "Well, if they are needed - warm th3m up" and "I'd say compile them. LET ME IN should for sure
allow already logging in before they finish".
The user did not rule on these rows; the session read a chosen row as needed, so it compiles on every scope.

## Context
ADR 0419 kept a kind out of the start when its `setting` need named a Graphics row value that leaves it out; the
water rows were the only ones and were written by hand. On Compatibility water low and high draw the plain shaders
(no screen texture there), yet the hand-written needs dropped the plain kinds and compiled the SSR ones nothing drew.
The clouds and atmosphere rows change the sky shader and the environment; a switch in play compiled them under the
player's feet, and land detail swaps the land shaders. PERF.132 gave the screen-wide lighting features a blind view
(FeatureWarm) that compiles a feature switched on in play while the old look stays.

## Decision
1. A row's choice is a feature in one table (`FeatureGroups.CHOICES`): water plain or SSR, flat or volumetric clouds,
   classic or enhanced atmosphere. The feature is the one the renderer actually draws (`FeatureGroups.shown_word`),
   so water low on Compatibility is the plain feature.
2. The needs table's `setting` need is replaced by `{"feature": NAME}`. Owners tag their kinds through
   `warm_drawn()` (the water shaders: `WaterShaders.warm_drawn`); the census writes the needs.
3. A start compiles the kinds of the chosen features only, on every scope; the other choices' kinds stay out.
4. Apply has one path for every row: `MapLighting.refresh_lighting` holds a row whose new feature is not compiled
   yet at its old word (`GraphicsSettings.hold`, kept in the project settings beside the choice and read by `GraphicsSettings.live`), and FeatureWarm compiles
   the new feature's kinds and environment in its blind view; the dialog row says "Compiling shaders"; when it is
   through the hold is dropped and the chosen look shows.
5. Scopes do not matter for these rows: the scope (minimum, laptop, full) decides only the screen-wide lighting
   groups at start. A row's choice is the player's own, so the chosen one is what the start compiles on any scope,
   and a switch is compiled on demand.
6. Land detail stays on LandBake's own warm (`LandBake.warm_step`), which compiles the bake and sampled shaders on
   hidden pieces in its own render target before the rings bind them, so nothing compiles at a draw. It does not keep
   the old land: on a change `release()` draws the land unbaked until the new bake fills.

## Why
The user's words: compile what is in use and keep a minimal start minimal; a live change must not stall.

## Consequences
- Revises ADR 0419 item 4: the `setting` need is gone; needs are `heavy` and `feature`.
- On Compatibility the water kinds that are drawn now compile at start.
- Land detail is not on FeatureWarm: the bake pipeline needs its own render target.
- On a full-scope machine a switch shows the old look for the compile time instead of switching at once.
