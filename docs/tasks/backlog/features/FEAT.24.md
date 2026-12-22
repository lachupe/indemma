---
id: "FEAT.24"
kind: "feature"
status: "done"
priority: "P2"
area: "inventory/room items/looting"
legacy_id: "FEAT.24"
closed: "2026-12-17"
---

# FEAT.24 — Ground items visible at a glance, selective models and shared looting dialog

## Goal and scope

User request, 2026-10-12: analyse which items lie on the ground and how often,
then decide which merit models made from the saved item images and prompts and
should actually be rendered in their corresponding rooms. Cover herbs, ordinary
items, chests and other containers; model generation is selective, not required
for every item with an inventory image.

User refinement, 2026-10-13: a heap that must be clicked before the player can
discover its items adds friction compared with a text client, where the room
display names items immediately. Make observed ground items discoverable without
opening a dialog. Room info must show one item entry per line; render selected
items as recognizable 3D objects beside or on the heap to simplify spotting.
The user suggested starting with “legend” equipment rather than modelling every
item. This is a candidate first asset set, not a finalized item shortlist.

Keep a clickable “heap of things” as an access point for the full ground list and
unmodelled clutter. Clicking it opens a compact looting dialog with **Grab all**,
**Close**, and single-click looting of an individual item. The dialog supports
inspection and actions; it must not be required to learn what is lying here.
Reuse the same dialog and interaction conventions
for corpses (improve existing corpse looting), chests, and recursively for backpacks,
sacks and other containers inside the inventory or another container. Container
rows open their contents; individual take actions remain available without
confusing opening a container with taking it.

## Proposed presentation and rollout

Discussion proposals, 2026-10-13 (implementation details still to validate):

- Keep the room-info item list immediately readable, one distinct entry per line,
  with identical loose items counted (`torch ×3`). Long entries may wrap within
  their own row. Preserve MUME's listing order and separate container identities.
- Use exact models for confidently matched items. Evaluate distinctive legend
  equipment alongside a small set of reusable category shapes (sword, shield,
  bag, etc.) so ordinary loot also becomes recognizable. Unknown items contribute
  to the heap; do not guess a specific item identity from an approximate match.
- Arrange models around a compact loot area near the room centre, clear of the
  player, occupants and exits. A model may sit on the heap when its silhouette
  remains readable; avoid burying recognizable items in a stack. Respect floor
  height and miniature scale, and check visibility at the normal play camera.
- Proposed interaction: individually rendered objects open their existing item
  card; the heap opens the shared ground list. Both refer to the same authoritative
  contents and command identity. Every item remains accessible in the text list
  and dialog even when no individual model exists or a model is occluded.
- Keep muted Tolkien art and use only observed information. Models must not add
  invented rarity glows, magical effects or knowledge of unseen contents.
- Suggested delivery order: verify reliable ground-data/list visibility first,
  add a few recognizable models and heap access, then expand the legend collection
  using the frequency study and visual usefulness. Do not delay basic visibility
  until the full model collection or recursive dialog is finished.

## Research and model selection

- Inspect current room-contents data, available captures/logs and item catalogue.
  Record item identities/categories, occurrence counts and room/zone coverage,
  with source provenance, sampling period and coverage limitations. Separate
  repeated sightings of one object from distinct placements where possible.
- Rank common ground items and visually useful objects: herbs, simple items,
  chests and other prominent containers, plus distinctive legend equipment whose
  recognition matters to players even if it is uncommon. Compare existing models against the
  saved pictures, examine descriptions and prompts in the item-image workflow.
- Produce a justified shortlist for picture-based model generation, including
  reusable generic models, expected scale, rendering cost and fallback coverage.
  Retain source image/prompt versions and model provenance.
- Render chosen models where the corresponding observed items belong. Keep
  authoritative contents separate from decorative/seeded props; avoid duplicate
  scene depictions when both a model and heap represent the same item. The heap
  covers items without individual models; the full text/dialog list still includes
  modelled items exactly once. Immediate visibility takes precedence over the
  earlier heap-first MVP sequence.

## Acceptance

- On entering a visible room, room info names observed ground items without an
  extra click, one entry per line (wrapped continuations allowed, identical loose
  items counted). Items are not discoverable only through a heap tooltip/dialog.
- Selected modelled items can be spotted at the normal play camera and miniature
  scales; clear placement preserves their silhouettes and the occupants/exits.
