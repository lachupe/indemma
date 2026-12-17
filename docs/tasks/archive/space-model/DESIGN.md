# Space model: design (FEAT.83, ADR 0002)

Status: DESIGN, 2026-10-22; reworked the same day after the adviser's review ("ready with changes") and the
user's decisions (section 4). No code changed.
Terms as in CONTEXT.md: Space, Portal, Instance, Miniature, Clash. "Anchor" below always means today's
`anchor {room, side, to}` of a space record; other meanings (prop, roof, exit-place, crowd anchors) are out of scope.

The user's model (2026-10-21): a space is a local coordinate system with members; no dedicated anchor room; rooms
come and go freely; one Portal per way in (one-way outs need none), placed automatically, movable and stretchable by
hand; a Miniature is a space whose Portal shows a window (2-3 rooms into one cell, an estimate the hand overrides);
a room has exactly two positions, in the world and in its current space; ids `space:<name>` with display names, made
up where none exists; spaces nest (Moria and its halls; Hobbiton, NOC, OOC). The found rules emit this shape.

## 1. Where the anchor decides things today

Read-only census of origin/main at 2026-10-22 (line numbers from that tree). Classes: **DOOR** where the way in is,
**FRAME** footprint and frame origin measured from the anchor cell, **NEST** parent = holder of the anchor,
**ID** id made from a room key, **MEMB** membership, **STOREY** levels relative to the anchor/entrance,
**DRAW** portal/miniature drawing, **WALK** entering/leaving, **DISC** discovery, **SCHEMA**, **EDIT**, **UI**.

### 1.1 Counts

| Area | Sites | Main classes |
|---|---|---|
| src/map + map_layout/room_layout (layout core) | 173 | FRAME 33, DOOR 26, NEST 22, STOREY 21, SCHEMA 20, DRAW 19, ID 15, MEMB 11 |
| src/features/edit, src/editor, src/world/map_overlay, tools/{spaces,geo_tool,found_tool}.gd, place_by_hand | 128 | FRAME 28, MEMB 18, UI 17, DOOR 15, SCHEMA 15, EDIT 15, ID 10, NEST 5 |
| src/world drawing, src/rooms, walker | ~109 | DRAW 33, miniature window 22, WALK 21, DISC 15, ways 9, FRAME 9 |
| Found rules (space_rules*.gd) | ~25 | ID, DOOR (anchor scoring), NEST |
| Bake and Pandora tools (mume-00) | ~25 readers | `bake.spaces.anchor`, `entrances[].by=="anchor"`, `stands:"anchor"`, footprint cells |
| Tests | 97 files mention it; ~13 guard behaviour on fixtures, ~30 name real ids | |

GeometryOps: 81 forwarders ("Moved to OpsX; a forwarder for one round", geometry_ops.gd:918-1465), about 45 of them
on anchor/door/frame/membership; plus footprint_now 1123, space_here 1219, unlaid_reason 1238, applies 1028,
centre_now 1049, dims_now 1095, authored_now 1194. R8 (optimize/PLAN.md:31) is folded in here: they are rewritten,
not repointed.

### 1.2 The decisions the anchor makes (each must get a new owner)

| # | Decision | Where today (file:line) | New owner |
|---|---|---|---|
| A1 | The rules choose one way in by score | space_rules.gd:920-1090 (`choose_anchors`, `anchor_space`, weights 1008-1036), rule_settings.gd:113-136 | every crossing into the space is a Portal; the score only orders them (`front`) |
| A2 | Space id from a room key | space_rules.gd:1430-1444, ops_membership.gd:405-411/441-450/502/547, overlay_keys.gd:109-171, mapedit8_legend_homes.py:140, found_layer.gd:38-44/296-385 (anchor bonus) | `space:<slug>` minted once, matched by members (§2.4) |
| A3 | Parent = the space holding the anchor room | map_layout.gd:1072-1086; groups by entrance 1159; space_rules.gd:1073-1078 | stored `parent` (found and hand); derived only when absent (§2.5) |
| A4 | Footprint `at` in room units from the anchor cell; reach 16 cells | layout_placement.gd:710-1017, space_nesting.gd:327-378, overlay_schema.gd:450-456/590-611/794-816, ops_space_fields.gd:110-203, ops_occupancy.gd:66-117, geometry_pointer.gd:349-358, geometry_fields.gd:312-324 | Portal `at` absolute in the parent frame (§2.2) |
| A5 | Fit grown out from the anchor's side; scale, facing from `door` | layout_placement.gd:717-830, storeys.gd:730-737 | the same fit, seeded per Portal from its way |
| A6 | Storey 0 = the entrance's storey (placed first at MMapper cells, the others stacked from it); `entrance_level`; a perch's foot; vertical spaces at anchor z±1 | layout_placement.gd:229-311/360/367-397, storeys.gd:85-98/473-638, rect_index.gd:828-833, map_layout.gd:1336-1348 | the frame's stored numbers (§2.3); up/down Portals |
| A7 | One main door drawn at the anchor; other ways as side doors with fake records (`anchor = room`) | space_entries.gd:24-177, local_space_root.gd:131-381, layout_placement.gd:494-540 | all Portals equal; one drawing path |
| A8 | Ground, palette, rock face, seat floor, region from the anchor room | local_space_root.gd:567-576/742-745/1144-1290, model_footing.gd:66-235, entrance_models.gd:91-244, portal_icon.gd:393-500/853-858 | from the Portal's own way's outside room |
| A9 | Discovery: the main way in known | discovery_policy.gd:245-282, ground_discovery.gd:48-50/212-222, map_window.gd:1599-1636 | the front Portal's way known: today's rule, kept (decision B) |
| A10 | Walking: `crossing.main`, arrival side, way out, pinned frames | rect_index.gd:521-560/680-725, walker.gd:228-322/700-703, instance_surround.gd:298-345/731-814, map_window.gd:1271-1352 | the Portal crossed (remembered on entry) |
| A11 | Window holds a space by its anchor room | local_spaces.gd:48-140/193-206/333-338, space_nesting.gd:51/82-85/229-232, `_by_anchor` layout_placement.gd:24-31 | index by Portal outside rooms |
| A12 | Membership edits keep the entrance; `best_door`; `regrown` re-anchors | ops_membership.gd:125-557 | membership only; Portals re-derived (§2.6) |
| A16 | The id's prefix says what the space is (built or not; path; perch; patch) | room_ways.gd:165/185 (`BUILT_SPACES`), map_room_view.gd:958, layout_placement.gd:445 and portal_icon.gd:230 (`path:hand:`), tools/arrow_census.py:473 (`space:`), tools/readings_places.py:216 (`perch:`), tools/pandora_outdoor_study.py:376 (`patch:`), tools/height_audit.py:28 (frame `patch`), tests/local_spaces_smoke.gd:334-335, tests/rules_build_smoke.gd:159; historical one-off scripts tools/place_by_hand/noc_*.py | a stored `family` on every record (§2.1), read before the rekey |
| A13 | Hand positions name a frame by today's id | 399 positions/sizes in spaces.json; room_positions.gd:22-178; space_entries.gd:231-257 (repoint) | `local` position of the current space (§2.2) |
| A14 | found.json `placed.was` keyed by anchor cell and side | found_layer.gd:888-929, 1005-1019 | keyed by Portal way |
| A15 | Bake answer: `anchor` string, `stands:"anchor"`, `by:"anchor"` | found_tool.gd:1135-1186 (writer); bake readers §1.4 | `portals[]` with `front` |

