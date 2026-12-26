---
id: "FEAT.754"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Orcish caves house kit"
verification: {"judgement": "an independent review of pictures from the baked world finds no square outline, flat panel or black slit at 116313 west, and an irregular rock edge at one cave to tunnel and one cave to normal room opening"}
topic_plan: "self"
fast_check: "tests/test_cave_supports.py, test_cave_throats.py, test_cave_wall_folds.py"
deep_check: "independent review of pictures from the baked world"
implementers: ["Orcish caves house kit", "a80945aa-f17b-526d-8a11-8388f20be118"]
stage: "in-progress"
branch: "feat/cave-openings-754-1226"
worktree: "mume3d-cave-supports"
stage_note: "see State 2026-12-26 10:05"
assignment: {"session": "a80945aa-f17b-526d-8a11-8388f20be118", "name": "Orcish caves house kit", "machine": "archalpha", "worktree": "mume3d-cave-supports", "branch": "feat/cave-openings-754-1226", "started": "2026-12-26T09:03:20Z"}
---

# FEAT.754 — Cave openings and transitions look natural: no square holes, cave to tunnel and cave to room
## Goal and scope

Request: the user, 2026-12-24, on the off-screen picture 116313-side-west.png (Dreadful Cave, west side): "the opening is square, which is not very natural in the caves / mountains. We could in general improve such openings and transitions from cave to tunnel or from cave to even normal room".
Outcome: a way out of a cave is not a rectangular hole cut in a flat wall panel. Its edge is rock, and the change from cave to tunnel and from cave to a built room reads as one surface meeting another. The door leaf's fit is FIX.1239 and is not part of this ticket.
Depends on: FEAT.212 (the cave shell; its mouths become openings in it).
Constraints: ADR 0212 (one fact, one writer): the opening's outline has one owner.

Fact and owner: to look up (`tools/facts.py who`) at pickup.

## Acceptance

- 116313 west: no square outline; no flat panel around the opening.
- Cave to tunnel and cave to normal room openings: an irregular rock edge on the cave side, shown in one picture of each kind.

## Handoff / resume

Next action: refine at pickup (which openings, how many in the map).

## The user's words 2026-12-25

Important, align with house kit sessions. I placed some tickets about square entrances and exits of the caves. And sometimes round stones or doors covering them. Has anyone started the work to fix this? I for example am ok with adding some sort of mine equipment holding the square exit. THis will make it look more natural. Found the same night (session Fixes): nobody works on the square outline. The timbered opening is already a piece of the game (assets: Way_Mine_Timber_Opening, src/runtime/rooms/way_openings.gd way_timber) but only ways up and down that climb through a wall in a mine take it, never a level exit; trw_timber_supports is a second shoring model. The words above allow a timber frame at a square opening and so revise ADR 0083 (no placed frame or archway object in caves) for that case; the ADR is to be written with the work. Open, asked of the user: timbers in every cave, or only where people dug, with a rough rock edge in natural caves. Neighbours: FIX.1239 (leaf fits its opening, refix branch), FIX.1676 (cave joins, two branches not landed), FIX.1351 (rolling stone clear of its gap, landed 2026-12-22; its mossy look open), FEAT.776 package 2 (mines).

## Note 2026-12-25

Taken by the orc caves session (FEAT.776) for all caves, built with the mines package after FIX.1676 lands; nothing started. Proposal: the cave shell cuts a rough rock edge everywhere (one owner, ADR 0212), timber posts and a cap beam are dressing on top where the user wants them. Hidden ways get neither until known. Waits for the user's answers: where timber goes (asked by Fixes), and whether this goes before the 24 December order.

## Agreed between the sessions 2026-12-25

