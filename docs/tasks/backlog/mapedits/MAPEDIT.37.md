---
id: "MAPEDIT.37"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.37"
owner: "unassigned"
closed: "2026-10-25"
---

# MAPEDIT.37 — Grey Havens: Rocky Crag (1619) open onto the Fishing Pier; a wall to the east

## Request

Request: the user, 2026-10-15, in-game screenshot standing in Rocky Crag: "there should be a wall to the east".
Rooms / stable keys: Rocky Crag (MMapper #1619, mume:10086676, grid (44,-81), Grey Havens' frame
patch:mume:10231973), its only exit south to Sandy Lane (1620); east of it Fishing Pier (#1618, mume:14514991, (45,-81)),
no exit between them.
Expected result: Rocky Crag's east side closed by its wall in the Havens' town kit (the pale elven wall of its other
closed sides); the pier keeps its own open edge.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met in code (MapWindow.update_owners(): the town room's wall is the copy shown against a bridge/deck); waterfront_smoke checks it
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: not needed (no overlay change)
Visual acceptance: not inspected; the user in the game (Rocky Crag 1619, looking east)
Branch / SHA / dirty paths: <shared handoff link or record>
State: needs-verification; next: the user's eye in Rocky Crag. Numbering: filed as MAPEDIT.33 on the branch, renumbered at landing (33 is Rivendell on main).

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Round 2026-10-25 (mapedit/37-rocky-crag): the crag is not walled in

The user, 2026-10-25, in Rocky Crag 1619: "This exact room 1619 is not walled in. Its some crag in the city, an exception
to the walls rule, i guess." (Its words: "The sandy shore ends here at the beginning of a small cliff. The cliff is not high
but it is steep enough that you have no chance of climbing it. The rocky surface is smooth but bumpy ... The rock face is
covered with bright green moss. Many strong waves crash against the rocks ... crabs".) Before: its closed sides (north,
west, and east toward Fishing Pier 1618) stood as the Havens' elven town wall, because its terrain is CITY
(MapPresentation.local_boundary(): every closed side of a CITY room is "stone", the town's wall kit).

Rule (MapPresentation.natural_city()): a CITY room whose name names the land (crag, cliff, rocky, rocks, shore, beach,
strand, cove, grotto, cave, outcrop, headland), whose words name natural ground (cliff, crag, rock face, rocks, shore,
beach, sand, waves, surf, tide, cove, cave, moss, bank, pond) and nothing built (walls, gates, buildings, houses, homes,
streets, lanes, paved, cobbles, masonry, built, towers, halls, quays, piers, docks, stairs, steps): its closed sides are
the land's rock ("rock": the natural boundary, a low rock face and its stones), bordered as rock country
(RoomBorders.border_place(): a lip at a drop, rocks), no street houses or props (RoomTown). Walls stay where the words name
them. On the shipped map it changes three rooms: Rocky Crag 1619 and Small Cove 1714 (the Grey Havens), Small Pond under
the Cliff 3852 (Fornost); no street flips (Bluff Street, Path to the Headland, Small Beach 1770 "homes ... built by elves",
Rocky Shoreline 1617 "wall", Ruined Park under the High Cliff 3851 keep their walls; waterfront_smoke holds the list).

The east side toward the pier (2026-10-15: "there should be a wall to the east") stays closed, now as the crag's own rock
face from either room (MapPresentation.boundary(): a natural town room against a waterfront's deck), still the copy shown
(MapWindow.update_owners()). Chosen over a wall: the user calls the room a crag, "not walled in", and its words name the
cliff and the rock face; a rock face beside the pier's planks reads as the shore the pier stands off, a wall would put
back the town's masonry the user asked away.

Captures (off-screen, Forward+): /home/aza/mume/storage/tmp/city-crag-1619/before/ and after/ (crag-eyes-west, -north,
-east, crag-orbit). Checks: tests/waterfront_smoke.gd (107 checks). Visual acceptance: the user's eye in Rocky Crag.
Undo: revert the branch's commit (MapPresentation.natural_city() and its three callers).

Round 2026-10-25 (2): the low steep face. The coordinator: the user's words are a low steep mossy cliff, not boulders on sand. MapPresentation.cave_masonry() gives a natural town room's closed sides (and the sides of the rooms across them) the rock kit's natural family: a steep wall of rock about a storey high with its pillars, as a cave's sides are, not the boulder bank of the "rock" border. Pictures: /home/aza/mume/storage/tmp/city-crag-1619/after2/ (crag-eyes-west: the rock face along the side; crag-orbit). The moss is not drawn (the kit's rock colour). waterfront_smoke: 110 checks. Undo: drop the natural_city() lines of cave_masonry().

The user, 2026-10-25, on the before/after captures (storage/tmp/city-crag-1619/after2): "Ok, this craig looke better, mark it done". Landed from mapedit/37-rocky-crag (66c351812).
