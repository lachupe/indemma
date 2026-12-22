---
id: "FEAT.6"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1020-1051"
closed: "2026-10-16"
---

# FEAT.6 Zones on the zoomed-out map: outlines, a hover name, a zone page, found zones

## Current triage

Far-map tint/outline landed 2026-10-11; hover/page/discovery semantics still open. Do not treat first far-map slice as full feature.

Evidence: ["TODO.md:1020 (live snapshot 2026-10-12)"]

## Decisions with the user (2026-10-16, grill-with-docs)

Parts b-e, landing together. Terms: CONTEXT.md "Map" (Zone, Zone card, Zone found notice).

1. Zone = MMapper's area (43; "area" is the accepted other word). Each land cell belongs to its nearest room's Zone;
   open sea and empty wilds outside today's near-rooms tint belong to no Zone.
2. Active only zoomed out, from where today's tint starts to fade in (CameraController's area amount > 0); at normal
   zoom nothing changes (room clicks, right-click camera as before).
3. Look: today's near-rooms tint (FEAT.6a, world_terrain.gdshader area_*) stays as the base, merged with a Zone map:
   every Zone gets a faint smooth parchment border along the land (no cell staircase), the hovered Zone lifts a touch
   and its border strengthens. Nothing darkens.
4. Tooltip: instant (no delay), the Zone's name only, small, near the cursor (a play-mode tooltip the user asked for).
5. Zone card on click: painting on top, description below, credit "Painting: Freyja" (changed 2026-10-16 after the
   user saw it: painting on the left, text on the right, tops level). Beside the room info panel,
   never over it; closes on Esc or its x; a click on another Zone switches it. No painting: text only.
6. Paintings read at run time from the patched MMapper's assets/areas via the env var MUME_AREA_IMAGES (as
   tools/meshy/zones.json); not committed to mume3d for now (the user talks to Freyja; 512 px webp would be 1.4 MB).
   Folder missing: text only. Names: A.11's normalisation (lowercase, leading "the " dropped, spaces to "-").
