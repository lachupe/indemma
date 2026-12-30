---
id: "FIX.2333"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"measurement": "place_walls_census --stretches reports 0 double positions, or each one left is named with its reason"}
topic_plan: "self"
fast_check: "tests.test_side_stretches"
deep_check: "place_walls_census --stretches and --miniatures on the baked world, pictures of the rooms"
requests: ["MAPEDIT.1319"]
track: "House kit track"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "fix/2333-last-doubles-1229"
worktree: "mume3d-last-mapedits-1229"
stage_note: "Measured on the world of wide1229b (main 39ef2040aa): 26 doubled positions in 11 pairs of sides, 7 overlapping miniature sides. 14411's north and east walls are laid twice in the world's own frame: once by the land pass and once by a second layer whose list of sides also holds 14411's south and west."
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "fix/2333-last-doubles-1229", "started": "2026-12-29T23:03:42Z"}
---

# FIX.2333 — The last doubled walls after FIX.793: six places and the Hobbiton overlap
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `place_walls_census --stretches` on the baked world reports no `double` position, or this ticket names each one left with its reason.
- `place_walls_census --miniatures` reports no `overlap_sides` at `space:road-to-the-hill`.
- Pictures of 14411, 109553, 103262, 102808, 60224, 2428 and 2463 show one wall on each closed side.
- No wall that closes a side today is lost: `side_closers_census` reports no more unclosed sides than before.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Scope 2026-12-29

What is left of FIX.793, closed by the user on 2026-12-29. Measured on nb12: 17 doubled positions in 6 places: 14411 north and east (each key with itself), 109553|109559, 103262|8615, 102808|102844, 60224|60230; and 4 overlapping miniature sides at space:road-to-the-hill (2427, 2428, 2432, 2463; MAPEDIT.1319). First measure again after the bake of 2026-12-29: integration/house-kit-bake-1229a changes walls at all of them but 14411 and 2432. Branch from main after that bake. Look also at the acceptance rooms of FIX.793 not checked at its closing: 109774, 6169, 116335, 13420, 13143, 13404 west, 13235 north, 5047, 5048. Gaps, not doubles, unsorted: side_closers_census lists 74 closed sides with no closer in 53 rooms.

## Bake's answer 2026-12-29

From the session Bake, read on a newer world (2026-12-29 15:49, a package on it); not checked by me yet. 17 positions again, now 8 pairs of places. (1) 14411 north and east, 8 positions: Tharbad city walls 6.0 and 10.3 high on the same line; the key stands twice in the file's edge table (6549/6550 and 37029/37030). Bake infers that two passes lay it and that check T10 (side_pieces.verify()) works inside one pass; not traced in code. (2) 9 positions are two keys on parallel lines 1 to 2 units apart, while slot_doubles counts only up to 0.5 (SLOT_ACROSS): 109553|109559 (3), 103262|8615 (2), 102808|102844, 60224|60230, 5622|5704, 111213|15288 (1 each). Pictures decide whether they look doubled. No list accepts any of them on purpose. (3) The --stretches census runs in no bake step or gate; once at 0 it can become a release check. (4) Look also at 2463 (bare remainders, failed twice) and 13420. (5) Left of FIX.793's S5, about look and not doubles: one resolver for earth and timber surfaces and WayMaterial.

## Pictures before the bake 2026-12-29

Main 146bda4fbd, before the bake. 2463: still loose lengths of grey battlemented wall standing alone in the grass on the east and south, the fault that failed twice under FIX.793; House kit's branch changes two edges there, so look again after the bake. 14411: the two walls on one line do not read as doubled in this view from above. 109553: no doubled wall to be seen from above. 118095 good. /home/aza/mume/storage/rented/results/main-1229-154820-2349092 (h2463, h2463e, h2463s, h2428, h2432, d14411, d109553)

## Note 2026-12-30

Pictures of main 39ef2040aa. 14411 north and east: from inside one clean wall is seen, the second copy stands in the same line. 2463: grey battlemented wall lengths still stand loose on the grass east and south, with gaps between them. One wall each: 6169, 13404, 13235, 5047, 5048. 109774, 116335, 13420 and 13143 show no doubled wall in these views.

## Note 2026-12-30

Independent review of 25fcbbefb4: the ring fix (14411) and the overlap census may land, split onto fix/2333-ring-census-1230 @ 993233ac23, landing gate running. The rule for a wall's end pieces is held: laid in memory it gives 4 new T10 failures in Moria (37922/37923, 34353/34354), which would stop a bake. It is being reworked on fix/2333-end-modules-1230. Known red, also on plain main: ring_inner 4 > 0 at 18807. The two real corner overlaps are MAPEDIT.1774. Pictures wanted after the bake: 14411 north and east (the upper and lower wall share one plane between 14.4 and about 15.6, so look for flicker).

## Note 2026-12-30

Part 1 handed over: fix/2333-ring-census-1230 @ aa21a56f74, landing gate passed, needs a bake. The ticket stays open for the rule on wall end pieces.

## Note 2026-12-30

The user decided, 2026-12-30, on "may the loose grey walls by 2463 become a fence?": "yes". A street room's stone-closed way with no house behind takes the area's stated town edge, a fence here; it changes 2463 south, 2423 west, 3176 east and 17242 north.

## Note 2026-12-30

ring_inner 4 (18807) in package wide1230: counter fault, not the world. The battlement's words give ten feet of spikes, so parapet() lays the stakes model; the census took it for a town ring. Fix on fix/2333-ring-counter-1230 @ e9981fe5ab, sent to the bake session.

## Note 2026-12-30

Ring counter: review said FIX FIRST (file mode, conditions untested, words read from either face). All fixed on fix/2333-ring-counter-1230 @ e9485857f3; each condition fails a test when broken; ring_inner 0 on wide1230. Gate waits for the new packs on the rented machine.

## Note 2026-12-30

Part 1 looked at on main b144201cd4 (bake wide1230): 14411 north and east at eye level show one clean wall face each, no patches of two walls. Still pictures cannot show flicker in motion. The ring counter fix is on main too. Open: part 2 (fix/2333-end-modules-1230) and the Hobbiton fence.

## Note 2026-12-30

Part 2 (wall ends stand on their own room's floor) and the Hobbiton fence are worked on together now, on fix/2333-end-modules-1230, merged with main 2b2c9f721a. Goes to the bake after a whole-world lay, a second review and the gate.

## Note 2026-12-30

Handed over for the next bake: fix/2333-end-modules-1230 @ ea3d8d6fd5. Open land changes on four sides only: 2463 north and south, 2423 west (Hobbiton), 17242 north (Dwaling); 2463 north ends as thicket and tufts, no fence pieces. Home doors 2840 south and 3176 east keep their wall. After the bake: pictures of these, rivendell-2 8058 west, Bree 120174 west, Moria 37371/37397/37375, Lorien 22047/22046, and the stretches census at 0 doubles.

## Note 2026-12-30

The user, 2026-12-30: "Land everything, orga decides when it goes in, i will take a look later". The coordinator sets the time; the ticket stays open for the user's look.