### 1.3 Data today

| File | What it holds |
|---|---|
| data/overlays/spaces.json (schema 2) | 394 spaces: 186 define their own (185 with anchor, 5 also `entrances`), 208 only override found spaces (116 `state: rejected` in all; 3 stale overrides: `house:119961`, `house:mume:14610018>18852`, `keep:105226`). Prefixes: legend 86, house 82, cave 57, patch 44, stack 28, space 22 ... 7 legacy numeric ids. No `parent`. Fields: display 229 (legendhome 86, portal 83, miniature 59, hidden 1), footprint 85 ({at,size} 56, {own} 27), outside:none 3, stands 3, icon 51, model 19, stairwell_model 16. 865 rooms: 835 positions (427 world `frame:""`, 9 no frame, 399 in a space frame over 40 frame ids), 317 sizes. |
| data/overlays/found.json (schema 3) | `spaces` 1215 (1186 anchored, 1125 of them `prefix:anchor.room`; 29 anchorless with `entrance`; `parent` on 306, depth up to 5; `placed` 1093). `rooms.*.found.move.anchor` 57 (an exit source, not a space anchor: unchanged). `bake.spaces` 954 with `anchor` as a string, display (miniature 591, portal 334, hidden 29), footprint cells, 1329 `entrances` (by anchor 907, plain 298, way 79, rule 36, hand 9). |
| data/overlays/heights_hand.json | 28 statements keyed by rooms only. Unaffected. |
| data/world_overlay.json | 23 rooms, 12 spaces (7 `space:mume:*`). FEAT.76 retires it (shown to the user to keep or drop); still read by overlay_document.gd:47, map_explorer.gd:500, demo_studio.gd:18, ten tools and ten tests. |
| tools/place_by_hand/*.json | 28 specs with anchors (arrows_proposals alone 1068 candidates). They write spaces.json; they are rerun only by hand. |
| data/overlays/drafts | 13 draft overlays with spaces and `frame` positions. |

**Other files naming space ids** (the rekey or their readers must deal with them; §3 step P says which):

| Files | Ids | Readers |
|---|---|---|
| data/world/readings/places/*.json | 543 files carry `space` (465 distinct ids by the adviser's count); each also lists its `rooms` | tools/readings_places.py, place_reading*.py, place_readings_apply.py, readings_cloud/make_places.py, bake/knowledge.py, world_bake.py |
| data/world/pandora_areas.json | 24 ids | pandora_match.py, pandora_spaces.py, pandora_place.py |
| data/overlays/drafts/place-readings*, tools/readings_cloud batches | 9 files | the same readers |
| tools/place_by_hand/*.json and *.py | 48-52 files | place_by_hand.py (writes the hand layer) |
| tests | 44-53 files | themselves |
| tools/arrow_census.py | prefix test | itself |
| src comments, `evidence` strings | text only | nobody; left as written |

### 1.4 Bake readers (mume-00 owns bake; to be coordinated, not edited here)

| Reader | Reads |
|---|---|
| bake/spaces.py:37-137 | `bake.spaces`: anchor (str), rule, rooms, footprint cells, stands, entrances |
| tools/world_bake.py:406-412, 450-462, 531-534, 570-590, 759-761, 856, 1086 | rooms off the land, realised rooms follow the anchor's storey, report name, seat level by `stands`/anchor, coast protection, entrances, footprint cells |
| bake/room_heights.py:802-815 | `left_out_rooms()` reads **spaces.json `rooms` directly** |
| bake/story.py:769-771, settle.py:71-142 | `stands=="anchor"` holds the anchor's height; `record["anchor"]==bridge` |
| bake/surface_io.py:77-126, surface_bake.py:129-274, surface_cuts.py:196-302, surface_outputs.py:60-66, surface_plates.py:157, mountain.py:222-240, fine_stage.py:129, arda.py:206-212 | entrances (`main = by=="anchor"`), portal sides, footprint cells |
| tools/pandora_outdoor.py, pandora_surface.py, pandora_spaces.py, pandora_spaces_show.py | `int(anchor)`, found `parent` walk |

### 1.5 Tests

- Behaviour on fixtures (rewrite the fixtures, keep the assertion): local_spaces_maps.gd (fixtures 32-137),
  layout_order_smoke, vertical_entrance_smoke, seat_vertical_smoke, room_moves_smoke, geometry_ops_smoke,
  overlay_keys_smoke, found_ids_smoke, found_review_smoke, local_spaces_synthetic_smoke (asserts `house:3`,
  `patch:n`), entrance/portal/legend/forest/space_model smokes, test_world_bake_found.py, the pandora tests.
- Real-map ids (map state): big_places_smoke (73 ids), local_spaces_smoke real half, portal_icons_smoke real half,
  entrances_smoke, rules_build_smoke and about 25 more naming one or a few ids. Per "tests guard rules, not map
  state" they look spaces up by a member room (`layout.space_of(room)`), never by id, and golden-only checks go.
- found_equivalence / found_fresh / found_stale: regenerate with the found writer.
- `tools/room_fingerprint.gd` (header lines 10-11; `--against before.json` exits 1 on any differing room) builds
  sampled rooms alone: no frame transform (map_window.gd:2009), no `LocalSpaceRoot`. It is not enough to prove a
  space looks the same; §3.1 adds a layout fingerprint of every space.

## 2. The target model

### 2.1 One space record (overlay schema 4)

Hand layer `data/overlays/layout_hand.json` (spaces.json renamed, FEAT.76). found.json `spaces` takes the same shape
for what the rules find, but stores no Portal sets (§2.6). The example is annotated; comments are not part of the file.

```jsonc
"space:galawons-living-room": {
  "name": "Galawon's Living Room",
  "family": "legend",                   // what today's id prefix says: house, cave, patch, stack, legend, path, ...
  "parent": "",                         // "" = the world; else a space id. Stored, not derived from a room.
  "rooms": ["mume:...", "fp:..."],      // a hand's own space; a rule's space has rule+seed, with add/remove
  "display": "instance",                // instance | miniature | hidden   (portal -> instance)
  "frame": {"base": 0},                 // plain numbers (§2.3); no room
  "front": "mume:437789 north",         // the main way: discovery, naming, a miniature's window
  "portals": {                          // only what a hand set, keyed by the way it serves
    "mume:437789 north": {
      "at": [12.5, -3.0], "storey": 0,  // absolute, in the parent frame (cells, rectangle centre)
      "size": [0.0, 0.0], "facing": "north",
      "look": "door",                   // model | door | window | stairwell | none
      "icon": "house", "model": "res://...glb",
      "origin": "hand", "evidence": "..."
    }
  },
  "origin": "hand", "evidence": "...", "state": "rejected"
}
```

- A Portal is one way in: key `"<outside room> <dir>"`, one Portal per way, no shared Portals (joining two ways into
  one gate is deferred). One-way exits out are not Portals. The way's `to` member comes from the map.
- `family` is a new field because `kind` is taken: a record's `kind` is its model kind (cave 521, house 303, shaft 53
  ... in found.json; layout_placement.gd:440). The rekey writes `family` = today's prefix. (The adviser wrote
  `kind`; same field, other name.)
- `look` replaces the anchor-bound special cases: `door` is today's legendhome and side door, `stairwell` a way up or
  down (today's `way`), `window` a Miniature's window, `model` an instance's entrance model, `none` today's
  `outside: none` and every way in that draws nothing today. `legendhome` stops being a display: an instance whose
  Portals all look `door`.
- `group` is not a Space: it stays the editor's set of rooms (`settle_groups()`), with no frame, no Portals and no
  `space:` id.
- Dropped: `anchor`, `entrances`, `outsides`, `footprint` (moves to the front Portal), `stands: anchor` (Portal
  `stands: room`, the floor of its way's outside room), and in layout records `entrance`, `entrance_level`, `door`,
  `side`, `way` (derived per Portal).

**Room positions.** A room line keeps `position` (world) and gains `local` (its position in its current space):

```jsonc
"mume:1234": {
  "position": {"at": [40.5, -12.0], "was": [...]},          // world: used while the room is in no space
  "local": {"space": "space:bree-west-gate", "at": [2.0, 1.0, 0], "was": [...]},
  "size": {"cells": [0.5, 0.5], "in": "local"}
}
```

`local.space` is a check, not a third position: `local` applies only while that space holds the room. A room that
leaves gets its world position back; its `local` is reported in `layout.stale_positions` (until FEAT.79's lost hand
places) and never applied in another space. `frame` disappears from `position` (always the world).

### 2.2 Frames

| Frame | Coordinates | Room's position in it |
|---|---|---|
| World | MMapper cells (x, y, z) | `position` or the MMapper cell |
| A space | MMapper cells: storey 0 at its rooms' own cells, the other storeys stacked as `lay_out()` stacks them today (§2.3) | `local` or the laid-out cell |
| A Portal in its parent | absolute `at`/`storey` in the parent frame | (not a room) |

An Instance has no transform to its parent: only its Portals connect the two frames. A Miniature's front Portal is
its window (`look: window`) and gives the one transform the drawing needs: scale `min(window.size / box, 1)` or the
hand's `scale`, facing, the window rectangle as origin. Today's `transform`, `placement`, `footprint_origin` and
`footprint_centre` are computed from the front Portal.

### 2.3 The frame is numbers, not a room (decision A)

Today `lay_out()` places the entrance's storey (the rooms joined to it by level ways) at their MMapper cells, offset
zero, and stacks every other storey from it (layout_placement.gd:229-311); `entrance_level` is its z. The frame's x and
y are MMapper's own; only the choice of storey 0 depends on the entrance. It is a storey seed, not an origin. The new
record stores:

- `frame.base`: the MMapper z of storey 0. Storey 0 is the largest level-joined group of members at that z (ties: the
  group holding the lowest MMapper cell, compared as numbers). The other storeys stack from it as today; storeys no way
  joins stand beside, as today.
- For a perch (layout_placement.gd:367-397): `frame.base` as [x, y, z] of the foot's cell and `frame.toward`, the
  row's direction.

A room seeds these numbers once: when the space is made (`snew`, `ssquash`, `sinto`, the rules' first find) or
re-laid by hand, `base` is that room's z. Afterwards nothing reads a room for the frame; every rule re-run and every
load uses the numbers.

Editing guarantee: deleting, removing or moving any member, the former seed included, leaves every other member where
it is. The membership op lays the space out before and after; any remaining member whose cell would change (a storey
that lost the way it was stacked by, or a new largest group at `base`) gets its old cell written as its own `local`.
Those are rooms' own positions in the space, not a frame-defining room. A found refresh that changes members by rule
(no hand edit) lists such moves in `layout.base_moved` instead of writing them.

As built in step 2 (2026-10-22): `base` is an MMapper **cell** [x, y, z], not a level. The rule above (largest
group at z) gave a different storey 0 for about 170 of 1306 spaces, so it is replaced by: storey 0 is the storey with a
room on the `base` cell (the largest where several have); where none has (the seed room left or is gone), the storey
with a room nearest it on its level, then the larger, then the lower cell. Seeded from today's entrance's cell this is
the identity with numbers alone (layout fingerprint 0 differences, no pins). What the old `entrance_level` meant to the
drawing (the level the box stands on its outside room's level, the storeys counted from as drawn) is the front Portal's
placement: `front_level`, the level of the room the main way leads into. Membership ops store `frame` and `parent` and
write the pins as the room's `local` (read in step 2; the rekey writes the rest).

Migration identity: `base` = the MMapper z of today's entrance. Today's storey 0 is the entrance's group; the new rule
picks the largest group at that z. Where the two agree (the rekey counts them; expected nearly all), the layout is
identical with numbers alone, because the stacking order depends only on storey 0 and on the members' order, both
unchanged. Where another group at that z is larger, the rekey writes `local` for the rooms whose cells would differ
(the hand layer for hand spaces, found.json `rooms.*.found.local` for rule spaces) and lists them in its report.
Nothing else is needed.

### 2.4 Ids and names

- Id: `space:<slug>`, slug `[a-z0-9-]+` from the name, never changed after (`sname` changes `name` only). Ids hold no
  room keys, so `OverlayKeys.map_space_id`/`bound_space_id`/`rekey` drop their space part.
- Minted deterministically: spaces are taken in the order of their sorted member keys, so collision suffixes
  (`-2`, `-3`) and made-up numbers come out the same on every run.
- Name: the rules' `name_space()` (space_rules.gd:1134-1180) where it finds one; else "<family word> in <zone> #<n>"
  ("a cave in the Misty Mountains #12").
- All 1215 rule spaces get ids and `family` at the rekey. Across refreshes `FoundLayer.match_ids()` keeps them by
  member overlap (Jaccard), the front way replacing `ANCHOR_BONUS`/`ENTRANCE_BONUS`; `give_way()` keeps the share
  test and drops the "same anchor>entrance" key.

### 2.5 Nesting

`parent` is stored for every space (found.json has it on 306 today; the rekey writes today's derived value
everywhere). A new space with none derives it once: the space holding the outside rooms of most of its Portals, ties
to the shallower. A Portal is drawn in its parent's frame, or the world's, as `place_side_doors` rules today
(space_entries.gd:88-94). The cycle check (map_layout.gd:1074-1086) runs on `parent`.

### 2.6 Layout from the record

The pipeline stages keep their order:

1. Resolve entries (hand over found, field by field; Portals merged by key).
2. Membership: the smallest claiming space holds a room (unchanged); `parent` from the record.
3. Local layout: `lay_out()` from `frame` (§2.3), then `local` positions.
4. Portals derived from members: every crossing into the space (`SpaceNesting.crossings_of`) is a way in. found.json
   stores only `front` and any `look`; hand Portal fields win. Through the identity-proven steps (§3, 1a to 6) the
   placement reproduces today exactly: the front Portal gets today's fit (layout_placement.gd:717-830), the other
   crossings today's side-door placement (`place_side_doors`), and `look: none` where nothing is drawn today. No wider
   per-Portal fit before step 8.
5. Display: the hand's `display`, else today's rule unchanged. The "2-3 rooms in one cell" rule changes the shipped
   look and is its own later ticket: FEAT.92 (`LayoutPlacement.rooms_rule()`, off behind `DISPLAY_BY_ROOMS` until the
   user's look).
6. Elevation and `stand_spaces()` per Portal; `seat_vertical()` per `stairwell` Portal.

Consumers read `MapLayout.portals_of(space)`, `portal(space, key)`, `front_portal(space)`, `portals_from(room)`
(replaces `_by_anchor`/`spaces_from`) and `window_of(space)`. Contract test: no space record, overlay entry or bake
answer has `anchor`, `entrance`, `entrances` or `footprint`; `architecture_smoke` greps `["anchor"]` on space records
out of src/.

### 2.7 Miniature differs only in the Portal

Instance and Miniature share members, `local`, `frame`, `parent` and Portals. A Miniature's front Portal looks
`window`: the rectangle in the parent where its members are drawn, scaled (`realise()`); its other ways are doors on
the window's edge, walked in place (R3 behaviour). Switching `display` changes only that Portal's drawing and whether
the members are realised in the parent; no member line changes.

### 2.8 Every way in drawn (decision C, after the identity steps)

The target is a drawn Portal for every way in, and none for one-way exits out. Today many ways in draw nothing
(`plain` entrances, 298 in the bake answer, and crossings the side-door rules skip). Step 8 turns their `look: none`
into drawn Portals. It changes the look, so it has its own visual check with the user and comes after the identity
steps.

### 2.9 Editor commands on the model

| Command | Today | New |
|---|---|---|
| `snew` | members + `best_door` anchor, id `space:<door key>` | members; `frame` seeded once; Portals derived; id from a name (`snew NAME`, else made up); `parent` derived once |
| `sadd` / `sremove` / `mframe` | edit rooms/add/remove, re-anchor (`regrown`), `hand_back` positions | membership only, with the §2.3 guarantee; a leaving room's `local` goes to `stale_positions`, its world `position` applies again |
| `ssquash` / `sinto` | miniature, footprint from the anchor | a space whose front Portal is a `window` at the cell / in the host's front half |
| `sdoor ROOM` | rewrite anchor and footprint | gone; FEAT.84 adds `sfront WAY` and `sportal` |
| `sinc*/sdec*/sset*/ssize/sface`, footprint drag | footprint relative to the anchor | act on the front Portal, absolute `at` (FEAT.84 extends them to any Portal) |
| `sdraw MODE`, `sname`, `sreject`/`srestore`/`sreset` | | unchanged (portal -> instance; `sname` keeps the id) |
| FEAT.84 `smerge A B` | (none) | B's members join A; both frames are MMapper cells, so `local` carries over unchanged, plus the z difference of the two `base`s where they differ; B goes |
| FEAT.84 `ssplit` | (none) | the selection leaves as a new space of the same display, `frame` seeded from it, `local` kept; Portals derived |
| FEAT.84 Portal markers, `sportal`, `sfront`, the Spaces panel's Portal list | (none) | drag, stretch, turn and restyle each Portal; "go to" |
| FEAT.80 `mlift`/`mput` | (none) | rewrite the selection's positions into the target frame (world `position`, or `local` of the target space, joining it); `mput` beside the front Portal adds rooms in front of it |

GeometryOps: the 81 forwarders are deleted and callers use the Ops directly. OpsMembership loses `best_door`,
`door_rank`, `regrown`, `in_the_way` and `new_space_id` (now `SpaceIds.mint()`); the footprint verbs move to a new
`OpsPortals`. `space_here()` = `space_of(room)`, else `portals_from(room)`.

## 3. Migration in landable steps

### 3.1 Proof for every step

- **Layout fingerprint of every space:** `tools/space_dump.gd` extended with `--all`. Per room: frame (mapped through
  `rekey-map.tsv` from step 3 on), centre, storey, size, realised. Per space: parent, display, and each Portal's at,
  size, facing and look. Plus the `stale_positions`, `base_moved` and fallback lists. Compared with the step's base:
  0 differences.
- `tools/room_fingerprint.gd --against` the base: 0 differing rooms.
- A discovery fixture (which spaces and ways are drawn after a fixed walk) and a walker crossing fixture (enter/leave
  results and arrival sides for a fixed list of crossings).
- Steps 1a to 3: the bake answer (found.json's `bake` section) byte-identical.
- The layout smokes (layout_order, local_spaces_synthetic, local_spaces --map, vertical_entrance, entrances,
  group_frames, editor_move_layout, hand_edits_hold), then `tools/quick_gate.sh` with them once.

### 3.2 Steps

| Step | Change | Proof | Coordination |
|---|---|---|---|
| P | **Prepare.** The layout fingerprint tool and the two fixtures. Every record gets `family` (today's prefix) and the prefix readers (A16) read it. Id readers handled per file group (§3.3) before the rekey. | fingerprints identical | none |
| 1a | **Read model.** `MapLayout.portals_of()` and the rest, built by an adapter from today's records: the anchor's way is the front Portal, side and way doors are Portals, other ways in `look: none`, footprint as absolute `at`. The bake answer is written from Portals. | layout fingerprint; bake answer byte-identical | none |
| 1b | **Drawing** reads Portals (A7, A8, A11): LocalSpaceRoot, PortalIcon, model footing, entrance models and side doors on one path. | room and layout fingerprints; a LocalSpaceRoot node dump of the spaces round the fixture walk | none |
| 1c | **Walking, window, discovery** read Portals (A9 on the front way, A10). | walker and discovery fixtures; layout fingerprint | none |
| 2 | **Layout from the record:** `frame` numbers (§2.3), stored `parent`, Portal placement by today's rules (§2.6.4). Fed by schema 3 through the adapter. | all of §3.1; a new `space_portals_smoke` (removing a space's former entrance room keeps the space, its other Portals and every other member's cell) | none |
| 3 | **Rekey** `tools/space_rekey.gd` (rerunnable on a copy): spaces.json + found.json (+ the kept part of world_overlay.json) under today's layout -> schema 4: `layout_hand.json`, found.json `spaces`, ids and names minted, `family`, `frame`, `parent`, `front`, hand Portals with absolute positions, room `local`, the §2.3 identity pins; and the other file groups of §3.3. Writes `docs/tasks/archive/space-model/rekey-map.tsv` and a report (every old id and position mapped, none dropped; the 3 stale overrides; the pins). Readers accept schema 3 and 4. **The space-structure edit freeze starts** (§3.4). | all of §3.1 through the map; bake answer byte-identical | the found.json writer runs it; no Edit pack open |
| 4 | **Found rules emit the new shape:** `space_rules.emit()` stores `front` (today's anchor choice), `family`, names, no room ids and no Portal sets; `match_ids` by members. `found_tool` writes `bake.spaces` with `portals[]` and, for one round, the old `anchor` string and `entrances[]` (`by`, `main`) so that `surface_io.surface_entrances()` is byte-stable. | a found refresh gives no id churn; fingerprints identical; a bake rerun compared with the B0 baseline (`bake/baseline.sh`) and `surface_entrances()` output byte-identical | **mume-00**: its mountain work reads the compatibility fields (21365cbd5 walks space entrances into the mountain clearance in bake/mountain.py; terrain/mountain-r3 is running). Then mume-00 moves the readers of §1.4 to `portals[]`/`front`, and `room_heights.left_out_rooms` to the members in the bake answer |
| 5 | **Delete the old shape:** the adapter, `anchor`/`entrances`/`footprint`, `best_door`, `regrown`, `_by_anchor` and the id-from-room code; the compatibility fields once mume-00 confirms. A schema 3 user overlay is converted on read once. Contract test; architecture allowlist lowered. | all of §3.1; contract test | mume-00 confirms |
| 6 | **Editor on the model**, built alongside 4 and 5, with R8 folded in (§2.9). place_by_hand writes schema 4. Landing it **ends the freeze**. | editor smokes, geometry_ops_smoke, room_moves_smoke; fingerprints identical | FEAT.77-82 wait for it |
| 7 | **Tests:** fixtures in the new shape; real-map tests find spaces by a member room; golden id checks removed. Starts in P and runs alongside the rest. | quick gate | none |
| 8 | **Every way in drawn** (decision C): a way in with `look: none` becomes a drawn Portal, auto-placed per way. | the user's visual check of a few towns and caves; the layout fingerprint differs only in Portals | the user |
| 9 | FEAT.84 (markers, `sportal`, `sfront`, smerge, ssplit, the panel's Portal list), FEAT.80 (mlift/mput), the "2-3 rooms in a cell" display rule. | their own | |

Rollback: steps P to 2 and 6 are code only; step 3 is one data commit, revertable as a whole (the tool reruns);
step 4 keeps the bake compatibility until step 5.

As built in step 3 (2026-10-22, tools/space_rekey.gd, src/shared/map/space_schema.gd; the report in rekey-report.md):

- Schema 4 is the files' shape; a load reads it back into the shape the layout keeps until step 5 (SpaceSchema), under
  the new ids. A layer of schema 3 or older (pandora.json, readings_ways.json, a user's file, data/world_overlay.json) is
  read through data/overlays/space_ids.json (old id -> new); pandora.json and readings_ways.json stay as written.
- `front` names no room inside: the map gives it (the way's room on `frame.base`, else the member there, else the
  first); 6 records name it as `into` (3 in found.json, 3 hand lines: a way out only, a rule's choice past the exit). A hand's line that places the
  front Portal with no anchor states `front` (28). The front Portal's `at` is absolute; place() reads it back relative
  to the room outside (LayoutPlacement.placed_entry()).
- Ids kept as written: 49 rejections of spaces the rules find that found.json does not hold (the rules' ids until step
  4). Made-up names (20) are only in the ids and rekey-map.tsv; no record stores one yet (step 4 emits names).
- What the old id settled stays settled by it until step 5 (SpaceSchema.order_key(), space_ids.json `was`): the placing
  order's ties, and the looks a space seeds (entrance models, smials, towns, rock caps, a ruin's broken piers, a hall's
  ceiling). Pins written: none (the identity holds with the numbers alone, as step 2 found).
- The found tool reads and writes schema 4: a new find's id is minted from its name, S-18 keeps apart the spaces a hand
  names by their stored id; `found run` after the rekey proposes nothing.

As built in step 4 (2026-10-22, branch feat83/4-found):

- `SpaceRules.emit()` hands on schema 4's shape: `name` (made up, "a <family> in <zone> #n", where the rules find
  none), `family`, `members`, `front` (the anchor choice's way), `frame` seeded from the room it leads into
  (`SpaceSchema.put_front()`/`seeded_frame()`), `into` only where the map would give another room; no `anchor`,
  `entrance`, `way`, no Portal set. Ids `space:<slug>` minted from the name in the order of the sorted member keys.
  found.json's spaces (`FoundLayer.as_rules()`) and the rules' run have one shape; the layout reads both back in one
  place, `SpaceEntries.rules_entries()` (`SpaceSchema.read_front()`), so `layout.derived` keeps the old shape until step 5.
- `FoundLayer.match_ids()` by members: "exact" is now the same front way and family with J >= 0.5 (or the stored space
  0.8 inside the find), the overlap bonus the same front way (FRONT_SHARE 0.3, FRONT_BONUS 0.3); no id equality.
  A stored frame laid over a find keeps the room inside (`SpaceSchema.reframe()`, adopt_found_ids() and the found
  tool's kept_frames(); the tool's reference layout takes the kept frames too).
- The 49 shipped rejections still named by the rules' old ids: the rules keep each space's old id beside the entries
  (`SpaceRules.legacy`, cached), and `named_by_hand()` gives a space a hand's line names so that id (derive() after its
  cache, the found tool after its run). Goes with step 5 once those lines are rekeyed.
- found.json: 8 rule spaces got their made-up name stored (the only accepted entries); ids unchanged.
- `bake.spaces` gains `front` (the front Portal's key, "" for none) and `portals[]` ({key, room, dir, to, front, look,
  icon, by, at, size, facing, storey, stands, cells}, from the world, the front first); `anchor`, `stands: anchor` and
  `entrances[]` stay for one round, each entrance with `main`. The old fields and `surface_entrances()` are
  byte-identical.

As built in step 5a (2026-10-23, branch feat83/5a-old-ids; the old-id paths of our side, before step 5 proper):

- The 49 rejections the rekey kept under the rules' old ids: 42 rekeyed to the id the rules mint today (matched by
  members), 7 dropped, since they turn down nothing the rules find any more (their rooms are hand spaces' now: Rivendell's
  three legend homes, the Grey Havens' Herb Garden and Tree Balcony, a piece of Weathertop, one folded into the
  Subterranean Torrent). `SpaceRules.legacy`, `legacy_ids()`, `named_by_hand()` and `kept_id` are gone.
- S-18 (the one-place merge) held those 42 apart by comparing the old id with `<family>:<anchor key>`, which a minted id
  cannot be (the rules mint it after S-18). Each of them now lists the rooms it turns down (`members`, a new hand space
  field), and S-18 holds a piece apart that shares at least KEEP_SHARE of them (`SpaceRules.listed_apart_rooms()`), as it
  already did for a stored space. The rules' 1257 spaces come out the same.
- The rules mint no id over a space of the hand's own (`SpaceRules.hand_own_ids()`: lists its rooms, not turned down,
  not in found.json): the rules' Stairwell (32 rooms, turned down) took `space:stairwell`, the id of the hand's legend
  home in Rivendell, which `named_by_hand()` had hidden; it is `space:stairwell-2` now.
- A load names a new space as the found tool does: `adopt_found_ids()` passes the matcher the tool's `mint` (the rules'
  id where free, else minted again from the name, `-2` on) for a found file of schema 4, where it gave `#2` on the
  taken id. Only the 42 unstored spaces are new, so only their ids moved (six of them, e.g. `space:moria#2` ->
  `space:moria-2`); before, the found tool proposed them as added spaces.