7. Descriptions: all 43 drafted in one pass, committed in data/zones/zones.json, 120-200 words, three short
   paragraphs: the land; the old tales up to MUME's Third Age; rumours and dangers, vague, no spoilers, no mob names
   with rooms, levels or loot. MUME's style, one text for all races (no side's view). Sources: the rooms' words,
   data/mobs/*, lore. The user reviews after landing.
8. Discovery on: an unfound Zone gets no border, hover, name or card. Found = entered any room of it (not glimpsed).
   Zones of rooms already found count silently.
9. Zone found notice (Discovery only, once per Zone per character profile): "New zone found: <Zone>" slides in at the
   right, stays 10 s, fades; a click opens the Zone card. Stored with the profile's knowledge.

## Handoff

### 2026-10-16 feat-6-zones (branch claude/feat-6-zones): parts b-e built as decided

**Built (decisions 1-9):**
- Zone map: `src/runtime/map/zone_map.gd` (ZoneMap). Each surface cell takes its nearest level-0 room's Zone as far as
  `REACH` = 2 cells (about the near-rooms tint's reach; the tint itself is unchanged), none beyond; one byte a cell.
  Rooms are those the land draws (`MapHorizon.rooms_on(catalogue, 0)`), the discovered ones only with Discovery on, so
  an unfound Zone has no cell. Worked out whole on a worker (~160 ms for 30,000 rooms) when the map, layout version or
  Discovery configuration changes, only while zoomed out; rooms discovered later are added on the main thread.
- Look: `world_terrain.gdshader` gains `zone_map`, `zones_on`, `zone_hover`, `zone_cell()`, `zone_vote()` and one block
  after the area tint (additive; the area_* path is untouched). Borders: the 4x4 cells round a point vote by a
  Gaussian (sigma 0.7), the point wandered by `edge_noise()`; a parchment line where the winner's and runner-up's
  shares meet (0.35 between two Zones, 0.75 along the hovered one, 0.5 at the hovered Zone's tint edge); the hovered
  Zone lifts 9% toward the parchment. Nothing darkens. All times `area_amount`.
- Hover/pick/card: `src/runtime/app/zone_controller.gd` (ZoneController, `MapExplorer.zones`). Only while
  `CameraController.area_amount() > 0`; the pointer's land cell by a ray settled on the surface's lifted height, then
  `ZoneMap.zone_at()` (the shader's vote and wander to the bit). Instant small shadowed name by the pointer; a left
  click on a Zone opens `src/runtime/hud/zone_card.gd` (painting, "Painting: Freyja", three paragraphs; text alone without a
  painting) beside the room info panel (right, else left), Esc via DialogStack or ×; a click elsewhere on a Zone
  switches it. At play distance nothing is taken (`InputController._input()` asks `zones.mouse()` first).
- Paintings: `src/runtime/map/zone_book.gd` reads `MUME_AREA_IMAGES` (MMapper's assets folder holding `areas/`, as
  tools/meshy/prompt.py, or `areas/` itself); run.sh sets it to `../MMapper/build-release/assets` (or `build/assets`)
  when unset. Nothing committed.
- Descriptions: `data/zones/zones.json`, all 43 (name, painting, three paragraphs, sources), 165-196 words each,
  drafted in one pass by five parallel drafts and edited for lore slips (Durin's folk in the Blue Mountains,
  Gil-galad in the Third Age). Sources are the rooms' words (sampled), Freyja's art notes and Tolkien; data/mobs was
  not used for any text. For the user's review.
- Found Zones: `ProfileKnowledge` gets a `zones` section `{key: {found, told}}` (`record_zone()`). A live visit
  (`DiscoveryController.note_live_visit()`) records its Zone; with Discovery on a new one shows `src/runtime/hud/zone_notice.gd`
  ("New zone found: <Zone>", slides in at the right, 10 s, fades, click opens the card; one at a time). The Zones of
  rooms already found are counted silently after every `DiscoveryPolicy.configure()` (startup_watch, full refresh).

**Tests:** `tests/zones_smoke.gd` (new, fast tier, no map): Zone map, reach, vote/border, wander, hover and pick only
above amount 0, card with and without painting and its placement, Discovery hiding, notices once per Zone, silent
count, zones.json (43, 120-200 words, three paragraphs, no spoiler words). map_areas_smoke green. shader_compile_smoke
green under xvfb on Forward+ and on Compatibility (38 checks each). `tools/quick_gate.sh map_areas_smoke zones_smoke`:
all 5 Godot tests pass; its Python step fails on tests.test_user_paths for gag_editor/gag_log/highlight_smoke's fixed
user:// paths, which is on origin/main already (none of those files touched here).

**Unverified:** nothing was rendered (no capture asked for): the borders' look, the lift, the tooltip's place and the
card's look are unseen; the pointer ray uses the surface's baked heights, not the settled land, so near a border on a
steep slope the pick may differ from the line drawn by a little; the live notice path (Room.Info) is only unit-tested.
See docs/revision.md, "Added by FEAT.6 b-e".

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1020–1051

- **FEAT.6 Zones on the zoomed-out map: outlines, a hover name, a zone page, found zones** (F H · U M · I H · C L)
  *the user, 2026-10-06*: "when we zoomout, a lot, we do not see much on the terrain level. Our 'map' disappears in
  the terrain around." Wanted, in parts that can land one by one:
  - **a. The map readable from far.** Zoomed far out, the drawn map (rooms, roads, towns) sinks into the land around
    it. Lift it at far zoom: the zones' land a touch more distinct (a soft muted tint or edge per zone, fading in with
    the distance), the map's own rooms and roads kept above the land's noise. Muted, nothing darkened or hidden
    (memories: muted Tolkien look, readability over atmosphere); no grid lines (the zones' edges follow the land).
  - **b. Zone outlines and hover.** Each zone is MMapper's area (`<area>` per room in the map; 43 areas, the same 43
    names as Freyja's paintings, A.11). The mouse over a zone highlights it and its border, with the zone's name as a
    small tooltip in the restrained screen-text style. This is a play-mode tooltip the user asked for, like 12.7's
    hover cards (the rules line above). The outline: the area's rooms' cells grown into a region of land (each land
    cell to its nearest room's area), smoothed along the land, not a cell staircase.
  - **c. The zone page.** A click on a zone opens a page: Freyja's painting (`areas/<normalized name>.jpg`, A.11,
    credited to her as `LICENSE.JPG.md` asks) and the zone's description. This is A.11's "showing the picture",
    wanted now for this page.
  - **d. The descriptions, written and stored.** Per zone, a written text: what the land is like (from the rooms'
    own descriptions), its place in Tolkien's works and its history up to MUME's time (the Third Age as MUME sets it),
    the dangers, and the mobs awaiting the player there (from `data/mobs/mobs.json` and `data/mobs/zone_models.json`,
    the community data, memory: free to use). **Vague, in MUME's own style** (the user, 2026-10-06): hints and rumour,
    the way MUME's room texts and helps speak, never a spoiler. Not "thieves and brigands lurk in the depths of
    Tharbad's sewers", but something like "folk in Tharbad speak little of what moves beneath the old streets". No
    exact places, mob names with their rooms, levels or loot; the dangers felt, not listed. Stored as committed data (proposed `data/zones/zones.json`: name, image,
    text sections, mob list, sources), not generated at run time.
  - **e. Discovery mode.** With Discovery on, a zone is not outlined, hovered or listed until the player has found it
    (proposed: entered any room of it). On finding it, a quiet notice slides in at the lower right, like
    Civilization's ("New zone found: the Trollshaws"), stays a few seconds and is gone; a click on it opens the same
    page. Found zones persist with the rest of the Discovery knowledge (11.1; memory: Discovery decisions).
  Open questions (each with the proposal first): where hover and click work -- only zoomed far out, or at any zoom
  on the land outside the player's room? A zone with no painting (none today, but new areas) -- the page with text
  only? Is "found" the first room entered, or seen from the eyes too? Do the descriptions get written in one pass for
  all 43 zones before the page lands, or zone by zone as each is checked by the user?

### 2026-10-16 the user's look

The user: "Zones work great ... feat. 6 works". Done. Follow-up: some descriptions mention events of The Hobbit, which MUME is set before (fixed in a separate change).

### 2026-10-16 zones-before-hobbit (branch claude/zones-before-hobbit): descriptions set before The Hobbit

All 43 descriptions read through; MUME is set before T.A. 2941. Four changed, the rest were history up to 2941 and stay:
- dol-guldur: "the White Council moved against it" (2941) became "have not yet agreed on the answer"; the Necromancer still sits there.
- gladden-fields: "the Ring slipped from his hand" now "a treasure he bore"; nobody of MUME's day knows what it was.
- isengard: "sounds of hammering and of fires" (Saruman's later works) became a wall watched by someone never seen.
- trollshaws: "The Trolls of the Hobbit's tale were caught here by the dawn" (2941) became Trolls long haunting the woods.
`zones_smoke` descriptions() now also rejects post-2941 terms (Bilbo, Gollum, Frodo, Five Armies, Smaug's death, Dale/Lake-town/Erebor restored, Bard as king, the White Council driving out the Necromancer, War of the Ring, "the Ring", ...).
