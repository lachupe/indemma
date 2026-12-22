---
id: "FEAT.142"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/exits"
legacy_id: "FEAT.142"
owner: "unassigned"
closed: "2026-11-08"
---

# FEAT.142 — EdgeWay: one owner record per edge, read-only first, with the exits census as a tool (exits packages 0, 0b, 1)

## Goal and scope

Type: task. Depends on: none. Part of FEAT.141 (exits and openings), its packages 0, 0b and 1.

Spec: `mume3d-knowledge/proposals/exits-openings-2026-10-28/ADVICE.md` §4 (the EdgeWay record, owners with line
anchors) and `CONCEPT.md` §4.1-4.6 (added fields, input precedence, data shape, contract tests).

- **0, census as a tool:** move the study's `tools/exits_today.gd` and `tools/census.py` into mume3d `tools/`, one row
  per edge with today's drawn answer, the class and an HTML list with marks like `tools/entrance_census.py`. Add the
  count of hidden exits with no DOOR flag and the one-way count.
- **0b, place-type classifier:** whole-word match on room names and texts, not space names (CONCEPT.md §3.1: a third
  of the instance exits are misfiled, "well-kept" farmhouses as wells, "towering" paths as towers).
- **1, EdgeWay owner, read-only:** one record per undirected edge, computed once in `LayoutPipeline` after spaces and
  Portals, with `closure_a/b`, `passage`, `way_kind`, `door`, `profile`, `material`, `cover`, `dressing`,
  `class_pair`, `evidence`. Shown in the dossier and dumped beside today's answer. Builders unchanged.
- D7 (decided by the study, open to the user's veto): FEAT.91 package 11's one barrier record per edge is this same
  record, not a second one.

## Acceptance

- The census tool runs headless and writes its table and HTML list to sibling `storage/`, never into the repo.
- EdgeWay is computed once per edge and handed to both rooms; contract tests T2 and T5 (CONCEPT.md §4.6) run as
  warnings on synthetic maps.
- No drawn change: piece fingerprints equal before and after. The owner-against-builders diff is written out as the
  bug list for FEAT.141's packages 2-11.

## Validation

The new rule smoke on synthetic maps; `tools/quick_gate.sh` with it and `architecture_smoke`; the census run once on
the shipped map.

## Decisions and evidence

- Study: `mume3d-knowledge/proposals/exits-openings-2026-10-28/` (README, CONCEPT.md, ADVICE.md, census/).
- D8 (a new exit-words reading run) waits for this ticket's diff (FEAT.141).

- 2026-11-08: package 2's core (EdgeWays.door_on, made_of on the edge's answer) is on main; the ThinkPad branch feat/exits-pkg2-door-once (never pushed) may be obsolete; FEAT.144 T1 goes on from main.

## Handoff / resume