- found.json still stores, as the `parent` of 59 spaces, the old ids of 7 of those rejected spaces (the rekey kept
  them); `found run` proposes them renamed (`compact:mume:13322210` -> `space:fornost`), 59 `parent` entries. Accepted
  in a trial (not committed), the dumps and fingerprints stay 0 and the next run proposes nothing else.
  The found writer accepts them.
- The place_by_hand specs name the new ids (through the table, or the rekeyed rejections), so `space_id()` finds them
  as written; the two stale own entries of grey_havens.json (`stack:map:1611`, `stack:map:1642`) and the own entries of
  outside_towns.json and rivendell.json that the legend homes replaced are left as they were (a re-apply checks first).
- pandora.json (its spaces, frames and the area numbers in its header) and readings_ways.json name the new ids, renamed
  through the table in place; they stay schema 3, whose reading through the table is now a no-op for them. A user's file
  of schema 3 is read through the table, and its first save writes schema 4 (step 6).
- What the old id settles stays (SpaceSchema.order_key(), `was`): the placing order's ties and every look a space seeds
  hash the old id. The new id would change those looks (the room fingerprints and node dumps would differ); a stored
  value would have to be written into found.json for the rules' spaces, which only the found writer writes, and carried
  by the found tool. So space_ids.json keeps `was` (and `ids` for a user's old file) until that is done.

As built in step 5 (2026-10-24, branch feat83/5-final, after the bake side on feat83/5-bake-readers; the old shape gone):

- The bake answer (`bake.spaces`): `rule`, `family`, `origin`, `display`, `rooms`, `footprint` (the world cells the space
  takes, absolute), `front` and `portals[]`; no `anchor`, `stands` or `entrances[]`. `front` is the main way's key from
  MapLayout.front_way(), also where that way is a way out only: 18 spaces (a-burnt-down-house, a-lonely-hill,
  a-precarious-ledge, a-space-in-eregion-1, a-space-in-the-ancient-broken-road-1, a-steep-slope, damp-ledge, damp-tunnel,
  deep-beneath-the-earth, escape-passage-2, inside-a-dark-and-damp-cave, on-high-branches, rivendell-2, rocky-cavern-2,
  the-grey-tiled-tunnel, the-lorien-surroundings-2, the-old-castle, the-tunnel-under-trail-end) had `front` "" though
  their main way names a world room; each now names that way (the room the old `anchor` named), with no Portal there
  (decision C: no Portal at a way out; a Portal would also cut a door in the land and draw a window or a door). The user,
  2026-10-24: "Ok, give the rooms a front room". bake/spaces.py takes the front room from `front`; the front
  Portal's `stands` "room" and `by` "front".
- A space record (MapLayout.space()): its main way is `front` {room, dir, to} (SpaceEntries.front_room(), front_side(),
  front_stair(), front_into(); MapLayout.front_way() is it); no `anchor`, `side`, `way` or `entrance`. `stands` "room".
  The front index MapLayout._fronts_from / SpaceNesting.fronts_from() is the old `_by_anchor`/`spaces_from()` under the
  model's name: a main way that is a way out only has no Portal, so portals_from() does not replace it (FEAT.105, A11).
- Overlay spaces are held in memory as the files write them (schema 4): `front`, `into`, `portals` by way, display
  "instance". SpaceSchema's readers are the layout's way in: said_fit() (the front Portal's `at`, `size`, `facing`,
  `own` in the placer's terms), said_display() (an instance is "portal", or a legend's home where its front Portal looks
  "door"), said_ways() (the other ways, as the side doors read them), said_stands(), said_nothing_outside(). Portals
  merge across layers way by way, field by field. A Portal for the main way, whichever it is, where a layer states no
  `front`: `portals["front"]` (SpaceSchema.MAIN_WAY; the editor writes it so, and a schema-3 footprint with no anchor is
  read so). The schema-3 adapter (space_from_v4, space_v4, read_front, found_from_v4) and tools/space_rekey.gd are gone.
- A layer of schema 3 or older (pandora.json, a user's file) is read into schema 4 once, as it loads
  (SpaceSchema.spaces_from_v3()): its anchor the `front` and `into`, footprint/outside/stands/legend home the front
  Portal, `entrances` (and `outsides`) Portals, "portal" an "instance". A footprint's `at`, room units round the room
  outside, is kept as the Portal's `offset` (SpaceSchema.OFFSET), which the layout reads as before and a save writes as
  the absolute `at` round that room as laid out. layout_hand.json's two rejected spaces still in the old shape (Hobbiton,
  the Ivy Bush Inn) were rewritten.
- found.json: a placement answer's `was` names the front room's cell `front`, a stairwell seat's ends `outside_at` and
  `inside_at` (Storeys.vertical_ways() `outside`/`inside`); the found diff's type `anchor` is `front`. Refreshed by the
  found tool (1086 `placed` entries, the same answers under the new words; a second run proposes nothing).
- The rules' working records name the main way front_room, front_to, front_side, front_stair.
- Kept, with their follow-ups: SpaceSchema.order_key() and space_ids.json `was` (the looks and ties still seeded by the id
  before the rekey: FEAT.106); the layout's computed fit `record.footprint` round the front room, rooms held as schema-3
  lines in memory, A11, the six seat_vertical spaces, groups' parent (FEAT.105); three hand Portals at the rules' front
  way with no `front` that never applied (FIX.265). space_ids.json `ids` stays for reading a user's file of schema 3.
- Contract: tests/space_shape_smoke.gd. architecture_smoke `space_anchor`: 82 reads in 15 files -> 4 in 3 (the schema-3
  reader and two records that are no space).

As built in FEAT.105 (2026-10-24, branch feat105/no-old-way; the old way gone from the layout, the files and the editor):

- The front Portal's fit (item 1): place() keeps it in the Portal's terms, `record.front_fit` {at, size (cells of the parent's
  frame), facing, toward} (LayoutPlacement.put_fit()); `toward` is the outside room's point it was measured from, in room
  units from the rectangle's middle (its cell's middle for a fitted rectangle, its rectangle's middle for one a hand placed,
  one inside the room and one at its stairwell), which PortalIcon.front_aside() needs to stand a way in along a model's
  front. SpaceEntries.list_portals() gives it to the front Portal. `footprint` and `footprint_origin` are gone from the
  record (SpaceNesting.footprint_origin() too); its readers read front_fit or the Portal (LayoutPlacement.fit_units(),
  fit_facing(), fit_in_units() for the editor's steps, which work in room units round that point; spot_fit() for a side
  door's and a stair head's drawing). The bake answer's `footprint` (the world cells a space takes) is unchanged.