- A room containing loose items offers a clearly clickable heap; an empty or
  unseen/dark room does not falsely imply visible loot.
- Heaps, corpses and chests use the shared compact dialog, with item names,
  quantities, existing exact/default item images, Grab all, Close and per-item
  single-click take actions. Opening container contents uses the same component.
- Nested backpacks/sacks support recursive navigation with a clear parent/back
  path and correct container identity even when names repeat.
- Respect closed/locked containers, permissions, capacity and command failures;
  reflect server-confirmed contents after takes and Grab all, without stale rows
  or optimistic removal. Never issue actions for the wrong room or container.
- A documented frequency study and model shortlist justify which assets get
  generated/rendered. Individual models coexist with the heap without losing
  access to remaining items. Text names remain available despite occlusion or
  missing models. Existing inventory operations remain usable.

## Validation

At implementation time, extend focused inventory/room-contents/command checks
for single takes, Grab all, nested containers, duplicate names, stale room replies
and failure/closed/dark states, room-info row separation/counts, and model/heap
identity consistency; run the named checks through the existing quick gate.
Validate item spotting without clicking, heap/model placement at normal play
camera and miniature scales, and compact dialog usability visually when
requested; report live-server and screen verification separately.

## Decisions and evidence

- This is an open TODO, not an implementation or a completed frequency analysis.
- Start from docs/inventory.md (archived, git tag docs-archive-d6), the current inventory models,
  operations and room-contents contracts. Parsing stays in MMapper; the client
  consumes authoritative MMapper packages rather than parsing MUME text again.
- Reuse item image records and prompts (`git show docs-archive-2026-10-21:docs/item-generation/README.md`).
- Related defect: [FIX.138](../fixes/FIX.138.md), corpse placement and naming.
  Keep that placement defect distinct from improving the shared looting UX.
- 2026-10-13, user: ground items currently are not apparent in play; clicking a
  heap to discover them is cumbersome. Explore models beside/on the heap, possibly
  starting with legend equipment. Room info should show items per line.
- 2026-10-13, code inspection: `src/runtime/bodies/ground_items_view.gd` already builds a
  generic pile from box shapes. `InfoBar.show_present_entries()`/`thing_rows()` and
  `RoomList` already supply separate item rows, with duplicate loose names counted.
  The user's observation therefore needs a runtime data/visibility check, not an
  assumption that neither facility exists. No live or visual verification was done.
- Related HUD work: [FEAT.26](FEAT.26.md) supplies wrapped room-info rows. Keep
  its verification distinct; reuse that row behaviour for the per-item requirement.
- The immediate-visibility goal refines the 2026-10-12 heap-first plan. Generic
  category models, direct model-to-card clicks and the rollout above are discussion
  proposals, not previously implemented behaviour or a finalized asset selection.

## User idea, 2026-10-15: an interim loot heap drawn with item pictures

The user: "Until we get proper models for items on the ground and herbs and keys etc. Study our items database, lots
of things have images. We can draw a 'heap of loot' image on the ground and maybe place some images and maybe write
a name for prominent loot, like the first 5 rows of armour and weapons lists? first 5 slashing, 5 concussion weapons
etc. And the same, but separately for herbs. If there is a herb in the room, place some generic herb model, but add
an image from the list (not too big) and the short name. athelas, woody etc. Clicking on the icon, maybe right
clicking should 'get' it. Left clicking should open up a loot dialog, where you can grab all or get the woody by
selecting it."

This is the next delivery step, ahead of per-item 3D models (which stay the long-term goal above):

- **Two ground markers per room, from the room's observed contents (MMapper Room.Contents):**
  - a **loot heap** (the existing generic pile in src/runtime/bodies/ground_items_view.gd, or a better generic heap model)
    for ordinary items: weapons, armour, keys, containers, misc;
  - a **herb patch** (one generic herb model) for herbs, kept apart from the heap.
- **Pictures over each marker:** small upright item pictures (billboards, not too big; the inventory's existing
  item images and the generated item/herb pictures in assets/items/generated/, via ItemClassifier.item_texture()),
  for the most prominent items only, each with its short name under it ("athelas", "woody", "a long sword"). How many
  and which: a cap per marker (e.g. at most 5), chosen by prominence. For weapons and armour use the item database's
  own ordering — the user's example: the first 5 rows of the armour and weapons lists, the first 5 slashing, the
  first 5 concussion weapons, etc. (study data/items/ and the item database to find which lists and orders exist and
  record the ranking rule here). Herbs: their own list; show the herb's picture and short name.
