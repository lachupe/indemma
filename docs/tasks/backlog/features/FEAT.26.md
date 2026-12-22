---
id: "FEAT.26"
kind: "feature"
status: "done"
priority: "P1"
area: "hud"
legacy_id: "FEAT.26"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.26 — Room details window: deeper general and developer information; room info and log fonts, wrap, visible resize
## Goal and scope

The user's request (2026-10-13): a much deeper room Details view that also explains
how mume3d renders the room, plus room info and log readability changes.

Room info (`src/runtime/hud/info_bar.gd`, `src/runtime/hud/hud.gd`):
- The name keeps its font (bold 15). Content one size smaller: description 12→11,
  exits 13→12, doors 11→10; people/things lists (`RoomList`) get word wrap.
- Resizing already exists (`DockGrip`, right/bottom/corner, `docs/hud-layout-resize.md`)
  but the 4 px strips are invisible: make them discoverable (hover edge line and
  corner mark, slightly wider reach).
- Log (`src/runtime/features/console_panel.gd`): font 12→11, word wrap confirmed, same
  visible grips (top/right/top-right).

Details button: an icon (own SVG, magnifier or "i") at the right end of the name
line, always rendered; a long name ellipsises before it, never covers it.

Details window: a non-modal window beside room info (replacing the `PopupPanel`),
resizable, scrolling, with Copy all (text) and Copy as JSON.

- General section (always): identity (name, area, region, server id, stable key);
  terrain, sky, LIT/DARK, sundeath, align, portable, ridable; load and mob flags in
  words and services; exits with target, exit flags, door name/flags, live door
  state, one-way, deathtrap, recorded `look <dir>`; note, description, saved
  contents; MMapper cell and how mume3d draws the room (world/miniature/instance/
  group, space chain, storey); notables/keepers, room mobs, present characters;
  discovery state; open map-edit requests for the room.
- Developer section: placement (our cell/rect/size/scale/world transform,
  `moved()` by/rule/evidence, found moves, hand position incl. stale); elevation
  step by step (land + elevation = floor, origin, evidence, group why, step word,
  bank lift/river dip/arch, climbs, hand override); every prop with origin,
  evidence, placed/unplaced, removed/suppressed, stale edits; look decisions
  (region, culture, masonry, wall kit, materials with how/evidence, ground cover,
  mist, lamp, waterfall, sky rule, gloom, sea edge/cliff, caves, bridge/deck);
  ways (up/down way records), arrows with cause, roads, doors; overlay entries and
  place-reading notes; live protocol (position, last Room.Info, door state, chars).
  Reuse/move `GeoTool.query_room` (`tools/geo_tool.gd:287`) as the payload source.

## Acceptance

- Details icon stays visible at the name line's right end for any name length.
- Details window opens beside room info, resizes, scrolls, and both copy actions work.
- Developer section absent unless Game > Developer is on.
- Room info content and log are one size smaller with word wrap; the name is unchanged.
- Resize edges are visible on hover; existing resize/save behaviour unchanged.

## Validation

Development: `room_card_smoke`, `hud_smoke`, `hud_resize_smoke`, `grip_hold_smoke`,
log smokes, plus a new details smoke. Handoff: `tools/quick_gate.sh` with those.
Visual acceptance by the user in the game.

## Decisions and evidence

- 2026-10-13, subsequent user feedback: [FEAT.27](FEAT.27.md) updates the room
  card to an 80-character/no-wrap default, requests compact wider Details with
  explanatory tooltips, and removes routine source/enum repetition.
  [FIX.149](../fixes/FIX.149.md) tracks contextual resize grips, foreground
  Details and Escape dismissal. These newer requirements supersede conflicting
  layout/wrap/corner-notch acceptance here; the earlier implementation/evidence
  below is preserved. The user requested recording this follow-up and preparing
  the icons now, rather than implementing the whole UI change in the intake.

- 2026-10-13, user: Developer section shows only with Game > Developer on
  (General section always).
- 2026-10-13, user: the window follows the looked-at room (ghost too) and has a pin
  that freezes it on one room.
- 2026-10-13, user: track where final data comes from — for each value, the
  source (layer file / rule / MMapper / hand) of the final value and why that
  source won (precedence over the other candidates, which are listed too). This
  needs per-field provenance recorded during the overlay merge (`MapOverlay`),
  not only a scan on open.

## Handoff / resume

Updated: 2026-10-13 (Europe/Berlin)
Commit: branch `claude/feat-26-room-details`, 484e60f6 + 1b917144 (+ this record)
Implemented:
- Room card: content one size smaller (description/lists 10, exits 12, doors 10), name
  unchanged; people/things rows wrap (`RoomList.wrap`, rows as tall as their lines).
- Log transcripts 11 with explicit word wrap; input stays 12.
- `DockGrip`: edge line under the pointer/while dragged, faint corner notch always.
- Details icon (`assets/ui/icons/room_details.svg`, own drawing) at the right end of the
  name line; `RoomDetailsWindow` beside the card: resizable, scrolling, Pin, Copy text,
  Copy JSON, follows the looked-at room unless pinned, developer sections only with
  Game › Developer; the description/Autoresize switches moved into its footer.
- `RoomDossier` (`src/runtime/features/room_dossier.gd`): General + developer sections.
- Overlay provenance (`src/shared/map/overlay_provenance.gd`, `MapOverlay.field_sources()`,
  `resolved_sources()`): recorded per room during the load (`overlay_io.gd`), values read
  back from the layer files on demand (~23 ms/room), load cost ~50 ms. Real merge rule:
  a later layer replaces a field whole; keyed fields merge per key; unsaved edits win.
Validation: `tools/quick_gate.sh room_card_smoke hud_smoke hud_resize_smoke grip_hold_smoke
  console_lines_smoke room_dossier_smoke overlay_provenance_smoke overlay_source_smoke
  overlay_keys_smoke architecture_smoke` PASSED at 1b917144. hud_smoke failed once in the
  first gate run ("nothing else moves" in the large-map check, under parallel load) and
  passed alone and in the rerun: possible flake, not investigated further.
Next action: user's visual acceptance in the game; integrator lands.
Blockers / unverified: no visual check of the window, icon, wrapped rows or grip lines;
  not covered: open map-edit requests for the room; arrow cause is a fixed sentence (exit
  lines do not record why); live doors/occupants only for the body's room; first dossier
  build on a fresh map ~1 s (shared caches), then ~2 ms.
Proposed TODO / changelog text: "Room details: the Details icon opens a window beside the
  room card with everything known of the room and, for developers, how mume3d draws it and
  which source set each value and why. Room card and log text smaller and wrapped; resize
  edges show under the pointer."

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