- Rooms (item 2): held in memory as the files hold them: `position` the world's place, `local` {space, at, was} the place
  in a space, a size made there "in": "local" (a `local` of the space alone where only the size was made there). One API
  reads and writes them (SpaceSchema.place_in(), place_of(), place_frame(), put_place(), size_frame(), put_size(),
  drop_local_place(), repoint_room()); a layer's line laid over the one under it by SpaceSchema.lay_room_over() (a `local`
  naming only its space keeps the place under it). A room keeps its world `position` while it is in a space (2.1); msize
  takes a world position as the room's place for when it leaves, not as a place elsewhere. room_from_v4(), room_to_v4(),
  room_v4() and same_room() are gone.
- The reader of schema 3 stays, read once as a layer loads (SpaceSchema.spaces_from_v3(), rooms_from_v3(), translate_ids()
  through space_ids.json `ids`): a user's overlay saved before FEAT.83 may be in that shape, and the generated layers
  pandora.json (tools/pandora_place.py: 20 spaces with `anchor`, 2255 positions framed by a space) and readings_ways.json
  (316 framed positions) are written so; data/world_overlay.json is schema 2 (FEAT.76 retires it). Their writers moving to
  schema 4 would let the reader go.
- A11 (item 3): SpaceNesting.spaces_held_by() indexes a space by its main way's room and every Portal's room outside it:
  the window holds and streams it from any way in. fronts_from() stays the main way's index (a main way that is a way out
  only has no Portal).
