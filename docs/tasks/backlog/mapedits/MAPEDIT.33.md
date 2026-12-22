---
id: "MAPEDIT.33"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.33"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.33 — Rivendell: arrows, jumps and strange layouts all over the place

## Request

Request: the user, 2026-10-15, in the game after looking at the Last Homely House (8050) from outside: "8050 - nice,
but rivendell seems to be a total mess. Arrows, jumps, strange layouts all over the place".
Rooms / stable keys: Rivendell (the valley, the Last Homely House and its grounds; e.g. 8050, 8057, 7989, balconies
18141-18147); the full set to be listed by the census.
Also the user: "No roofs in most buildings, like 7991, 8012 etc" (The Bakery 7991, mume:10913207; The Rivendell
Smithy 8012, mume:9546107): Rivendell's buildings drawn without their roofs.
Expected result: Rivendell laid out so that its ways meet without arrows or jumps, the house's rooms and grounds in a
readable, natural layout; the census of arrows/jumps there drops to the accepted exceptions; every roofed building roofed from outside
(the 2026-10-15 rule: the lid off only while the character is inside it).

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: alone; worktree agent-a0639112578fbc580 (branch rivendell), landed by the coordinator 2026-10-16
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: step 1, the Last Homely House: nine rooms by hand in data/overlays/spaces.json (tools/place_by_hand/rivendell_mapedit33.json): the Entrance (8037) three cells, the Stairway (8050) two deep, the west Grand Hallway (111247) three long, the Graceful Archway (105212) north of the Stairway, the Balconies over the River (18141, 18144) and of the Sunrise (18146, 18147) two cells, A Slopy Trail (111192) two cells. Roofs: MapBuildings.on_level() keeps a cell lidless only while the storey over it is drawn (The Bakery 7991, The Rivendell Smithy 8012 roofed from the courtyard)
Undo: take the entries whose evidence starts "MAPEDIT.33" out of data/overlays/spaces.json (their `was` values are the before)
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: Q1, the Graceful Archway's way east to the White Platform (105219), still a far way

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: partial. Far ways inside Rivendell 26 -> 19 (tools/arrow_census.gd; storage/mapedit33/far_before.txt, far_after2.txt); the 19 left (the courtyard's shops, the vineyards, Magica's rooms, the northern part's bridges) are step 2
Focused checks / batch quick gate: buildings, town_sides, local_spaces, big_places, entrance_models, elven_roof, smial_roofs, upper_storey_town smokes ok with the map (storage/mapedit33/smoke_*.log); the landing's --gate
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: not inspected; the user in the game
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: open; step 1 landed; step 2 the 19 far ways left, and Q1

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24 audit:** step 1 landed 13203fe23 (far ways 26 -> 19); step 2 probably inside MAPEDIT.72; close after arrow_census shows the 19 gone.

**2026-10-27, step 2 (branch claude/mapedit-80-105-33, the coordinator's overnight batch with MAPEDIT.80 and 105):** census on main
81d5507ca (tools/arrow_census.gd, frame space:rivendell-2): MAPEDIT.72 had already brought the 19 down to 16 entries "inside" (8 pairs, Q1
among them). Fixed by hand (tools/place_by_hand/rivendell_mapedit33_step2.json, three `local` lines in the keep
space:northern-entrance-of-the-last-homely-home): the two bridges of the northern part. A High, White Bridge (105228) a storey over the
west half of The High Garden (105221, "To the east, the archway transforms into narrow stairs which lead steeply upwards"); The Curving
Bridge (105229) east of it, a storey up, running north over the garden's east half to the south half of the Winding Building (105224, "A
steep stair rises towards the south ... towards a curving bridge"); Sylvari's House of Meditation (110148), the storey over the Winding
Building, keeps that cell's north half (still west of the Tower of the North 110119, its only way). Both bridges stood five rows north.
The keep's fit moved its whole block two rows north as a result (all its rooms with it, no new overlap, no way changed but these).

Census before -> after (whole map): arrows 291 -> 292 (the one new is MAPEDIT.105's, not here); Rivendell inside far ways 16 -> 12, no
new arrow or crossing in the frame; `place_by_hand.py check` of the spec: 0 stale, 0 exits that do not meet.

Left (12 entries, 6 pairs), each blocked by rooms that stand between, not by a single room's place:
- Q1, the Graceful Archway 105212 east to the White Platform 105219: the user's (not touched).
- Steep Path through the Vineyards 101335 down to the Vineyards 8020 (5 cells apart on one storey; Naril's house 8054/8063/8064 and the
  Hunter's Guild stand between the street's east end and the vineyards).
- Path towards the Northern Part 105227 south to the Hunter's Guild 115621 (the keep two storeys up and five rows north; Magnolia's rooms
  8062-8070 and Magica's balcony and gazebo stand between).
- Path by the River Bruinen 8029 south to the Bottom of a Waterfall 8030 (the River House, the Hall of Swords and the balconies between).
- Magica's Relaxation Room 96871 (the guild's upper storey) west to its Balcony 96873 and east to its Gazebo 96872: west is the Last
  Homely House's storey (the Council Antechamber 8055 over the Tailor 8011), so the balcony has no free place there.

Open question (for the user): the five far ways left need one block moved, not a room: the residency street (101329-101336) or Naril's
house for 101335-8020, the keep with Magnolia's rooms for 105227-115621, the river rooms for 8029-8030, the house's storey for Magica's
balcony. Rework Rivendell's east block (a step 3, a few hours with captures), or accept these as stairs and doorways with words (no line,
as now)? Recommended: accept them; they draw no line and the user's complaint was the arrows and jumps, now 0 arrows in the frame.

Undo: drop the three lines tagged "(tools/place_by_hand.py, rivendell-mapedit33-step2)" from data/overlays/layout_hand.json (they have
no `was` of another hand's; the rooms go back to the keep's own layout) and the spec file.
Visual status: needs-verification; captures 105221-play, 105229-playE/wide before/after: https://claude.ai/artifact/CjiYgokSA3M7t8HriCkBv9 (before, the bridges stood alone in an
empty field with a far-way label "Winding Building"; after, raised decks over the garden inside the keep).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
