---
id: "FEAT.212"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/caves"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.212 — Caves as one rock shell from the bake: chambers and passages on a wandering outline, no cell walls
## Goal and scope

Caves and caverns read as natural caves, not square rooms: the bake builds one continuous rock shell per cave group,
whose walls follow a wandering outline around the rooms (chambers) and the ways between them (passages), never a cell
line, with a rough ceiling; the client draws it as the only thing that draws cave walls (the kit cave walls retire, no
two systems side by side). Shares its shaping (the face_line wander, "no straight lines in nature") with the landform
field of the canyon work, not a second outline system.

Order (the user, 2026-11-08): after the current main topics (sides FEAT.67, openings/exits FEAT.141/FEAT.144), then
canyons and land cover; then this. Most of its value is inside instances (98% of cave rooms are in local spaces), so it
follows FEAT.67 S3.4's instance frames.

## Acceptance

- Touching rooms of one cave form ONE chamber (a 2x2 block is a bigger cave, not four passages). Rock stands between
  touching rooms only where something says so: words of a wall or partition, differently named passages side by side, a
  level change. A census of touching cave rooms without exits, by kind, comes before the rule is fixed.
- Everything respects the shell: the player collides with it and walks inside the hollow; props and items are placed
  inside the hollow's floor outline, never in the rock; wall-mounted things (hanging torches, sconces) stand on the shell's
  surface by its normal.
- View from above follows the house-lid rule (WindowRoofs/MapRoof): the top over the player's part of the cave is not
  drawn, rock top between the camera and the player fades like a wall in the way, the ceiling only in the first-person view.
- Ways out are mouths in the shell (FEAT.67 S3.3 C's doorways and cave mouths become openings in it); up/down exits are
  cut through floor or ceiling.
- No outline point on a cell line; open only at ways out; one drawer per edge.

## Validation

Rule tests on made-up maps (room middles and walk lines inside the hollow, touching rooms merged unless a stated reason,
no cell-line runs, open only at ways out, one drawer per edge, props inside). Off-screen captures of the Mirror of Ice
caves (119232-119245) and an instance cave for the user's look. quick_gate plain; the landing package's bake.

## Decisions and evidence

- Prototype 2026-11-08: branch poc/cave-shell f386cbaf9 (not landed), bake/cave_shell.py over the Mirror of Ice caves
  (14 caverns, ~1 s; 16.8k triangles; the view lighter than kit walls: 571 -> 409 draw calls). Notes, pictures and the
  user's requirements: storage/cave-shell-poc/README.md (sibling storage).
- The user on the prototype: "The cave for sure looks much better than before ... Proper step in right direction."
- Rejected: a client-side bumpy cave kit on the grid (poc/natural-cave-kit, storage/cave-kit-poc/): caves read square
  because of their outline, not their pieces.
- Estimate of the real thing: about 1.5-2 weeks (bake stage after the sides work, streamed in tiles; client drawer; the
  lid rule; collision; prop placement; tests).
- 2026-11-11: runs after canyons, when out of other work; the shell opens at the cave_system mouth records of FEAT.226/FEAT.228. Kitless caves stay plain cave: add a guard test (a cave room without a kit gets kind rock, no kit module, no arch frame). Source: storage-notes/reviews/fable-bake-review-2026-11-10.md finding 8; plan docs/current/plan-landscape-2026-11.md.

## Handoff / resume

Updated: 2026-11-08 CET
Commit: none (ticket only)
Implemented: nothing; prototype only (poc/cave-shell)
Validation: none
Next action: after FEAT.67/FEAT.141/FEAT.144 and the canyon work: a design spec from the prototype and the requirements above
Blockers / unverified: FEAT.67 S3.4 instance frames; the landform field (canyon phase 1) for the shared shaping

## Plan 2026-11-25: the cave features to the end (Cave systems session)

The user via the Coordinator, 2026-11-25: open features first, then bugs, map edits last; the cave features to the end, one PLEASE LAND
per bake. State: waves 1-5 on main (the ABR caves are wave 5, ADR 0095, FEAT.353 at the user's look); wave 6 (37 small caves MUME calls
INDOORS, FIX.482) on fix/cave-batch-1; orc and rock-cut kits are shell rock; FIX.640/641 (the frame's land and the surround round shell
caves) and the wall props on the rock landed. The handoff below (2026-11-08, "prototype only") is history.

Order, by what blocks what (decided alone, the user away). Waits its turn: the Coordinator, 2026-11-25, by the user's new method
(sessions code, the Coordinator bakes, one topic at a time): the caves come after houses and settlements; step 1 only until then.
1. fix/cave-batch-1: wave 6 and the cave bug batch's re-checks (one bake).
2. FEAT.212 leftovers, one branch: the guard test (a cave room with no kit is shell rock, no kit module, no arch frame; on the bake's
   side output: no wall piece on an edge between two shell rooms); the 153 cave kit-wall sides standing on open land (Special Objects'
   census: indemma-knowledge census/cave-kit-sides-on-open-land-2026-11-25/cave_sides.tsv) taken into the shell; a census of rooms that touch but stay apart, and
   the rule for them; up/down ways cut through the shell (checked against FIX.524's opening). Collision and wall-mounted things on the
   rock are done (props_smoke; fix/shell-wall-props).
3. FEAT.356 + FEAT.214, one branch: dressing on shell rock (one mechanism: a room's culture gives wall pieces and props on the rock,
   no kit walls): Goblin-town's orc banners back; plain caves take their neighbours' culture as props. No new models without the user.
4. FEAT.176: underground pillared halls (113342): design, then one bake.
5. FEAT.262 step 0 alone (underground frame land never brighter than the floor); the water waits for FEAT.261.
6. FEAT.305: the small hill for hillside caves, option 2, a preview with 118877 E, 13045 S, 880 S (bakes are allowed again).
7. FEAT.226 then FEAT.224: the landform field's leftovers and the cave-mouth humps; FEAT.224's open user questions stay open.
8. FEAT.302 step 0: the table of instance zones (read-only); the epic's pilot waits for the user's zone list ("which zones are in").

### Step 2 done 2026-11-25 (fix/cave-20680); what is left, stopped by the user's word (usage limit: no step 3+ now)

- Step 2 as landed: no cave kit face on any room of the world grid (KitFace.of()); 21 world caves as instances (tools/world_caves_spec.py
  -> tools/place_by_hand/world_caves.json, Bottom of the Well a shaft); Cave 20680; overhangs 7407-7448/116024 open sky; the Catacombs take
  95209 and 95287; fall deathtraps (DEATHTRAP + bake/falls.py is_fall(), 32) undrawn: no kit, no shell hollow; wave rule under_rock.
- Left to others: houses (Special Objects): 6562, 12892, 103125, 113044, 96195, 101675, 79965, 110628, 107236 (hollow trunk), 20478.
- Open, mine when caves' turn comes: 119885/119888/119889 orphan caverns (no way in on the new map); Cobwebbed Tube 107061-2 drawn by its
  words (webs among trees); the 40 rooms whose words say a fall but carry no DEATHTRAP flag (list in the hand-over) if the user wants any;
  then steps 3-8 of the plan above.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
