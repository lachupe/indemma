---
status: current
checked: 2026-12-17
---
# Current project decisions

This page summarizes [accepted decisions](../adr/INDEX.md). Follow amendments at the source.
[Superseded records](../adr/archive/README.md) explain earlier behavior.

Check open work in the [ticket tracker](../agents/issue-tracker.md) and implementation boundaries
in [contracts](../contracts/README.md). Preserve task IDs when recording a change.

## Track direction and settlement studies (2026-12-21)

[ADR 0448](../adr/0448-track-the-player-outcome-from-discussion-through-review.md) keeps discussion with
the lead and the current outcome and next proof in one ledger plan. Check it at resume, steering, dispatch,
landing and review. [ADR 0449](../adr/0449-settlement-studies-prove-relationships-across-views.md)
requires settlement studies to connect geography, buildings and travel and show the result across views.

## Summit heights (2026-12-20)

Classify summits from room descriptions. Compare each summit with its immediate surroundings and
keep a described climb between adjacent high rooms ([ADR 0443](../adr/0443-summits-follow-descriptions-and-stand-over-their-immediate-surrounding.md)).

## Alpha-ready: the clean sheet (2026-12-17)

[ADR 0417](../adr/0417-the-game-is-alpha-ready-when-the-backlog-is-at-zero.md): stabilization ends at zero open FIX
tickets, then zero open MAPEDIT tickets, each fixed at its cause, tested, verified and closed; meanwhile the unfinished
topics are finished, all PERF tickets implemented and all required models made and installed. That is "ready for alpha
testing"; the user then tests from a clean sheet. Every ticket worked gets a camera view or a named test; one picture run
covers the tickets waiting on pictures; a change nothing on screen shows closes on its test, a visible fix on the
verifier's before/after pictures, and the user looks at the doubtful ones in batches.

## Spatial sound

[ADR 0380](../adr/0380-local-sound-and-reverb-follow-the-listener-through-known-open-exits.md) gives nearby sound and reverb to the listener, including the peeking ghost. Music follows the body. Room sound travels through known open exits. Named bearings stay in their source rooms. Placed shots and points share the moving listener's distance curve.

## Main view and room controls

[ADR 0381](../adr/0381-left-drag-pans-the-main-view-and-room-controls-move-under-the-minimap.md) sets left drag to pan and adds Reset view.
Room artwork sits under the minimap. The gear holds the room mode setting.

## Prop order

[ADR 0395](../adr/0395-prop-kinds-with-a-spacing-choose-their-slot-before-a-room-s-other-loos.md) ("Lamps first", 2026-12-16): prop kinds with a `spacing`, the street lamps, choose their slot before a room's other loose props, in the window and in the bake's prop plan alike.

## Front stairs at a face

[ADR 0424](../adr/archive/0424-a-front-stair-at-a-face-the-room-s-flat-ground-reaches-its-foot.md) ("Flat runs to stair", the user 2026-12-17, FIX.977): a front stair at a face of the land or a frame front keeps its spot, and its room's flat ground reaches out to the stair plus the footing margin, past the room's block but never onto another room's core. It revises [ADR 0287](../adr/archive/0287-a-default-front-stair-stands-the-footing-margin-inside-its-room-s-bloc.md) in part.

## Side tiles baked as chunks

[ADR 0415](../adr/0415-side-tiles-become-baked-chunks-a-python-step-decides-model-free-rows-p.md) (FEAT.655): bake step 8c decides the side tiles' model-free rows per 64-unit tile from the tile pieces 7s puts in the store, again only where a tile's stamp moved; 8ce writes `side_chunks.bin` with an index for single-tile reads. The game fills ready buffers with the models' facts and masks rows by knowledge. A row carries the side piece's variant the bake chose (ADR 0331); the game picks no model.
[ADR 0428](../adr/0428-rooms-become-baked-chunks-every-room-s-static-parts-made-once-kept-in.md) (FEAT.664): rooms follow the side tiles: static parts as rows per room in the bake, made once at Loading and kept in RAM, a ring handed to the renderer; the live layer (doors, fills, lights, labels, fade twins, figures) stays nodes; knowledge masks or re-produces on a worker, never on the main thread.

## Streaming during play