- **Interaction:**
  - **right click on an item picture: `get <item>`** for that item (with MUME's numbered keyword for duplicates, the
    same command identity rules as the dialog);
  - **left click on a picture or a marker: the shared loot dialog** (above): Grab all, Close, and take a single item
    by selecting it (e.g. "get woody").
  - No new keys; these are mouse actions on the world objects, like the existing room-object clicks. Check against the
    current right-click room menu: if right click already opens a menu on room objects, the user decides whether a
    picture's right click gets directly or the menu's first entry is Get (record as a question, don't decide silently).
- Keep: room info lists every item by name without a click; pictures never invent items not observed; dark/unseen
  rooms show nothing.
- Acceptance additions: the heap and the herb patch appear only when such items are observed; pictures are legible at
  the play camera and don't hide occupants; right click gets exactly that item; left click opens the dialog with all
  items; Grab all and single takes reflect the server's reply.

## Decisions, 2026-10-17 (the user, feature discussion): build the interim step now

"Go for feat 24, with little icons for loot and simple loot dialog (with stats and icons on tooltip)."

1. Build the 2026-10-15 interim step above now (per-item 3D models stay the long-term goal, not in this step): the loot
   heap and the separate herb patch, from observed Room.Contents only, with **little** item icons over them (small
   upright pictures, a cap of about 5 per marker by the prominence rule, short name under each), legible at the play
   camera and never hiding occupants.
2. A **simple** loot dialog (left click on an icon or a marker; also the corpse/container access where it already
   exists): one row per item (icon, name, counted duplicates), Grab all, Close, a click on a row takes that item.
   Placed like the other dialogs (Hud.dialog_region(), never over the room info panel, DialogStack Esc). Recursive
   containers may come later; keep the dialog shareable for them.
3. Hovering an item, in the dialog or on a ground icon, shows the one item card with stats and its picture (the
   inventory's ItemTooltip, made the standard by FIX.234).
4. Open question settled: **right click on a ground icon sends `get <n.item>`** for exactly that item, shipped as a mouse
   Binding (`play:Right on item`, rebindable like the figure's right click, FIX.239 consistency); left click opens the
   dialog. No new keys.

## Prominence rule (derived 2026-10-17 from data/items)

Which things get one of the at most five pictures over a marker (`LootRows.prominence()`, `src/runtime/session/loot_rows.gd`):

1. A thing in the **first five rows of any of Faine's lists** (`data/items/faine`: each weapon table -- Two-Handed,
   Slashing, Cleaving, Crushing, Piercing, Stabbing, Charging, Other Melee, Missile Weapons, Missiles -- each body
   part's armour -- Head, Neck, Body, About body, Arms, Hands, Legs, Feet, Belts -- Shields and Bucklers), by its row.
   Faine sorts each list best first (weapons by relative damage, armour by absorption, shields by PB), which is the
   user's "first 5 rows of armour and weapons lists, first 5 slashing, 5 concussion"; Crushing is MUME's concussion.
   The row order is kept in `data/items/faine_order.json`, written by `tools/faine_order.py` with the importer's own
   parser (`tests/test_faine_order.py` checks it is current), because `item_stats.json` keeps the items but not their rows.
2. Any other row of those lists, by row.
3. A thing players wrote stats for elsewhere (`ItemStats`: the wiki, MumeDB) or with its own generated picture.
4. A thing the item table (`data/items/categories.json`) sorts into a kind (sword, key, bag...).
5. The rest. Equal ranks keep MUME's order. Herbs have no list: they keep MUME's order, over the herb patch only.

An item matches its list entry by name (`ItemStats.key_for()`), so a thing MMapper gave only a room line for (no
`<object>` name) is never in tier 1 or 2.

## Interim step built, 2026-10-17 (branch `feat24-loot-icons-2026-10-17`)

- **Markers** (`src/runtime/bodies/ground_items_view.gd`): the box heap for loose things and, beside it, a herb patch (one
  plant model, `assets/nature/naturekit/plant_flatShort.glb`, Kenney CC0) for things the item table calls herbs. Each
  appears only with such things observed; containers stay the container view's chests. Dark or unseen rooms
  (Room.Contents `seen` false, objects empty) show nothing.
- **Pictures**: up to five upright pictures per marker (`ItemClassifier.item_texture()`: generated art, else the kind's
  icon), the short name under each (the name without article; for a line MMapper gave no name for, the item table's
  word: "torch"). A row of them is scaled to stay about 26 px high (name 11 px) at any camera distance, faces the
  camera, stands just over its marker, is depth tested (a figure in front hides it) and fades at the nameplates' distances.
- **Rows** (`LootRows`): one per kind of loose thing, identical names counted together, the target the room menu's
  rule gives (`LootRows.plain_target()`, now the one place of `SubjectVerbs.plain_target()`): MUME's numbered keyword
  of MMapper's `name` (`2.sword`), none where MMapper gave no name. `from_items()` makes the same rows for a corpse's
  or container's listing (`get ring 2.corpse`) for later.
- **Dialog** (`src/runtime/hud/loot_dialog.gd`, opened by `src/runtime/hud/ground_loot.gd`): left click on a picture or a marker
  (`play:Left on item` = `#card`) opens it at `Hud.dialog_region()`, never over the room info panel, top of
  DialogStack (Escape closes). Rows: picture, name, ×count; a row's click sends `get <target>`, Grab all `get all`,
  both asked of the action model and sent through the one sender; the row reads "taking…" and stays until the next
  `MMapper.Room.Contents` replaces the rows (a quiet `look` follows each take where MMapper has quiet commands,
  Log source "loot dialog"). It closes on Close/Escape, a room change, or nothing left.
- **Item card**: the pointer resting on a picture (0.35 s), or on a dialog row (its tooltip), shows the one item card
  (`ItemTooltip.for_item()`, FIX.234) with stats and picture.
- **Right click** on a picture: the shipped mouse Binding `play:Right on item` = `#take $item` (rebindable; runs at
  the button's release on pictures only, so a chest's or a corpse's right click stays the room menu). It sends
  `get <n.word>`; with no sure word it sends nothing and puts `get <word>` on the command line. No new keys.

Stub, labelled in `LootRows`: a ground object without an MMapper `name` (MUME did not mark up `<object>` in the room
display; whether current MUME does is not known, spec section on `MMapper.Room.Contents`) gets its short name from
the item table's matched word and no sure target. Follow-up for MMapper: give every Room.Contents object a name and
keyword (e.g. from MUME's `<object>` markup or an examine-backed table), so pictures, ranks and right-click get work
for those too.

## Handoff / resume

Updated: 2026-10-17, Europe/Berlin. Status: needs-verification (interim step). Branch `feat24-loot-icons-2026-10-17`,
worktree `/home/db/mume/indemma-feat24`, cut from origin/main 262c79de8 plus origin/feat-discussion-2026-10-17 3b4f75f8a.

- Works headless: `tests/loot_dialog_smoke.gd` (rows, prominence, dialog, pictures in the world scene, left/right
  click, hover card, dark room), the herb-patch and picture cases in `tests/creatures_smoke.gd` (`pile_checks`),
  `tests/test_faine_order.py`.
- Not verified: the look on screen (picture and name size at the play camera and in miniatures, the herb model's
  scale, whether pictures ever cover a figure), live MUME (whether Room.Contents carries `name` for loose items, the
  quiet look after a take), corpses/containers in the dialog (rows exist; not wired), recursive containers, models.
- Next: the user's visual check; then the MMapper naming follow-up above; then the corpse/container dialog (reuse
  `LootDialog` with `LootRows.from_items()`), then per-item models (the long-term goal above).

## Question for the user

Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

## Closed 2026-12-17 (oldest-ticket audit)

Verdict recorded: the ticket's own question ("Landed and never pictured: is it right when you try it?") was answered by the user on 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Evidence it is landed: `src/runtime/hud/loot_dialog.gd`, `src/runtime/hud/ground_loot.gd`, `tests/loot_dialog_smoke.gd` on origin/main; later rounds 4912b33eea (things on a throne or in a rack are that container's listing, FIX.1129), de598bd2ce (FIX.819 one ground-target rule), 1184d90a94 (compact loot dialog). Parts not built (per-item models, recursive nested containers) go to the acceptance tab as the user said, not kept here.