Updated: 2026-11-08 CET (record refreshed; package 2 reached main through FEAT.67 S2 and FEAT.144 T1a)
Commit: the branch `feat/exits-pkg2-door-once` does not exist anywhere (the ThinkPad confirmed, 2026-11-08). Its core reached main
through FEAT.67 S2 and FEAT.144 T1a (EdgeWays.door_on()/look_on(), made_of() on the edge's answer, the leaf builders on
EdgeWays.family_on()); the user's look at the changed doors is dropped as a next action.
Implemented: package 2 (FEAT.141 "door look once", FEAT.114 item 2, FEAT.144 T1's resolver step).
- `EdgeWays.door()` / `door_on()` / `look_on()`: the edge's door alone (no boundary() of either face), made once per edge
  under the owner's lock, a read-only dictionary both faces get: flags, names [a, b], called, named, family, look
  (MapPresentation.door_look() once, T5), secret, cover (where either face's door is hidden), growth (growth_look()), face.
  Dropped with RoomDataCache.stamp_of() (layout counts, overlay and its forget count, Discovery). A side whose own way leads
  elsewhere takes the door of the room across that leads here (`_door_across()`, as door_entry() does). A face no edge holds
  (a legend home's way with no DOOR, a seen gate Discovery hides, a way off the map) keeps its own look, asked once a face.
- Which name the look is read from (`EdgeWays.door_named()`, D1 "not plain - according to exit nature"): the leaf name both
  rooms hang (`called`, the lower room's) unless it says nothing of what the door is made of (no family, no material) and the
  other face's name does ("rocks" over "secret", "boulder" over "hole", "mouldstone" over "fungialcove"); never a name of a
  piece of wall (family "wall": drawn flush and unseen, against D1's "visible when found"); a hand's `door_leaves` stands.
- Builders read it: MapPresentation.local_boundary() (EdgeWays.look_on()), RoomDoors.made_of() (made_on(door, walled):
  the look where it is one of LOOK_LEAVES, else the family; a "stone" side keeps the family), BarrierOpening.hidden_cover()
  (the edge's cover, gated by the face's own HIDDEN: secrets stay package 6's), GrowthDoorway.look_of() (the edge's growth),
  room_sides' open_door_kind test, the dossier's Ways rows. Deleted: `MapRoomView.door_families` and the per-face
  door_look() reads (room_doors, barrier_opening, map_presentation, dossier; tools openings_census, door_objects_census).
  Records are made lazily on the thread that asks: the rooms' sides are built on the main thread (MapWindow.make_room(),
  before RoomPlans hands the plan to a worker), so that is where doors are made in play; a relayout's thread asks for its
  new layout (`EdgeWays.of(..., on_layout)`). No LayoutPipeline stage: all records up front cost ~30 s of a load.
- T5 enforced: tests/edge_ways_smoke.gd builds every room of its map twice and counts the owner's door_look() asks (once
  per edge with a door at a side, none the second time), checks both faces hang one leaf, D1's name choice, the door is
  read-only, and scans src/ for any door_look( caller but EdgeWays (strings and comments left out).
- tools/edge_ways_census.gd compares what the builders now read per face (look_on(), made_on(), hidden_cover()), skips a face
  that builds no door at the side ("-", class door_one_face), splits cover_one_face (HIDDEN on one face: package 6) and
  growth_in_wall_portal (the faces are two places), and writes door_changes.jsonl (each face whose look/leaf/cover the
  old per-face rule gave otherwise).
Validation: census on adra-2026-09-20 (storage/exits-pkg2/after-census): door_look_faces 52 -> 0, leaf_not_record 14 -> 0,
leaf_faces 13 -> 1 (14967|34357, the Moria West-gate: the inlay's inside face is a stone side and keeps the plain leaf by
rule), cover_faces 77 -> 0 (54 now cover_one_face, all inside secret_one_face: package 6), growth_in_wall 69 -> 22 + 45
growth_in_wall_portal (both faces hang the same growth leaf; the 22 are growth doors in tunnel or indoor walls, a clump in
an arch: a look question, not a disagreement); T5: 2,294 door_look() asks for 2,180 doors and 5 loose faces (the rest asked
before the load's last layout change dropped them). space_dump --all against the base: 0 differences. room_fingerprint over
the 3,698 door rooms + the usual sample (6,023 rooms) against the base: 61 rooms differ, 8 of them metadata only
(storage/exits-pkg2/changed_doors.tsv, fp-diff.json). Captures before/after of 8 doors: storage/captures/exits-pkg2/
(pair-*.png). `tools/quick_gate.sh` edge_ways, room_dossier, props, doors, outdoor_doors, growth_doors, found_doors, door_leaf_kits, door_state, door_row, inlay_door, door_ways_down, barrier_openings, growth_barrier, barrier_rocks, entrances, entrance_models, creature_entrances, catacomb_entrance, vertical_entrance, terrain, town_sides, architecture smokes: PASSED (25 of 25, 174 s). architecture_allowlist: map_presentation.gd upward_edge 1 (EdgeWays), with its reason.
Next action: none for package 2. What followed it: archways are FEAT.144 T10 (and FEAT.67 R2-walls), secrets are D4
(FEAT.144 T1b-2, landed cb69d109d).
Blockers / unverified: none for this record; the two look notes below go with FEAT.144 (openings) if they recur. 97154 Inside a Fallen Tree (oldbark, a stone side): the growth clump hung in the arch is low and the
arch reads as open (hang_clump_leaf's size, older than this). Where both faces name the door specifically and differently
(1144|1145 rocks/bushes, 79983|79984 seal/fireplace) the lower room's name wins on both faces, the other face's look is lost:
seen only where the faces are two places (a Portal) or the lower room's copy is not drawn.
Proposed TODO / changelog text: "FEAT.142 package 2 (FEAT.141 door look once): every builder reads the edge's door; the look is
asked once per edge; an openly named hidden door takes the look its name gives (D1); 53 rooms draw a door differently."
