---
id: "FIX.1192"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9983a0f6f3 2026-12-16"
requests: ["0a3dde6a9191faf8795b86227f746bd3", "bfdc2930e7edfabb8474c03c6917fbfb", "MAPEDIT.1385", "MAPEDIT.1391", "MAPEDIT.1409", "MAPEDIT.1410", "MAPEDIT.1429", "MAPEDIT.1401", "MAPEDIT.1392", "MAPEDIT.1456"]
verification: {"visual": "The covered rooms show the way the words name (opening, ladder, stair or hatch) in the floor at the arrow, never a plain slab or an arrow alone"}
topic_plan: "self"
fast_check: "tests/test_way_pieces.py"
deep_check: "quick_gate --landing and pictures of 104838, 6859, 117087"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1192 — A way up or down is never a plain slab, block or plank: a hole with its opening, a ladder, a stair or a hatch lying on the room's ground, one arrow per way
## Goal and scope

Request: The user, 2026-12-16: "Another important tickets were the exits: exits down and doors". Reports since 2026-12-08 (verbatim):
"huge slab is back. to the north" (MAPEDIT.1385, 3029), "sqaure slab instead or \"rootdoor\"" (MAPEDIT.1391, 6859),
"this concrete squarew block as exit down is strange here. ladder would be better" (MAPEDIT.1409), "wtf is this quare block again?"
(MAPEDIT.1410, 106590), "what is this block to the west before curtain?" (MAPEDIT.1429), "The lids do not quite float, but the solution
seems to be a strange square plank" (FIX.1087 verdict 12-16), foliage covering the exit down (FIX.1092 verdict 12-16), "why is there
double arrow?" (MAPEDIT.1401), crossing arrows (MAPEDIT.1392), "The exits down in miniatures often do that" (MAPEDIT.1456, 102652).
Outcome: Every way up or down is drawn as the thing its room's words name (hole with a dark opening, hatch, ladder, rope, stair), standing on
the room's ground; never a plain slab, block or plank over the opening; one arrow per way. FIX.795 (done 2026-12-10) did not hold: the
slab keeps coming back on seven rooms in nine days.
Depends on: FEAT.272 (ways drawn from words); FIX.795 (done, did not hold); FIX.380 (miniature down exits, MAPEDIT.1456).
Constraints: ADR 0212 (one fact, one writer); tests guard the rule over any map.

Fact and owner: to look up (tools/facts.py who) when work starts; a new row if none.

## Acceptance

- No way up or down is drawn as a solid slab, block or plank over its opening; a release-world census of way pieces by kind fails on any "slab".
- A hatch or cover lies on the land under its whole footprint, not at its edge.
- One arrow per way: no doubled or crossing arrows.
- The user's rooms (3029, 6859, 106590, 102652 and the rest in the covers table) show the named way.

## Validation

The census named in the acceptance as a rule test; pictures of the covered rooms after the bake.

Named checks: tests/test_way_pieces.py asserts that no way up or down is drawn as a solid slab, block or plank over its opening, and that each way has one arrow.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from a ticket analysis (<storage>/ticket-analysis-1216/clusters.md, its class table names every covered ticket with the user's words). Duplicate check: task_index.py find on about 20 phrasings, hits only the covered tickets.

## Refinement 2026-12-16 (fix/1192-way-not-slab-1216)

Room by room in <storage>/ticket-analysis-1216/way-1192.md. Four of the seven "slab/block" rooms (3029 north, 6859 east
"rootdoor", 106590 east "stickywebs", 5617 west "curtain") are HIDDEN SIDE doors, not ways up or down: WayObject's cover of an
unfound secret is a kit wall piece chosen from the kit edge's wear (bake/edges/way_sides.py cover_of()), stretched over the
window, not the face's own wall (a drystone course, a cave shell's rock): it reads as a slab, one per secret face. FIX.794's drawer
(its branch fix/794-open-leaf-1216 edits the same leaf fallback): a new ticket. 110713 (pier): the bake freed the said ladder to
stairs through the deck ("no support"), its throat a dark box under the pier (ADR 0228 asks a ladder beside the deck): a bake
ticket. 102652: the miniature itself, FIX.380. Double arrow (104838): the WayMouth floor arrow, deleted 2026-12-09; the exit
lines' arrowhead on a vertical stub remains, a design call of that feature.

