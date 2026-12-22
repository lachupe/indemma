---
id: "T.15"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.15"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5902-5933"
closed: "2026-10-29"
---

# T.15 The shared fast-tier runner leaks state between tests

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5902–5933

- **T.15 The shared fast-tier runner leaks state between tests** (F H · U M · I M · C S) *2026-10-04*: five tests run
  in a Godot of their own (`own` in tests/tiers.txt: weapon_assets, hover_card, keeper_card, figure_pool, thing_card)
  because an earlier test's timers or signal connections outlive it. A reset of those between tests would let them
  back in. Owner: Tools and resources.
  **Built 2026-10-04** (branch t15-runner-reset): between tests the runner runs time 50 times as fast for 5 s of game
  time (the leftover SceneTreeTimers and tree tweens fire there, in no test), puts Engine.time_scale back to 1, the
  root's size and content scale back, lets go of held mouse buttons and actions, and takes off what is connected to
  the tree's signals. figure_pool, thing_card and hover_card are back in the shared lists. Still `own`: weapon_assets
  (the carried 2H_Ranged_Aiming on the body it builds; its reference is not the cause) and keeper_card (after
  place_trade_smoke only; what carries the inn's price across is not found).
  **Later 2026-10-04:** hover_card went back to `own` (it failed twice more in the shared runner after T.15; the
  Coordinator). So three are still `own`: weapon_assets, keeper_card (after place_trade_smoke only) and hover_card.
  Next: trace what each picks up (archive: handovers/handover-2026-10-04/tools.md (git tag docs-archive-2026-10-21) has what was ruled out).
  **Second step 2026-10-04** (branch t15-shared-runner): five leaks found, each reproduced with a two-test list and
  green after. The frames' pacing (ground_model_fixture_smoke sets OS.low_processor_usage_mode_sleep_usec to 0: every
  later test ran unpaced; eye_height, unit_frame, thing_card), the wheel's bits left in the mouse mask (room_card's
  wheel_at(); hover_card's card never came up), RoomLayout.known_roles (place_trade's landlord answered a shop list;
  keeper_card's landlord was a shopkeeper), the pointer's last position, and the first frame after the drain stepped
  50 times as long. The runner puts them back (and a short list of static switches and memories, STATICS). Two were
  the tests' own: thing_card clicked a fighting orc while it still walked to its place (now waits until the figures
  stand still), weapon_assets sampled 2H_Ranged_Aiming after presentation_smoke had looped the shared clip (now samples
  it unlooped, as its file has it). Back in the shared lists: eye_height, unit_frame, thing_card, weapon_assets,
  keeper_card, hover_card. Still `own`: relief_scale, red even alone in some checkouts (the Coordinator) and the first
  test of its Godot both times in the runner, so no carry-over; not reproduced here; its message now says the drawn
  scale and the view's. Next: catch it failing with the new message.
  Between Godots (the Coordinator's question): every worktree's tests share one user:// (~/.local/share/mume3d-tests),
  and in it the space rules' cache (cache/spaces). Its key is the map's hash, the six SOURCES scripts and the
  constants; the rules also call MapPresentation (boundary, cave_mouth, room_text), RoomSky.sky_of, MapLighting,
  MapLayout (lay_out, realise, scale_of), RectIndex, GridSky, MapCatalogue.exits_of and OverlayKeys, which it does not
  hash. So a worktree on another commit can leave a result the next worktree's test reads as its own; relief_scale's
  made-up map (8f221a977f44) is cached there. Not proved to be relief_scale's or buildings_smoke's cause. Options: a
  user:// per worktree (losing the warm shader cache), or a key that hashes what the rules call.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