- The seat (item 4): MapLayout.seat_vertical() lists the Portals of the spaces it seats again (list_portals(only)), so
  their front Portal stands at the seat and looks as the space is drawn: 304 spaces in the bake answer (6 change look:
  A Deep Rocky Hole, An Empty Fox Hole, Cramped Pit window -> stairwell; Rocky Cleft, Inside of a Wagon, Slate Tunnel
  stairwell -> window). Nothing drawn changes (the node and room dumps are equal).
- Groups (item 5): a group takes its stored `parent` (sdraw group writes it), else the holder of its main way's room.
- Words: the room a main way leaves from is the front room in the layout, the rules (choose_fronts(), front_space(), the
  S-13 scores front_*), RuleSettings and data/world/rule_settings.json (space.front.*, space.kind.front, words.front), the
  stand on its floor level.floor "room" (settle input `front_room`); FoundLayer.stored_family() no longer reads an id.
  The FEAT.92 switch and census are gone. tools/spaces.gd writes no schema-3 footprint.
- FIX.265: the three hand Portals state `front` and apply (A Bear's Cave in the Ridge's mouth in the cell west of 9020; the
  two hobbit holes where the fit stood them already).
- Kept, with FEAT.106: SpaceSchema.order_key() and space_ids.json `was`. A stored number cannot keep the looks: they hash
  strings made with the old id ("town:" + id, "smial:" + id, "corner:<id>:<corner>", id + ":worn" ...), and the
  placing order compares the ids as strings; a number in their place reshuffles those looks (the user's call).

### 3.3 Files naming space ids

| Files | Choice | Why |
|---|---|---|
| data/world/readings/places (543 files) | rekeyed by the tool (`space` field through `rekey-map.tsv`) in the step 3 commit | data written by cloud runs; its readers match by id, which labels the place; new runs write the new ids |
| data/world/pandora_areas.json (24 ids) | rekeyed | data |
| data/overlays/drafts (place-readings*), tools/readings_cloud batches | rekeyed; their `spaces` sections converted to schema 4 | overlay-shaped drafts that may still be applied |
| tools/place_by_hand/*.json specs | rekeyed and converted to schema 4 | they are rerun to rewrite the hand layer |
| tools/place_by_hand/noc_*.py one-off scripts | left as written, marked historical | not rerun; their prefix filters read old frames only |
| tests (44-53 files) | switched to member-room lookup in steps P and 7; fixtures converted by the tool | tests guard rules, not map state |
| tools/arrow_census.py:473 | reads `family`/`origin` from step P | a prefix reader |
| src comments, `evidence` strings | left | text |

### 3.4 The space-structure edit freeze (decision D)

From the rekey's landing (step 3) to the editor's (step 6), these commands refuse with "space edits wait for FEAT.83's
editor step": `snew`, `sadd`, `sremove`, `mframe`, `ssquash`, `sinto`, `sdoor`, `sreject`, `srestore`, `sreset` and
the footprint verbs. Room positions and sizes stay editable (`mset`, `minc*`, `msize`, drags). The editor step is
built alongside steps 4 and 5 so the freeze stays short. No Edit pack runs during it.

## 4. Decisions and questions

### 4.1 The user's decisions (2026-10-22)

- **A. The frame.** "If this member is only used once for initialization - ok. If it becomes reincarnation of the
  anchor under another name - not ok. This room should be possible to delete right after the space with it was
  created. Delete, remove, move - anything." Applied in §2.3: a room seeds `frame` once, and the frame is stored as
  numbers.
- **B. Discovery:** the main way, as today. Applied in A9: the front Portal's way.
- **C. Drawn Portals:** "Every way in, not one-ways out though." Applied in §2.8 and step 8, after the identity steps.
- **D. Edit freeze:** yes, keep it short. Applied in §3.4.

### 4.2 The adviser's answers, taken as defaults

- One Portal per way; joining ways into one Portal is deferred.
- Hand-placed Portals and miniature windows stay where put when their way's outside room moves, flagged when more
  than 1.5 cells from it; automatic Portals follow.
- A room leaving a space: its `local` goes to `layout.stale_positions` until FEAT.79.
- All rule spaces get ids, minted deterministically, with `family`.
- found.json stores no rule Portal sets; `group` is not a Space; `sportal`/`sfront` and the Spaces panel's Portal
  list are FEAT.84's; FEAT.80 says "beside the front Portal".

### 4.3 Names and nicknames (the user, 2026-10-22)

- **Made-up names accepted.** About a thousand rule spaces have no name from the rules and show as "<family word> in
  <zone> #<n>" ("a cave in the Misty Mountains #12"). The user: "A cave #12 is ok, may be a way to rename would be
  great. Some places are known in the game, by some nicknames even. Like "vellum" is the troll place west of slag pit.
  Because vellum scroll loads there".
- `sname` renames (the id stays). A space also keeps `aliases` (players' nicknames, e.g. "vellum"), set with
  `salias add|remove NAME` in the editor step (step 6) and stored in the hand layer. Space lookup (editor, Spaces
  panel, map search) matches name or any alias. A hand name or alias wins over a rule name.
