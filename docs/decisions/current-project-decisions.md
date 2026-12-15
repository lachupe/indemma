---
status: current
checked: 2026-11-25
---
# Current project decisions

> **The record is [docs/adr](../adr/INDEX.md).** Each user decision has an Architecture Decision Record there with
> the user's words, the reason and what it superseded; this page is the short standing summary. Where the two
> differ, the newer ADR wins. Each section below names the ADRs that state it.

Accepted constraints carried forward on 2026-10-12. This is the short policy record,
not a progress report or a replacement for executable contracts. Open work lives in
[TODO](../../TODO.md); implemented interfaces are indexed in
[contracts](../contracts/README.md). Preserve existing task IDs when recording a
change to a decision. A newer explicit user decision overrides an older one; a
proposal or a historical coordinator assessment does not.

## Session coordination

Start from [AGENTS.md](../../AGENTS.md) and `tools/status.py brief`. Use the board for messages and the
[current topic handover](../manual/status-board.md#topic-handover). Tickets preserve original requests,
answers and evidence. See [ADR 0366](../adr/0366-use-the-status-board-for-all-project-messages.md).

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

## Map truth, coordinates and editing

ADRs: [0009](../adr/0009-mmapper-owns-the-grid.md), [0010](../adr/0010-edits-are-overlay-entries.md), [0002](../adr/0002-space-is-a-local-frame.md), [0017](../adr/0017-one-baked-height-field.md), [0018](../adr/0018-no-storeys-for-outdoor-heights.md).

- MMapper owns the integer grid and room graph. Intentional hand-flattened subareas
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
  guilds, walls, doors and one-ways, and (the user, 2026-12-03: "draw lines connecting
  rooms, oneway marks, draw texts as minimapper does"; FEAT.495) lines between rooms
  that are not a plain step apart and the mapper's texts, lines and arrows, in our own
  strokes, never MMapper's icons. It reads its grid only through MinimapSource (fact
  minimap.cell). The 3D layout's float coordinates do not replace that contract.

Evidence: [archived standing rules](../history/todo-before-2026-10-12.md#rules-every-item-respects),
[room rectangles](../current/map-layout.md#rooms-as-rectangles), [OverlaySchema](../../src/shared/map/overlay_schema.gd),
[local-space frame model](../current/map-layout.md#frames-and-local-spaces),
[GeometryOps](../../tools/edit/geometry_ops.gd),
[key binding](../../src/shared/map/overlay_keys.gd).

## Directions, miniatures and instances

ADRs: [0014](../adr/0014-exit-directions-are-hard.md), [0045](../adr/0045-layered-places-follow-exits.md), [0023](../adr/0023-prefer-instance-over-miniature.md), [0044](../adr/0044-underground-places-are-instances.md), [0046](../adr/0046-instances-are-first-class.md), [0043](../adr/0043-cave-mouth-faces-its-exit.md), [0083](../adr/0083-cave-hints-become-shape.md), [0086](../adr/0086-shire-houses-follow-shire-culture.md). The death-trap bullet below is superseded by [0081](../adr/0081-deathtrap-hard-override.md).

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
  Visible miniature doors are walked through. A portal/instance is a distinct
  presentation choice, with an appropriate entrance, model and surroundings.
- A side-entered miniature is walked in the parent world since R3; older prose
  describing entry into its separate inside is superseded. Authoring coordinates
  still belong to its own frame. Vertical spaces and portals may retain separate
  drawing frames; do not collapse these cases into one rule.
- A miniature's shell may stand over its rooms and come off when the player enters.
  A cave mouth should read as an opening in rock; a door set in rock is not made into
  a free-standing portal merely because a model is available.
- Draw deathtrap entrances as warnings; omit deathtrap rooms. A room under a bridge
  is below its deck at the river's level. Hobbit-hole architecture belongs to the
  Shire; outside it use the place's own house type.

Evidence: [archived geometry and instance choices](../history/todo-before-2026-10-12.md#1-geometry-and-editing-tools),
Oct 11 direction-first landing (archive: history/changelog-through-2026-10-11.md#2026-10-11--direction-first-the-farm-house-the-fissure-bridge-fornosts-small-houses-the-exit-direction-check-the-stack-proposals-branch-farm-and-directions (git tag docs-archive-2026-10-21)),
[ways up and down](../current/ground-and-ways.md#ways-up-and-down) (their direction and facing-way checks were deleted 2026-10-21),
[spaces as rectangles](../current/map-layout.md#frames-and-local-spaces),
[shell presentation](../../src/runtime/world/local_space_root.gd).

## Overlays, readings and the land

ADRs: [0010](../adr/0010-edits-are-overlay-entries.md), [0008](../adr/0008-readings-override-pandora.md), [0020](../adr/0020-pandora-layer-applied-and-done.md), [0047](../adr/0047-readings-use-all-room-data.md), [0055](../adr/0055-never-drop-data.md), [0017](../adr/0017-one-baked-height-field.md), [0053](../adr/0053-land-follows-passability.md), [0052](../adr/0052-exits-decide-passage.md), [0050](../adr/0050-bake-order-water-first.md), [0033](../adr/0033-drop-rivers-not-raise-banks.md).

- Later authored layers override earlier ones field by field; the edited file is
  last and saving records its differences from the base. The actual order is
  `MapOverlay.DEFAULTS`, not a prose shorthand such as “readings always win”.
  Explicit accepted corrections above hand/Pandora layers are possible and must
  retain their evidence. `found.json` is derived rule state kept separately.
- Generated shipped layers are regenerated by their producer, not casually patched
  by hand. Refresh the found/bake inputs after a relevant layer change through the
  designated writer; keep map/rules/layer hashes and stale diagnostics.
- **The Pandora layer is applied and done (2026-10-21).** The user: "we applied the
  offsets, keep the sources, we can regenerate offsets if needed. But we applied the
  offsets and we are done. Now the hand changes come on top. I do not want this layer
  to freeze the zones in stone." and, earlier that day, "Later hand moves win, pandora
  is just a recommendation". [ADR 0118](../adr/0118-pandora-only-seeds-positions.md) makes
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

- One wall dressing per complex (the user, 2026-11-15, of the Blue Mountains: "It shouldn't change dressing that easily. Only if the
  room descriptions, room type (cave, crevice maybe) strongly suggest that the change is needed"): an area flagged `complex` wears its
  people's wall kit in every walled room, or the natural rock where a room's own words or type say so; "rough" walls or a neighbour's
  look never switch a room (`ComplexRule`, FIX.537; `tools/dressing_census.gd` lists the rooms that differ and why). A natural cave inside a complex is stated natural by hand: in the Blue Mountains halls
  Gabil Felak and its pool wear rough natural rock, the user's choice of 2026-11-29 ([0104](../adr/0104-one-wall-dressing-per-complex.md),
  [0166](../adr/0166-gabil-felak-rough-natural-rock-rest-of-the-halls-dwarven.md)).

Evidence: [overlay loading](../../src/shared/map/overlay_io.gd),
[layer order](../../src/shared/map/map_overlay.gd),
[found layer and its refresh](../current/map-knowledge.md#the-found-layer),
[stored reading decisions](../current/map-knowledge.md#the-found-layer),
[ground contract](../current/ground-and-ways.md#contracts),
[sky rules](../../tools/found_gd/rooms/sky_rule.gd),
Oct 10 look-only sky (archive: history/changelog-through-2026-10-11.md#2026-10-10--wire-whats-read-package-3b-the-look-only-sky-todo-b6-p3b-y8-y22 (git tag docs-archive-2026-10-21)).

## Readability, discovery and figures

ADRs: [0012](../adr/0012-muted-tolkien-art.md), [0003](../adr/0003-no-straight-lines-in-nature.md), [0011](../adr/0011-discovery-hides-undiscovered.md), [0016](../adr/0016-room-info-panel-never-covered.md), [0031](../adr/0031-renderer-by-gpu.md), [0077](../adr/0077-detailed-hand-painted-models.md), [0075](../adr/0075-tolkien-sources-not-rings-of-power.md), [0090](../adr/0090-default-figure-playable-race.md).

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
- Model look (the user, 2026-11-19: "Aren't the trees a bit too lowpoly? Our general style shifted away from it"; "Future prompts
  should drop it"): picture prompts ask for stylised, richly detailed hand-painted game art (painted surface detail,
  natural silhouettes), never low-poly, faceted, flat-shaded or a Kenney/Quaternius kit look; still muted, matte,
  Tolkien-sober, not photoreal. The shared wording is `tools/meshy/family.json` `looks`; models made before stay.
- Dwarf figure height is **1.25**, superseding the older approximate 1.35 prompt;
  the troll baseline is 2.6. Dwarven furniture fits dwarves while walls follow the
  game's wall grid. A place's culture/condition selects fitting props: the Blue
  Mountains city must not become a rustic timber village by random kit selection.
- Small restrained labels; letter keys and Tab are for play, camera/view/interface
  actions go in menus. No new play tooltips except requested mob/item stat cards
  and zone hover. Vitals and affects attach to the player's top-left unit frame.
- No window or dialog covers the room info panel: it is crucial information (the
  user, 2026-10-16, FEAT.25). Combat never interrupts a dialog; being attacked is
  shown in the room info panel instead. The one exception: the large map (M) may
  cover it (the user, 2026-11-12, FIX.451).
- HUD v1 round 3 assigns F1–F12 to the twelve skill/spell cells by default. Only these shipped keys exist: no other
  key layout is shipped or offered (the user, 2026-12-12, ADR 0338).
- Mobile is the automatic renderer on integrated GPUs, Forward+ on discrete GPUs;
  Compatibility remains a fallback and the web renderer, but is not a target (the user, 2026-11-01: "we want the
  best and quickest results on normal systems"): a feature that does not work on it gets a switch to disable it and
  a line in a list of such features, nothing more. Default render resolution
  is now 100% on every adapter; automatic 75% is superseded. Respect explicit
  settings. Default model texture detail is High.

Evidence: [archived standing rules](../history/todo-before-2026-10-12.md#rules-every-item-respects),
[visual checks](../current/testing-and-tools.md#visual-checks),
[miniature discovery regression](../../tests/miniature_ground_smoke.gd),
[DiscoveryPolicy](../../src/runtime/profile/discovery_policy.gd),
[archived asset choices A.12](../history/todo-before-2026-10-12.md#a-assets-and-licences),
[current key defaults](../../data/config/system/keys.txt),
[renderer decisions](../renderer-choice.md#render-resolution-2026-10-11).

## MUME boundary and durable state

ADRs: [0009](../adr/0009-mmapper-owns-the-grid.md), [0034](../adr/0034-one-mmapper-version.md), [0001](../adr/0001-gags-in-a-client-engine.md), [0120](../adr/0120-mmapper-flags-are-game-facts.md), [0121](../adr/0121-mume-parsing-and-commands-live-in-mmapper.md), [0122](../adr/0122-every-mume-reply-may-be-paged.md), [0123](../adr/0123-affects-tracked-from-their-messages.md).

MUME parsing lives in MMapper and reaches the client through documented `MMapper.*`
packages; consume additions with labelled stubs if their feature comes later.
Protocol capabilities distinguish older servers from unavailable gameplay facts.
Affects are tracked from up/down/refresh messages, not invented durations; character
modes use GMCP. `data/mobs/mobs.json` is the mob database itself.

The accepted later trigger/log direction is no embedded powwow/Mudlet: triggers use
MMapper events; MMapper tags/filters important output and the client edits the rules.
The proposed Log replaces the old transcript location. These decisions do not imply
the parked trigger UI or Log editor is complete.

Evidence: [protocol](../specs/mmapper_frontend_protocol_spec.md),
[Protocol constants](../../src/runtime/session/protocol.gd),
[parked implementation and accepted decisions](../history/todo-before-2026-10-12.md#z-parked).

## Repositories and where files live

ADRs: [0024](../adr/0024-raw-sources-in-keep.md), [0094](../adr/0094-knowledge-repo-holds-knowledge.md), [0096](../adr/0096-knowledge-repo-is-the-shareable-study-base.md).

- **indemma**: what the game, the bake and the tools read; tickets (`docs/tasks/backlog`, `TODO.md`); ADRs; Indemma's own
  engineering docs and studies (performance, bake, rendering).
- **indemma-knowledge**: the shareable base of game and lore studies — how each was done (question, method, prompts),
  what came out (results, overviews, write-ups) and finding pictures; picture batch prompts (`generations/`). A study
  goes there from its start and must make sense to a reader outside the project.
- **indemma-store**: release and runtime files only.
- **keep/** (Arch desktop, backed up by hand): what cost money or the user's time and cannot be remade (sources,
  picture inboxes, rejects, files over 95 MB). **storage/**: what a command can make again (scratch).
- Finished run output (map-edit batches, before/after censuses, manifests) is not kept; its finding goes into the
  study, the ticket or the overlay entry's origin. Older provenance strings in `data/` that cite docs/image-batches/,
  docs/gem-studies/ or docs/statues/ (the old folders) now resolve in indemma-knowledge (`generations/image-batches/`,
  `readings/gem-studies/`, `proposals/statues/`).
- Open: whether the ticket records move to an agent ticket tool such as beads (they stay in Indemma either way).

## Pending choices and conflicts are not accepted defaults

Proposed or held ADRs: [0002](../adr/0002-space-is-a-local-frame.md), [0060](../adr/0060-one-room-database.md), [0084](../adr/0084-abr-caves-wait-for-study.md).

Route these through their existing tickets and preserve the alternatives in the
[archived decision queue](../history/todo-before-2026-10-12.md#u-decisions-waiting-for-the-user):

- 1.15: quarter-cell land-mask resolution, conditional on a visible defect.
- 1.18: remaining instance groupings, including Emyn-nu-Fuin and Angmar.
- FIX.135: Fornost's Great Hall versus A Nice Garden overlapping cell and the Foyer
  house placement. Accepted temporary half cells are not approval of either choice.
- FIX.50/FIX.41/FIX.75: unresolved roof grouping/fade choices; FEAT.16: remaining
  chasm width and trail placement; A.15/MAPEDIT.15: when dwarven doorways omit leaves.
- A.11: Freyja-derived region palette/mood implementation is a proposal; using the
  paintings as a reference is accepted. Do not silently accept every proposed tint.
- Discovery wording: visual check F7 permits a space's exterior once its entrance
  is known, while the later miniature-footprint rule requires an entered room.
  Preserve both distinct cases and inspect the policy before broadening disclosure.

Do **not** reopen choices already resolved merely because they remain in old U:
the 70% reach threshold, the Oct 10 combined bake, the East Gate miniature, Bree's
accepted hedge, and the White Ship docking/outside choices have newer records.
`GeometryOps`' old “one layout at end”/“bare IDs refused in every script” prose is
also superseded by its As built behavior (dependent-line layouts; game compatibility
only). Historical source text remains unchanged for auditability.