[ADR 0369](../adr/archive/0369-share-spare-scenery-time-across-waiting-queues-without-delaying-play.md)
shares available scenery time by proximity and waiting age. Commands and text retain priority.
[ADR 0387](../adr/archive/0387-give-quiet-play-spare-frame-time-for-nearby-scenery.md)
allows a quiet stationary view with substantial work waiting to target a 40 ms frame.
See the [Performance track](../plan/room-build-track.md#runtime-streaming) for order and evidence.

## Loading and memory caches (2026-12-16)

[ADR 0404](../adr/archive/0404-the-game-requires-a-models-cache-and-a-constructed-rooms-cache-of-4-to.md): the game requires a
constructed-rooms cache of 4-8 GB, sized from free memory at start (about 14 GB with the game). Amended the same day
by the user ("Skip the 4Gb, just make sure we always preload all models"): the models cache has no size limit; a
"Loading models" start step loads every model the world can use and never releases it, and Play opens only once they
are all in (shaders may finish after). A read after the step is counted and warned of. Revises in part ADRs 0244 and
0316. Plan: [loading track](../plan/loading-track.md).

[ADR 0445](../adr/archive/0445-prepare-the-minimap-before-play.md) adds minimap preparation to the steps required
before play. The starting view and the room data allowed by the character's map mode must be ready.

## Bake windows (2026-12-17)

Bakes run in two daily windows, cut-offs 13:00 and 22:00 (ADR 0421): one package per window holds every gated bake branch
handed over before the cut-off. Between windows only branches that need no bake land; a late branch waits for the next
window. A red is fixed at once and the same package continues; nothing is thrown away or baked again.

## Durable coordinator and status (2026-12-15)

[ADR 0368](../adr/archive/0368-status-reporting-is-durable-and-independent-of-agent-harnesses.md): the persistent board service
owns state refresh and, when explicitly assigned, launches bounded coordinator invocations through a harness adapter.
One invocation holds landing authority at a time. Registration is observation, never assignment. Reports belong on the
board; acknowledgements mean read, explicit action requests require completion. A topic opens across the board with ticket
priorities, dependencies and calendar history. Planned and spent hours come from explicit ticket records.
The service follows up on stalled work and requests separate worker and reviewer evidence during active work.
[ADR 0446](../adr/archive/0446-coordinator-runs-on-direct-messages-and-its-own-calls.md) wakes the coordinator for user and session messages addressed to it, its own job endings and landing outcomes, explicit retries and bake cutoffs. Automated reminders wait in the inbox. Use brief status views and low effort on Claude and Codex.
The Arch service launches fresh workers for queued tickets within disk, parallel and usage limits.
[ADR 0399](../adr/archive/0399-board-workers-off-the-user-provides-sessions.md), 2026-12-16: managed workers are off for now (limit 0); the user provides the sessions and the coordinator keeps running from the service.
[ADR 0405](../adr/archive/0405-board-started-claude-workers-run-with-a-shell-the-run-time-is-their-li.md), 2026-12-16: a board-started Claude worker runs in auto mode with Bash; the 30-minute run time is its limit, no turn cap.
[ADR 0418](../adr/0418-worker-types-are-defined-once-and-written-for-every-agent-harness.md), 2026-12-17: the worker types (ADR 0412) are defined once in docs/agents/types and written for Claude, Codex and Antigravity; `tools/status_providers.py start` starts one on any provider; `tools/workspace_links.py` links the workspace to the workflow checkout, which follows main.
[ADR 0442](../adr/0442-codex-discovers-one-skill-index-and-reads-individual-skills-on-demand.md) limits Codex discovery to indemma-index. Read the selected procedure through the [skill catalogue](../agents/skills.md). Claude retains individual shortcuts.
[ADR 0388](../adr/archive/0388-per-account-worker-allowances-on-arch.md) adds per-account limits for managed worker starts, topics, parallel work and quota reserves.
[ADR 0389](../adr/archive/0389-optional-token-limits-for-managed-workers.md) makes local token limits opt-in. Provider reserves and timeouts still apply.
[ADR 0390](../adr/0390-topic-cards-separate-current-work-from-report-history.md) groups topics by current activity and keeps historical blockers in report history.
[ADR 0391](../adr/0391-track-readiness-follows-independent-ticket-dependencies.md) keeps ticket dependencies and pickup capacity separate for track readiness.
[ADR 0392](../adr/0392-waiting-only-lists-finished-landing-handovers.md) reserves Waiting for explicit landing handovers until pickup.
Workers return a report and preserved checkout to the coordinator for review.
A disputed design check holds the affected branch at handover. See FEAT.620 and the status manual.
[ADR 0398](../adr/archive/0398-board-deploys-never-wait-for-a-bake.md): board deploys never wait for a bake. Jobs leave their starter's cgroup, the service and the coordinator use separate checkouts, the board moves to its own repository (FEAT.645), the user's Issues list shows only what the coordinator raises (FEAT.646), and a ticket branch lands only with a `Fixes:` or `Root:` trailer (FIX.1189).

[ADR 0379](../adr/0379-reconcile-active-assignments-separately-from-topic-ownership.md) (revised in part by [ADR 0441](../adr/0441-explicit-in-progress-and-handed-over-ticket-stages-pickup-assignment-a.md)) keeps automated reconciliation of active assignments.
The service warns inactive assignees after 24 hours and releases safe assignments after 72 hours.
Ambiguity goes to the coordinator. Failed verification returns work to the open backlog with findings.
Under [ADR 0441](../adr/0441-explicit-in-progress-and-handed-over-ticket-stages-pickup-assignment-a.md), active work uses explicit stages `in-progress` and `handed-over` (shown separately on the board with owner, worktree basename, and branch), pickup sets `owner` to the picking-up session's clean name, release/closure clears stage fields and session-assigned `owner`, and all ticket work goes through the ticket skills and scripts.

## Refinement and review (2026-12-15)

[ADR 0370](../adr/0370-route-new-bugs-and-map-edits-by-the-evidence-needed.md) separates future verification from
the existing backlog. [ADR 0371](../adr/0371-refine-and-independently-review-every-new-ticket-against-topic-and-reg.md)
requires topic and ticket acceptance criteria, risk-based tests and independent review for all new work.
Use [the ticket procedure](../agents/issue-tracker.md). A fresh session may use the same available model.
[ADR 0437](../adr/0437-third-party-reviews-use-a-paste-and-download-bundle-and-always-ask-the.md) adds an optional
paste-and-download third-party review path via `tools/ext_review.py` (advisory reports, or user-confirmed `--apply`
formal ticket reviews under `external:<name>`); agents must ask the user first and never block if they are away.
After approval, `tools/chatgpt_review.py` prepares the ChatGPT prompt, accepts a paste or downloaded review,
and always asks before applying a formal review.

## Worker tests (2026-12-19)

[ADR 0436](../adr/0436-fixed-test-lists-for-quick-land-and-full-map-gates.md) replaces the dynamic Python test picker
with explicit fixed lists (via a planned gate-list helper and two planned list files, not yet on main): a quick list
(worker feedback, target <= 60 s), a landing list (hand-over and landing gate, ~1-3 min), and `tests/tiers.txt` +
`python_unittests` (full/map verifier, overnight or when requested). Revises in part
[ADR 0378](../adr/0378-a-one-minute-worker-gate-with-broader-checks-at-landing-and-in-the-ver.md) and
[ADR 0409](../adr/0409-before-please-land-a-branch-runs-the-landing-selection-once.md).
See [tests and gates](../manual/tests-and-gates.md).

## Session coordination

Start from [AGENTS.md](../../AGENTS.md) and `tools/status.py brief`. Use the board for messages and the
[current topic handover](../manual/status-board.md#topic-handover). Tickets preserve original requests,
answers and evidence. See [ADR 0366](../adr/0366-use-the-status-board-for-all-project-messages.md).

[ADR 0455](../adr/0455-work-runs-in-opus-subsessions-and-codex-only-makes-images.md), 2026-12-22: main sessions hold topic,
plan and checks. Work runs in subsessions on Opus at medium effort, which may start Sonnet workers. Codex only generates
images. DeepSeek is not used for now. Revises in part ADRs 0160, 0371 and 0418.

## Stage 2 of the bake

[ADR 0346](../adr/archive/0346-every-bake-step-reads-only-its-in-folder-and-writes-only-its-out-folde.md)
keeps planes and faces in step 7. Paint, ring gates, cover, side pieces and the cave shell each run
as a separate step. [FEAT.604](../tasks/backlog/features/FEAT.604.md) tracks resume verification.

## Geometry editing and visual acceptance

ADRs: [0010](../adr/0010-edits-are-overlay-entries.md), [0019](../adr/0019-remove-bug-class-at-source.md), [0063](../adr/0063-verify-tickets-on-pictures.md), [0064](../adr/0064-judge-the-whole-room.md), [0070](../adr/0070-pictures-then-tests.md), [0080](../adr/0080-one-gate-one-bake.md).

Current priorities and sequencing live in [goals](../plan/goals.md). When a feature depends on final room positions,
settle the geometry first. Check the drawn result and interaction as well as layout.

Preserve reproducible before/after edits, their reasons, undo, and named places to
look at. Headless tests establish geometry behavior; they do not establish that the
map, editor, miniature entrance or first-person view reads well on screen.

Evidence: [archived plan and geometry backlog](../history/todo-before-2026-10-12.md#1-geometry-and-editing-tools),
[visual acceptance checks](../current/testing-and-tools.md#visual-checks),
[geometry commands](../current/editor-and-map-edits.md#the-commands).

## Hand-chosen bridge models

[ADR 0332](../adr/0332-a-hand-chosen-bridge-model-is-never-swapped-out-by-a-fix-or-a-verifier.md): a bridge row's `model`
is never swapped out by a fix, a verifier or a rule; a disagreeing picture becomes a question to the user.

## Map truth, coordinates and editing

ADRs: [0265](../adr/0265-the-map-is-our-own-text-seed-in-git-mmapper-s-export-is-an-import-into.md), [0010](../adr/0010-edits-are-overlay-entries.md), [0203](../adr/0203-outdoor-up-down-rooms-that-are-truly-stacked-may-sit-on-a-storey.md), [0017](../adr/0017-one-baked-height-field.md), [0018](../adr/0018-no-storeys-for-outdoor-heights.md).

- The [map seed](../current/map-seed.md) owns integer coordinates, rooms and exits. Intentional hand-flattened subareas
  remain intentional. Float placement, local frames, scaling and 3D presentation
  belong in Indemma; do not merge the abandoned MMapper float-layout experiment or
  integer reshaper as a shortcut.
- A room is a rectangle in its authoring frame. Schema 3 `position.at` is its
  **centre**, in floating-point cells; `size.cells` is its rectangle size. Contents
  scale and rectangle dimensions are distinct. The built rectangle design overrides
  the September geometry review's older coordinate assumptions.
- Edits are reversible overlay entries with origin/evidence, not destructive changes
  to the source map. Preserve the reason a prop exists: seeded, read, hand placed or
  observed live. A single odd place gets a deliberate hand entry rather than a new
  global rule.
- Use the shared geometry operations for panel controls, commands and headless tools.
  Scripted edits must be plan-able and checkable; apply and undo keep their journal.
  Refer to stable room keys, and preserve stale/dead-key diagnostics instead of
  silently addressing a different room after an export is renumbered. Fingerprints
  are content-based stand-ins, not permanent identities.
- The minimap deliberately stays a 2D MMapper-grid view: terrain, roads, shops,
  guilds, walls, doors, one-way markers and lines between rooms
  that are not a plain step apart and the mapper's texts, lines and arrows, in our own
  strokes, never MMapper's icons. It reads its grid only through MinimapSource (fact
  minimap.cell). The 3D layout's float coordinates do not replace that contract.

Evidence: [archived standing rules](../history/todo-before-2026-10-12.md#rules-every-item-respects),
[room rectangles](../current/map-layout.md#rooms-as-rectangles), [OverlaySchema](../../src/shared/map/overlay_schema.gd),
[local-space frame model](../current/map-layout.md#frames-and-local-spaces),
[GeometryOps](../../tools/edit/geometry_ops.gd),
[key binding](../../src/shared/map/overlay_keys.gd).

## Directions, miniatures and instances

The [Prancing Pony](../adr/0382-build-the-prancing-pony-at-bree-scale-and-use-its-look-across-bree.md)
keeps its five playable rooms at Bree scale. Its model guides the appearance of the
[city house kit](../adr/0384-city-house-kit.md). Combine complete roofed houses and reusable parts
so a house can serve as an instance entrance, a miniature or a placeholder.
[ADR 0439](../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) requires shared engine rules for terrain, door operation and house geometry. Bree is the first test scene. The prototype hold remains until the user checks it again.
The kit has its own goal, the [House kit track](../plan/house-kit-track.md) (the user, 2026-12-18): a prototype of Bree's streets in the house lab first, with the Bree, Fornost and Tharbad studies linked there.

A way whose words name a ladder, a rope or a climb is always drawn as that climbed kind: against its support ([0228](../adr/archive/0228-a-climbed-way-stands-against-something-a-bridge-s-way-down-is-a-ladder.md)), else standing free, never turned into stairs, a slope, a hole or a trapdoor ([0408](../adr/archive/0408-a-ladder-named-in-the-words-is-always-drawn-as-a-ladder.md), the user 2026-12-17, FIX.1207).

Never a single archway anywhere: an arch or doorway frame is drawn only inside a wall standing on both its sides; where none stands, no arch piece is placed ([0427](../adr/archive/0427-never-a-single-archway-anywhere.md), the user 2026-12-17, FIX.1241; revises [0038](../adr/archive/0038-archway-whenever-named.md) in part).

ADRs: [0014](../adr/archive/0014-exit-directions-are-hard.md), [0045](../adr/archive/0045-layered-places-follow-exits.md), [0023](../adr/archive/0023-prefer-instance-over-miniature.md), [0044](../adr/archive/0044-underground-places-are-instances.md), [0406](../adr/archive/0406-a-squeezed-space-with-ways-up-or-down-or-over-storeys-is-an-instance-a.md), [0046](../adr/archive/0046-instances-are-first-class.md), [0043](../adr/archive/0043-cave-mouth-faces-its-exit.md), [0083](../adr/0083-cave-hints-become-shape.md), [0086](../adr/archive/0086-shire-houses-follow-shire-culture.md), [0081](../adr/archive/0081-deathtrap-hard-override.md).

- **Direction first.** Check an exit's declared direction before other hints. An up
  exit normally goes up, and a down exit down. Description-backed outdoor or mine
  exceptions remain possible; make them explicit and inspectable rather than
  weakening the map-wide direction check.
- For a non-stacked up/down connection drawn beside its partner, the accepted
  presentation is one narrow flight in the lower room facing the upper room; the
  upper room shows the return arrow. The flight must meet the floors' gap. Border
  ledges and existing stairs must not gain duplicate flights.
- Prefer an Instance; a Miniature only where two or three rooms must fit into one
  cell (the user, 2026-10-21: an estimate, overridden by hand where it looks wrong).
  Small places whose rooms fit at full size are drawn in place.
  Visible miniature doors are walked through.
- A space squeezed below full fit with exits up or down, or over storeys, is an instance; a space inside an instance stays
  in it (one instance stays one instance; storey rendering is the fix there); full-size miniatures stay as they are until
  the user decides them place by place (the user, 2026-12-16, [0406](../adr/archive/0406-a-squeezed-space-with-ways-up-or-down-or-over-storeys-is-an-instance-a.md)). A portal/instance is a distinct
  presentation choice, with an appropriate entrance, model and surroundings.
- Inside an instance, huts or buildings standing beside each other are separate buildings, with or without a way between
  them; they are one building only where a hand's `one_roof` on the space says so, as for the east priest's temple (the user,
  2026-12-19, [0434](../adr/archive/0434-inside-an-instance-two-buildings-join-only-by-a-hand-s-one-roof.md), revising part of 0334).
- A side-entered miniature is walked in the parent world since R3; older prose
  describing entry into its separate inside is superseded. Authoring coordinates
  still belong to its own frame. Vertical spaces and portals may retain separate
  drawing frames; do not collapse these cases into one rule.
- A miniature's shell may stand over its rooms and come off when the player enters.
  A miniature named for one tree stands in a trunk, its opening at the way, which comes off inside (2026-12-04,
  [0440](../adr/0440-a-miniature-named-for-one-tree-stands-in-a-trunk-with-its-opening-at-t.md)).
  A cave mouth should read as an opening in rock; a door set in rock is not made into
  a free-standing portal merely because a model is available.
- Keep the skull marker. Draw falls as pits and other death traps according to their description.
  Omit red plates, city textures and roads in death traps. A room under a bridge
  is below its deck at the river's level. Hobbit-hole architecture belongs to the
  Shire; outside it use the place's own house type, except a room whose own name says it is a hobbit's home ("hobbit
  hole", "smial"), which is hobbit-built anywhere (ADR 0422, the user 2026-12-17).

Evidence: [archived geometry and instance choices](../history/todo-before-2026-10-12.md#1-geometry-and-editing-tools),
Oct 11 direction-first landing (archive: history/changelog-through-2026-10-11.md#2026-10-11--direction-first-the-farm-house-the-fissure-bridge-fornosts-small-houses-the-exit-direction-check-the-stack-proposals-branch-farm-and-directions (git tag docs-archive-2026-10-21)),
[ways up and down](../current/ground-and-ways.md#ways-up-and-down) (their direction and facing-way checks were deleted 2026-10-21),
[spaces as rectangles](../current/map-layout.md#frames-and-local-spaces),
[shell presentation](../../src/runtime/world/local_space_root.gd).

## Overlays, readings and the land

ADRs: [0010](../adr/0010-edits-are-overlay-entries.md), [0008](../adr/archive/0008-readings-override-pandora.md), [0020](../adr/archive/0020-pandora-layer-applied-and-done.md), [0047](../adr/0047-readings-use-all-room-data.md), [0055](../adr/0055-never-drop-data.md), [0017](../adr/0017-one-baked-height-field.md), [0053](../adr/archive/0053-land-follows-passability.md), [0052](../adr/archive/0052-exits-decide-passage.md), [0050](../adr/0050-bake-order-water-first.md), [0033](../adr/0033-drop-rivers-not-raise-banks.md).

- [ADR 0447](../adr/archive/0447-standing-grain-reaches-knee-height-on-open-walking-areas-and-ways.md) allows knee-high standing grain on outdoor walking areas and ways. Keep marked roads, walled doors and field margins clear.
- Later authored layers override earlier ones field by field; the edited file is
  last and saving records its differences from the base. The actual order is
  `MapOverlay.DEFAULTS`, not a prose shorthand such as “readings always win”.
  Explicit accepted corrections above hand/Pandora layers are possible and must
  retain their evidence. `found.json` is derived rule state kept separately.
- Generated shipped layers are regenerated by their producer, not casually patched
  by hand. Refresh the found/bake inputs after a relevant layer change through the
  designated writer; keep map/rules/layer hashes and stale diagnostics.
- [ADR 0118](../adr/archive/0118-pandora-only-seeds-positions.md) makes
  `data/overlays/pandora_seed.json` a source of initial positions. Readings, hand changes and solves
  can move them freely. The original source is preserved in `data/world/readings/retired/pandora.json`.
- Structured room readings retain supporting quotes and can be checked again.
  MUME flags are hard facts; a single player's log is not the specification. The
  long-term decision is to reuse stored reading facts instead of repeatedly
  guessing geometry from dynamic keyword rules.
- `look_sky` corrects appearance without changing the structural `sky` used by
  space/layout rules. MUME SUNDEATH/NO_SUNDEATH constraints still apply. Do not
  migrate a place out of an accepted hand/Pandora frame just to correct its look.
- Heights serve play rather than geographic realism. Figures, props, walking and
  picking must agree with the ground actually drawn; the layout solver's floor and
  the rendered/eased surface are different stages. Water/bridge and miniature-land
  behavior must be preserved through bake and overlay changes.

- A facade (half-timbered upper storey, plinth, gable) is a finish of the one piece that owns its stretch of side, never a runtime layer
  of its own on a side line; TownFacades is deleted and the Bree upper storey returns as the town house kit's finish (FEAT.633)
  ([0402](../adr/archive/0402-a-facade-is-a-finish-of-the-wall-that-owns-its-stretch-never-a-separat.md)).
- One wall a stretch: each slot of a closed side stands one structural module, the owner's; the other room's side
  is a lining of that same wall, never a second module, and the bake's T10 fails two modules at one slot (FIX.793,
  the user 2026-12-16: "The double walls and bree houses upper parts seem to be the biggest issue.";
  [0403](../adr/archive/0403-one-structural-module-a-slot-the-other-room-s-side-a-lining-of-the-sam.md), with ADR 0402).

- Use one wall dressing per complex. In general, an area flagged `complex` wears its
  people's wall kit in every walled room, or the natural rock where a room's own words or type say so; "rough" walls or a neighbour's
  look never switch a room (`ComplexRule`, FIX.537; `tools/dressing_census.gd` lists the rooms that differ and why). A natural cave inside a complex is stated natural by hand: in the Blue Mountains halls
  Gabil Felak and its pool wear rough natural rock, the user's choice of 2026-11-29 ([0104](../adr/archive/0104-one-wall-dressing-per-complex.md),
  [0166](../adr/archive/0166-gabil-felak-rough-natural-rock-rest-of-the-halls-dwarven.md)).

Evidence: [overlay loading](../../src/shared/map/overlay_io.gd),
[layer order](../../src/shared/map/map_overlay.gd),
[found layer and its refresh](../current/map-knowledge.md#the-found-layer),
[stored reading decisions](../current/map-knowledge.md#the-found-layer),
[ground contract](../current/ground-and-ways.md#contracts),
[sky rules](../../tools/found_gd/rooms/sky_rule.gd),
Oct 10 look-only sky (archive: history/changelog-through-2026-10-11.md#2026-10-10--wire-whats-read-package-3b-the-look-only-sky-todo-b6-p3b-y8-y22 (git tag docs-archive-2026-10-21)).

- The coast stands back from every dry room of the world: no sea in a dry room's rectangle, a wandering shore round the rooms the
  sea stood in, the water kept under decks, bridges and rooms of water ([0414](../adr/0414-the-coast-stands-back-from-every-dry-room-decks-bridges-and-rooms-of-w.md), the user 2026-12-17, FIX.673).

## Readability, discovery and figures

ADRs: [0012](../adr/0012-muted-tolkien-art.md), [0003](../adr/0003-no-straight-lines-in-nature.md), [0011](../adr/0011-discovery-hides-undiscovered.md), [0344](../adr/0344-core-hud-keeps-room-awareness-visible.md), [0226](../adr/0226-tooltips-name-never-explain.md), [0298](../adr/archive/0298-old-gpus-and-the-release-first-preset-by-a-launcher-table-crash-report.md), [0077](../adr/archive/0077-detailed-hand-painted-models.md), [0075](../adr/0075-tolkien-sources-not-rings-of-power.md), [0090](../adr/0090-default-figure-playable-race.md).

- Muted, earthy Tolkien art; stronger regional identity where appropriate, not
  cartoonish or modern. Lighting, mood and palette must not obscure the readable map.
  Natural ground transitions, woods, shores, cliffs, slopes and hedge outlines
  wander; straight edges are for built things. Roads must still meet their exits.
- Discovery hides undiscovered content, including names, room geometry, exit marks,
  models, cover and any land footprint that reveals an unentered miniature.
  Follow `DiscoveryPolicy` for an entrance known separately from its interior;
  see the remaining wording distinction below.
- Everyone in the player's room remains visible, with nobody behind the player or
  camera. Character art uses Meshy/Quaternius with Tolkien-specific additions;
  Standout 7 was removed. Preserve original models and provenance.
- New art stays close to reality, muted and worn, with the player models as the yardstick
  ([ADR 0454](../adr/archive/0454-new-art-stays-close-to-reality-muted-and-worn-with-the-player-models-a.md)): natural proportions and
  materials, not a photograph, not cartoonish, not high fantasy, never low-poly, faceted or a Kenney/Quaternius kit look. The shared wording is `tools/meshy/family.json` `looks`; models made before stay.
- Dwarf figure height is **1.25**, superseding the older approximate 1.35 prompt;
  the troll baseline is 2.6. Dwarven furniture fits dwarves while walls follow the
  game's wall grid. A place's culture/condition selects fitting props: the Blue
  Mountains city must not become a rustic timber village by random kit selection.
- Small restrained labels; letter keys and Tab are for play, camera/view/interface
  actions go in menus. Tooltips can name controls, explain disabled states and show game
  information. Put general help in the guide.
- Dialogs leave the avatar, Room Info, Log, open left panels, action bar and Stats visible.
  They may cover the minimap. Combat does not interrupt a dialog.
- Room Info's default width is the log column; the user drags it to any width and it is kept. Rows stop
  wrapping at 80 monospace characters (the user, 2026-12-16, [ADR 0394](../adr/0394-room-info-s-default-width-is-the-log-column-the-user-drags-it-freely.md)).
- The twelve slots ship with no key; the quick action buttons are on Alt+1 to Alt+6 ([0452](../adr/archive/0452-slots-ship-with-no-key-the-quick-actions-on-alt-1-to-alt-6-and-f11-is.md)). Only these shipped keys exist: no other
  key layout is shipped or offered (the user, 2026-12-12, ADR 0338).
- The shipped letters: a plain letter acts (tell T, reply R, group tell G), Alt with a letter is its alternative, Ctrl
  with a letter sets a variable or a mode (Ctrl+T target, Ctrl+D door, Ctrl+W wimpy, Ctrl+L the view). Tells are plain
  `#prompt` bindings over the read-only `$tell` and `$tellers` (the user, 2026-12-19,
  [ADR 0430](../adr/archive/0430-ctrl-sets-a-letter-acts-alt-is-the-alternative-tells-are-prompt-bindin.md)).
- One Group window sets who of the group is shown and how: core cards (shipped 4), small three-line bars up to most
  shown (shipped 11), hidden, or waiting until enabled; hidden means hidden on the minimap and in the world too. Kept per
  profile ([ADR 0393](../adr/0393-the-group-view-one-owner-of-how-each-group-member-is-shown.md)).
- Players can rebind command line shortcuts and camera gestures. Starter files teach door commands and
  group chat. Players can import personal rules for all characters or just the current character.
  See [ADR 0359](../adr/archive/0359-personal-rules-are-player-imports-and-starter-controls-are-editable.md).
- Use smaller street flags. Judge scale against the same person and building at walking and playing distances
  ([ADR 0385](../adr/0385-judge-town-paving-scale-against-people-and-buildings.md)).
- The world should read as a living, hand-painted atlas. Group detail progressively with distance
  ([ADR 0373](../adr/0373-a-living-hand-painted-atlas-changes-artistic-treatment-with-viewing-di.md)).
  Keep the same 3D elevations, silhouettes, occlusion and picking throughout the blend
  ([ADR 0377](../adr/0377-the-atlas-keeps-the-height-of-the-3d-world.md)).
  Trial the shift to cartography beyond the bird’s-eye view, in the main world only
  ([proposal 0376](../adr/0376-try-the-atlas-beyond-the-aerial-view-in-the-open-world.md)).
  Use proofread zone and location briefs, repeated place passes and player findings
  ([ADR 0374](../adr/0374-zones-and-places-get-proofread-art-briefs-and-repeated-looksmaxing-rou.md)).
- Lighting and shadow controls show the active result and explain performance costs
  ([ADR 0372](../adr/0372-graphics-shows-the-active-lighting-and-shadow-choices-and-explains-the.md)).
- First-run graphics settings depend on hardware and adapter overrides. See the
  [renderer selection rules](../renderer-choice.md). Default render resolution
  is now 100% on every adapter; automatic 75% is superseded. Respect explicit
  settings. Default model texture detail is High.
- The Minimum preset warms the minimal shader set; only the adapter rule for failing cards and the safe start
  write the warm-up off ([ADR 0410](../adr/archive/0410-the-minimum-preset-warms-the-minimal-shader-set.md)).
- Every drawn shader kind whose feature is on compiles before the player enters, on every scope and preset;
  every start waits for its warm-up: the LET ME IN button is hidden
  ([ADR 0419](../adr/archive/0419-every-drawn-shader-kind-compiles-before-the-player-enters-let-me-in-le.md),
  [ADR 0429](../adr/archive/0429-the-let-me-in-button-is-hidden-every-start-waits-for-its-warm-up.md)).
- A Graphics row's choice (water, clouds, atmosphere) is a feature: the chosen one compiles at start on every scope,
  another compiles on Apply while the old look stays shown
  ([ADR 0420](../adr/archive/0420-a-graphics-row-s-choice-is-a-feature-the-chosen-one-compiles-at-start.md)).

Evidence: [archived standing rules](../history/todo-before-2026-10-12.md#rules-every-item-respects),
[visual checks](../current/testing-and-tools.md#visual-checks),
[miniature discovery regression](../../tests/miniature_ground_smoke.gd),
[DiscoveryPolicy](../../src/runtime/profile/discovery_policy.gd),
[archived asset choices A.12](../history/todo-before-2026-10-12.md#a-assets-and-licences),
[current key defaults](../../data/config/system/keys.txt),
[renderer decisions](../renderer-choice.md#render-resolution-2026-10-11).

## MUME boundary and durable state

ADRs: [0265](../adr/0265-the-map-is-our-own-text-seed-in-git-mmapper-s-export-is-an-import-into.md), [0034](../adr/archive/0034-one-mmapper-version.md), [0213](../adr/0213-one-line-engine-recognise-the-player-s-rules-destinations.md), [0302](../adr/0302-the-client-language-stays-powwow-form-one-line-engine-in-the-libraries.md), [0120](../adr/0120-mmapper-flags-are-game-facts.md), [0121](../adr/archive/0121-mume-parsing-and-commands-live-in-mmapper.md), [0122](../adr/archive/0122-every-mume-reply-may-be-paged.md), [0123](../adr/archive/0123-affects-tracked-from-their-messages.md).

The shared C++ libraries parse MUME text for both hosts. The client receives documented `MMapper.*`
packages; consume additions with labelled stubs if their feature comes later.
Protocol capabilities distinguish older servers from unavailable gameplay facts.
Affects are tracked from up/down/refresh messages, not invented durations; character
modes use GMCP. `data/mobs/mobs.json` is the mob database itself.

The client uses powwow-style command syntax. Rules are lines in configuration files. The shared
line engine handles log rules, gags and highlights. See [session and protocol](../current/session-and-protocol.md)
and [player configuration](../current/player-guide.md).

## Player requests and their pictures

ADRs: [0250](../adr/0250-bug-tickets-carry-engine-errors-and-system-information-change-requests.md), [0438](../adr/0438-request-pictures-show-the-whole-screen-hud-and-text-included.md).

A picture that goes with a player request (#createticket, mrequest) is the whole screen as the player saw it when
typing the command, HUD windows, chat and log text included; the picture question says so and Ask / Always / Never
stay the player's choice (FEAT.686, replacing FEAT.363's 3D-view-only picture).

## Repositories and where files live

Follow the [repository and storage guide](../manual/store-and-machine.md#where-a-file-goes).
Tickets stay in Indemma. Events and messages go to the board (ADR 0306). Knowledge stays private
and whole (ADR 0141). Older provenance in `data/` may name the old image-batches, gem-studies or
statues folders. Look in the knowledge repository under `generations/image-batches/`,
`readings/gem-studies/` or `proposals/statues/` respectively.

## Open decisions

[Proposals](../adr/INDEX.md#proposals) require a decision before they can set policy.
Check the ticket and subsequent decisions before reopening an item from the
[historical decision queue](../history/todo-before-2026-10-12.md#u-decisions-waiting-for-the-user).