Way up/down slab drawer found and removed here: RoomExits.cover_until_found(), a plain box over an unfound secret way down, which
ADR 0327 (the user, 2026-12-08: "I'd go for not showing anything") had ordered removed.

## Covers (added 2026-12-17)

| Request | Room | Words (verbatim) | Picture |
|---|---|---|---|
| 0a3dde6a9191faf8795b86227f746bd3 (2026-12-16 22:05, the user's install) | 117087 Tranquil Grassy Park | "Well, fuck. There we go, slab again. This needs a ROOT CAUSE solution" | <keep>/finds/request-pictures/0a3dde6a9191faf8795b86227f746bd3.webp (an upright brown board standing free beside a cottage, on no wall) |

The picture is from before FIX.794's leaf drawer landed (35d10b9c55, 2026-12-16 23:19); the upright plain board matches WayObject's plain-block fallback (FIX.1199's cause). Check 117087's ways with the next slice.

## Covers (added 2026-12-17, second intake)

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| bfdc2930e7edfabb8474c03c6917fbfb (2026-12-17 21:04, the user's install) | 5615 On a Landing | "Also the way down is a plain of some greenish grayish colour. Make it dark, inviting, as entrance with deep shades of the dark" | <keep>/finds/request-pictures/bfdc2930e7edfabb8474c03c6917fbfb.webp | the way down a flat, lit, greenish-grey rectangle around the stair model in the floor, with no dark depth |

The opening of a way down reads as a dark depth (the "hole with a dark opening" of this ticket's outcome), not a lit flat plane.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: fix/1192-way-not-slab-1216 (see the branch head)
Implemented: ADR 0327: an unfound secret way down shows nothing (RoomExits.cover_until_found() and its slab deleted;
RoomExits.hang_when_found() hangs the lid once found); facts way.lid forbids the old path; tests/way_markers_smoke.gd (fast: one
arrow per way up or down, Discovery on and off; nothing at an unfound secret way down's spot; found, its lid at once, lying on the
ground under its whole footprint); door_ways_down_smoke follows the ADR. Game only: no bake needed.
Validation: quick_gate PASSED in 68 s (3 of 3 tests, python 6 modules); by name: way_markers_smoke ok (28 checks; red on main: the WayCover slab), door_ways_down_smoke ok (30 checks, map tier). Probe of the user rooms on today's bake: <storage>/ticket-analysis-1216/way-1192.md.
Next action: new tickets for (1) a secret side's cover cut from its face's own wall, no plain block (FIX.794's drawer, bake
cover_of() + WayObject.cover_node()/leaf_node()), (2) a pier's way down a ladder beside the deck, not stairs through it (bake,
WayRules.lean(), ADR 0228). Acceptance items 1 (census over the release world), 2 (hatches on uneven land: FIX.1092) and 4 (the
user's rooms) are not all covered here.
Blockers / unverified: pictures of the user's rooms (none taken: workers do not capture).

## Capture

Capture rooms: 3029, 6859, 106590, 102652
Look from the north at the way down or up, and from the west.

## Reconciled 2026-12-18 (Stabilize)

Verification, not complete. Landed on origin/main 0d0c5365d3: an unfound secret way down shows nothing (ADR 0327; 8ef1ceedc7 .. 9983a0f6f3),
inside the release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53); the covers' and the pier's halves are FIX.1199 and FIX.1200, both landed. `Refs:` only, so no `landed:`: capture by id.
No independent review on file. Look at: 117087 (no upright board beside the cottage), 104838 (one arrow on the way down), 102652.
Not done here: the release-world census test of acceptance line 1 (tests/test_way_pieces.py does not exist), the hatches on uneven land
(FIX.1092), and 5615's way down as a dark opening (second intake): a picture of 5615 will show it still lit.
Capture rooms: 117087, 104838, 102652, 5615

## Audit 2026-12-20

Recorded verified ancestor `9983a0f6f3` (`8ef1ceedc7..9983a0f6f3`, on `origin/main` in `bake1218b`) and staged `shots` for picture verification.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-16. Handed over at f49e822969; the message names no separate SHA for the review. That is older than what landed: the landed commit 9983a0f6f3 was made on top of it. Verdict: LAND. Original: status board, message 9b576f8a4c46, from mume-bf.

## Request link 2026-12-22

two requests the intake held for this ticket, and the eight reports its request quotes; its acceptance asks that these rooms show the named way (requests 0a3dde6a9191faf8795b86227f746bd3, bfdc2930e7edfabb8474c03c6917fbfb, MAPEDIT.1385, MAPEDIT.1391, MAPEDIT.1409, MAPEDIT.1410, MAPEDIT.1429, MAPEDIT.1401, MAPEDIT.1392, MAPEDIT.1456)

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 8ef1ceedc7..9983a0f6f3; check: door_ways_down_smoke, way_markers_smoke why: record: 5615's way down "will show it still lit" instead of a dark opening, and the census test of acceptance line 1 (tests/test_way_pieces.py) does not exist; hatches on uneven land were left to FIX.1092. Request stores cameras too. not checked: the ten linked requests one by one.

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the ways are still not drawn as a hole with its dark opening, ladder, stair or hatch lying on the room's ground. A plain tan square slab/block still stands at the back of the spider cave in room 106590 (106590-player.png), the same square block reported at MAPEDIT.1410; room 5615's way floor is a lit green square under a black shape with only an up arrow, not a hole with a dark opening, and no down arrow/hatch is shown (5615-player/up/down); room 104838's way down is only a down arrow over bare cave rock, with no hatch, hole, stair or ladder (104838-player/down); room 117087's pictures show no way object at all (no hole, ladder, stair or hatch), only a tiny arrow on the plain inner floor in 117087-overview. Only 102652 (wooden ladder lying on the floor, one up arrow) and 110713 (ladder beside the pier, one down arrow) show the asked form. Several cave/pub views (104838-up/overview, 6859-player/player2, 5617-player) are too dark to judge.

Look at: 106590 spider cave, the plain tan square slab/block (106590-player.png); 5615 way floor, lit green square instead of a dark opening (5615-player/up/down); 104838 cave floor at the down arrow, no hatch/hole (104838-player/down); 117087 way, missing hole/ladder/stair/hatch (117087-overview, 117087-player/down)

Pictures:
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/117087-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/5615-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/3029-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/6859-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/110713-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/106590-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/5617-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/104838-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/6859-player2.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/102652-player.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/117087-up.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/117087-down.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/117087-overview.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/104838-up.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/104838-down.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/104838-overview.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/102652-up.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/102652-down.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/102652-overview.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/5615-up.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/5615-down.png
- <storage>/verify-queue/deepseek-1224/b05/FIX.1192/5615-overview.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked again by the verification session on the pictures of main 8cbc59f499 (the user, 2026-12-24: "Double check yourself the failures and send them back with explanation, for re-fixing"). Where this differs from the Verification section above, this holds. Right now: 102652 (wooden stair), 5615 (a spiral stair, drawn almost black: not a fault of this ticket's kind, though it reads badly). The tan slab in 106590 is the found side door, FIX.1199, not a way up or down. Still wrong: 104838 and 6859 show only the down arrow over the floor, no hole, hatch, ladder or stair; 117087 shows no way object. These are arrow-only ends, the same class as FIX.1233: fix both as one.

## Note 2026-12-24

Re-fix pass 2026-12-24 (fix/1192-refix-1224, no code change; no Godot, tests, gate, bake or pictures run). Read from data: 104838, 6859 and 60219 have the shell's floor cut, lining and dark lid at the record's spot, 1.25 units east of the arrow. 6859: the likely cause is the frame land of space:the-troll-warrens lying over the cut; 3412b878cd (FIX.859) cuts it and is on main but not in the verified 8cbc59f499. Needs a new picture: a dark hole with rope or stair east of the arrow. 104838: NOT explained; space:narrow-tunnel-3 has no frame land, so FIX.859 does not cover it, and the storey -1 ceiling under the spot faces down (culled from above by its data). Needs a picture or a live probe on current main of what surface covers the hole. 117087: ways.json.gz has no up or down way for it (as a source or a far end), so no way object is drawn; its earlier board picture looks like FIX.1199's class. Route was set at pickup to let pickup run; check its verification line.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 104838/6859 not re-pictured since FIX.1233 landed.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