Orcish caves house kit takes this ticket for all caves, with its mines package. Order: House kit lands FIX.1676 game part (3d4ab77200) with land/housekit-next-1225 first; then the taker also takes over the parked rock part fix/cave-joins-1676-1224 @ cf323d7555 (notes: cave-joins-1676.md in <storage>/topics/feat-633/review-43/claude-1221) and FIX.1679 (rock over the whole archway, 34459 S and 34457 N). No code before that. Correction to the note above: the outline is not untouched. FIX.1676 already turns square holes at joins between a built room and a cave into a broken rock face with a ragged opening; the openings between caves and to the outside are not begun. The user on FIX.1676, 2026-12-24: "The connections to the caves in general look squarish. Possibly we need to review the exits again." Quoted by House kit from the user: "square opening with a roundish door", "Never put a single archway anywhere. Never". Limits for the build: hidden ways show no timber, frame or rough edge until found, and a stone over one looks like the rock beside it (34457 north and 34459 south stay a closed wall); a timbered opening is posts and a cap beam, never an archway or a wall panel (ADR 0095); one owner of the outline (ADR 0212): the shell cuts the rough edge, timber is added where chosen; the leaf fit stays FIX.1239. The user requests found that belong here: MAPEDIT.980 (Gully: "entrance is just black square. the opening north is too big"), MAPEDIT.1395 (Under the Bridge: "a bit square on the edges, but looks ok"), MAPEDIT.1405 (Sinister-looking Cave: doors do not cover the openings), MAPEDIT.1132 and MAPEDIT.1133 (Ravaged Mirkwood: the round stone, FIX.1351), and the four requests of FIX.1239 (8567, 116313, 117114, 11995). Priority P1. The user has not answered yet where the timber goes.

## Note 2026-12-25

User 2026-12-25 to the orc caves session: 'Openings - do it'. Built now on a branch stacked on fix/cave-joins-1676-1224, landing after House kit's game part. Timber: decided by this session until the user answers otherwise: rough rock edge everywhere, posts and a cap beam only where people dug (mines).

## User decision 2026-12-25 (mine supports)

User (2026-12-25): "I don't know about supports. Probably for now everywhere, later replaced by local versions. Align with the House kit sessions (orcish caves one esp)"

## State 2026-12-26 10:05

Rock over the passages: feat/cave-openings-754-1226 @ aba42ca7f1, on a branch, not landed and not in the 26 December bake. The independent review holds it: 10 of 967 brows are dropped without a report in bake/cave_shell/brows.py laid() and the hanging sheet of rock stays there (9315 to 9297, 109715 to 109714, 12033 to 17895 and others). To be fixed by cause. FIX.1769 and FIX.1796 are with Laptop Bugfixing; they share heights() and blended() in mesh.py.

## State 2026-12-26 12:35

feat/cave-openings-754-1226 @ 7709c07302, pushed, not landed: the review's findings are cured (all ten missing brows laid; causes: two brows of one room crossing at its corner, and a second hollow beside a kept way; the two hidden Dol Guldur ways have no arch) and FIX.1769 (6db5f383fb) is merged in. Census of all 598 frames against 6db5f383fb alone: holes 0 and 0, folds 10 and 10 (the-troll-warrens +1, cavernous-roots -1), gaps 19 and 19, no crash. 307 cave tests ran, no failure. To do: a short second review of the cure, the landing gate, pictures from the baked world.

## Second review 2026-12-26

HOLD on 7709c07302: today's map builds (969 of 969 mouths), but an ordinary ceiling edit of 13182, 17984, 112195 or 112059 leaves a mouth without its wall and stops the cave bake. Causes: outline.py slit() leaves out a grid point at the brow's start; a kept way beside a mouth leaves a thin sliver of rock no brow can end on. Being cured on the same branch, proved by a sweep over ceilings and positions.

## Openings hold after any edit (12-26)

feat/cave-openings-754-1226 @ 04e232eb0e: full census of 598 cave frames: holes 0, folds 9 (before 10), gaps 19 (19), 992 mouths with a brow (985), no error; 306 cave tests pass. Independent review running; then the landing gate and hand-over to Bake maintenance.

## Review findings fixed (2026-12-26)

feat/cave-openings-754-1226 @ acc4b208b3, pushed. The entry rule and the ring restriction are gone (no plan needs them); a bare mouth lies at the narrowest line between the room's hollow and the crossing, so 30 of 75 mouths without a brow get one. Sweep of 598 frames at 6 ceilings: 0 stops, no mouth lost its brow; on the map after nb1226 19,782 brows against 19,192. 22 cave test files pass. Open: census on the new map, pictures of the new brows.
