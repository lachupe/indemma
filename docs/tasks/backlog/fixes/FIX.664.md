---
id: "FIX.664"
kind: "fix"
status: "done"
priority: "P2"
area: "spaces/found"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.664 — found rule gives family house to natural shelters and graves
## Goal and scope

The found rule for small roofed places (S-7, `house`) gave family `house` to places that are no houses: natural shelters (a Rotting
Stump, Inside the Tree Trunk, a Mossy Den, Under the Wagon, a hornets' nest), barrows and tombs, tree houses. The family decides the
drawing (built floor, dressed steps, kit walls, the house census), so they were drawn as houses. Batch D job D5, decision 6 of the
batch D plan (decided by Fable, 2026-11-26); links FEAT.216 (miniatures seated, not fenced). ADR 0144.

Owned paths: tools/found_gd/rooms/found_family.gd (the one function), space_rules.gd (a find's family), found_layer.gd (the matcher),
space_rules_load.gd (adopted ids), tools/found_gd/steps/found_tool.gd (the find's `family_read`, never stored), tools/found_gd/edges/kit_face.gd
(a den's rooms take no kit face), rules_hash.gd (RULES_VERSION 12).

## Acceptance

- natural shelters (stump, trunk, hollow, den, lair, nest, burrow, inside a tree, under/below the wagon) -> `den`: drawn in place, natural
  floor, no kit walls, no house model;
- barrows, tombs, graves, crypts, cairns, burial mounds -> `cave`; tree houses, flets, branches, tree-tops -> `perch`; gardens, orchards,
  yards with no building -> `patch`; a building word in any of the place's names (hobbit-hole, barn, cabin, hut, cottage, cellar,
  bedroom, temple ...) keeps `house`;
- one function (FoundFamily.read()/refine()) with a test table; place ids unchanged (tests/found_family_smoke.gd);
- the found dry run changes family fields only.

## Validation

tests/found_family_smoke.gd (the table, refine, ids kept over two runs), rules_hash_smoke, found_ids_smoke, found_tool_smoke,
found_review_smoke; the found run on the branch against found.json (scratch copy); a preview of edges and sides with captures;
tools/quick_gate.sh.

## Decisions and evidence

- Decided by Fable, 2026-11-26 (batch D plan decision 6), the rule as above.
- Decided by Fable, 2026-11-26 (this worker, the nearest thing that keeps the intent): only the place's name and its own rooms' NAMES are
  read, never the room descriptions (they name what stands round a place: a house whose description mentions a stump outside); the
  place's name is tried first, a room's name only where it says nothing.
- Decided by Fable, 2026-11-26: only a `house` family is refined, also a stored one whose rule became `cave` but kept `house` with its id
  (five barrows and graves). Patches: the words found no garden without a building (every garden here has a bedroom, a palace or a barn
  in its names), so no `patch` change today; the rule and test stay for one. `patch` is already the displaced places' family
  (Settlements.PALISADE_RING_FAMILIES); a future garden patch takes their ring.
- Decided by Fable, 2026-11-26: `perch` keeps the up-a-tree handling the readings give its rooms (RoomFacts.stands_aloft()/canopy_of(),
  the frame's tree storey, readings_places' `over` layout for a perch). That handling does not take a room MMapper calls INDOORS (A Cosy
  Flet 111030 stood in stone kit walls with pillars on the field in the first preview), so a perch is in FoundFamily.NATURAL with the den:
  in place, no kit wall. This also takes the kit walls off the INDOORS rooms of the rule's own perches (about 7 spaces: kinds tower,
  house, cave).
- Consumers: KitFace.of() (bake edges and the client): a den's or a perch's room has no kit face on any side. PlaceFloor.BUILT_FAMILIES and
  RoomWays.BUILT_SPACES do not list `den`: natural floor, natural ways. docs/tasks/houses/census.py BUILDING_FAMILIES does not list it: no
  house model is offered. bake/side_miniature.py skips `cave` miniatures (the barrows now). Hand lines win as before (layout_hand:
  Inside the Tree Trunk keeps its Tree_Trunk_Giant_Chamber model, the hornets' nest its instance).
- rules_hash_smoke was red on main (space_rules.gd names Vocab): Vocab declared a value, its water terrains in rules_constants().
- Census (the test machine's SCRATCH, d5/families.tsv): 38 places change, house -> den 15, house -> perch 12,
  house -> cave 11, house -> patch 0.

## Handoff / resume

Updated: 2026-11-26 CET (batch D5, branch fix/batch-d)
Commit: see `git log --grep=FIX.664` on fix/batch-d
Implemented: FoundFamily (read/refine/natural; word lists found_family.* in data/vocab/room_words.json, keyed by RulesHash.RULE_WORDS),
refined families in the rules and the matcher, den and perch rooms without kit faces, RULES_VERSION 12, ADR 0144.
Validation: tests/found_family_smoke.gd, rules_hash_smoke, found_ids_smoke, found_tool_smoke, found_review_smoke, architecture_smoke,
word_lists_smoke pass. Found run on the branch against the committed found.json: ids exact 1159, overlap 67, new 40 (rejected finds,
as before); the diff has 38 entries, all `said`, every one changing `family` alone; after accept --all the 1226 spaces are the same ids
and only 38 `family` fields differ (bake-input's other changes, 71 own_ground/room_cells and 10 level offsets, come from the branch's
earlier D2-D4 commits: the same without this change). Preview (found refreshed locally and put back, edges and sides, rooms 787, 5479,
17835, 111030, 102597, 2248, 22317): T0, T1, T3, T7, T8, T9 failures 0. Pictures: Rotting Stump 787 and Under the Wagon 5479 lost their
dressed stone walls: a bare earth floor on the field (the stump post, the wagon); A Cosy Flet 111030 the same, its bed, bench and
trapdoor on a bare floor; Decaying Grave 17835 unchanged, a dark soil-walled pit (already cave rock); A Nice Garden 102597 and A Wooden
Barn 2248 stay houses, walled and paved as before. quick_gate plain PASSED (1 waits for the bake: test_props_layer_fresh).
Next action: the batch D landing runs the found step (run, accept --all: 38 family entries, bake-input), then the bake (edges, sides).
Blockers / unverified: a den's or perch's room still shows its square earth floor plate on the field (no stump or tree model of its own
unless a hand gave one); INDOORS perches are not drawn up a tree (the readings' up_a_tree does not take INDOORS rooms) — a follow-up,
not this ticket.
