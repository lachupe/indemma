---
id: "FIX.1676"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Walls of 118667 and 118668 are drawn, 118675 has no slits, exits to caves are not square holes"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Smokes after f99b58ae30 (names not decided)"
deep_check: "Cave shell bake step and before/after pictures of 118667, 118668, 118675, 118683"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1676 — Ancient Broken Road: 118667's west wall and 118668's east wall are not drawn from inside; gaps between the wall pieces of 118675
## Goal and scope

Request: Seen in the pictures for MAPEDIT.1236, 2026-12-24 (storage/topics/feat-633/review-43/claude-1221/causeway-1236/today/). The user, 24 December: "The connections to the caves in general look squarish. Possibly we need to review the exits again."
Outcome: Walls and exits between built rooms and caves are drawn: 118667's west wall and 118668's east wall, the wall pieces of 118675 without gaps, and every join between a built room and a cave reviewed; the square holes become a broken rock face with a ragged opening and ground to the sill. Cause and cure are in the notes (shell_edge() in side_pieces.gd).
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From inside 118667 (west) and 118668 (east) the walls are drawn: one does not look into the neighbouring caves and the torches do not hang in the air.
- In 118675 no dark slits stand between the wall pieces; 118664 is not lit bright white.
- The door 118668 to 118683 and the other exits between built rooms and caves no longer show a square hole with a flat plank face or flat square rock slabs; before and after pictures.
- An exit whose way is unknown stands as a whole wall.

## Validation

Left per the notes: smokes (names not decided), before and after pictures, review, gate. The rock face and ragged opening need the cave shell step of a bake. Rooms: see the Capture rooms line.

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

## Origin, 2026-12-24

Seen in the pictures for MAPEDIT.1236 (storage/topics/feat-633/review-43/claude-1221/causeway-1236/today/): one looks out of 118667 and 118668 into the neighbouring caves, and the torches hang in the air. In 118675 dark slits stand between the wall pieces. 118664 beside them is lit very bright white. All of it is on main today, not from the causeway.

## Cause, read from code and baked data (24 Dec, not proven by a run)

Rooms 118667 west and 118668 east: nobody draws these two walls. src/runtime/rooms/side_pieces.gd:279-287 (shell_edge()) hands a side to the cave as soon as one of its two rooms belongs to the cave, so the room's own wall is not drawn. The cave closes a built room's side only where a way crosses it (bake/cave_shell/field.py:368, closing_rows()) or behind ruined kits (bake/cave_shell/rooms.py:675, closing_sides()). Not cured on feat/walkway-causeway-1236-1224. Related, same place: the baked cave floor stops 0.1 to 0.5 m short of the room's side at 118676, 118680 and 118664 (likely bake/cave_shell/field.py:996, not proven); that branch lays a strip of rock under it.

## The user's words, 24 December: exits between built rooms and caves

The user, 24 December, on the causeway sheet (storage/topics/feat-633/review-43/claude-1221/causeway-1236/sheet.png): > There is a square opening with a roundish door, there is a place where, when you look at both screenshots before and after on the right side you some strangely open area with lots of straight lines. Looks like tearing. > The connections to the caves in general look squarish. Possibly we need to review the exits again. Seen in the pictures (today/ and new/ alike): the door 118668 to 118683 is a round-topped leaf in a square hole filled with a flat dark plank face; east of 118667 and 118668 the side is open, one sees cut edges of the neighbouring cave, black strips and, from above, a flat green plate with straight edges; the rock beside the openings ends in flat square slabs. Scope is now: cure these here, and review every join between a built room and a cave.

## House kit, 2026-12-24: cause found, cure written

fix/cave-joins-1676-1224 @ f597c1a2bd, not run yet. One cause for missing walls and square holes: shell_edge() in side_pieces.gd gives a side to the cave shell as soon as one of its two rooms is a cave, so the baked wall and arched doorway are hidden (352 of 700 sides). Commit f99b58ae30 cures that without a bake; f597c1a2bd (broken rock face, ragged opening, ground to the sill) needs the cave shell step of a bake. An unknown hidden exit stands as whole wall. Left: smokes, before and after pictures, review, gate.

## Capture rooms (House kit, 2026-12-24)

Capture rooms: 118667, 118668, 118675, 118683

## Note 2026-12-25

Split 12-25. Game part alone: fix/cave-joins-game-1676-1224 @ 8ba25af797 (f99b58ae30 + bounds guard in rock_wall, current_holes() instead of private reach). Rented run: closed_bays, hidden_house_side, architecture, side_one_drawer all ok. Pictures before/after: storage/topics/feat-633/review-43/claude-1221/cave-joins-1676/sheet-game.png. Secret pair 34459:south and 34457:north seen from inside, unfound: doorway frame and boulder leaf still show (cave-kit rooms with their own rock cover, not a built-to-shell side); 1508:north camera did not face the wall, inconclusive. Rock part held: fix/cave-joins-1676-1224 @ cf323d7555 (needs shell bake step 7k). Open remainder from the first run: (1) 118683 door partly covered by rock lip pieces; likely the sill sheet climbing the rock beside the opening, clamped in cf323d7555 but not shown; (2) 77971 strip above the wall: jamb lintel strip stands over the kit wall top, cure: end the high strip at the wall top; (3) 118664 jagged chips: relief poking through kit walls, cured for closed sides in cf323d7555, open ways keep the broken face. tests.test_cave_joins: 2 of 6 fail on the rock part (opening narrows to its crown; framed doorway keeps plain cut): fixture hole 1.2 to 1.4 wide is narrower than the lip clear width; needs a decision, not a threshold change.

## The user on the hidden way at 34459 south, 25 December

Shown the picture of the carved frame with a narrow boulder in it (34459 south, 34457 north, the hidden way to Durin's Way 34444), the user: "May be this rock has to cover the whole archway". Taken as: while shut, the rock covers the opening and its frame edge to edge; opened, the archway shows; unseen, a plain whole wall.

## Why ways_in_sight and the extra cache key

Once the shell's rooms and the built rooms of a frame stand side by side, every way out of a frame lays a 16x16 open ground tile on its outside cell (way_tiles, MAPEDIT.1417). In a cave that tile stood under the shell and showed as the green plate outside 118664, so the tile may be laid only while the viewed room is the mouth's own room or straight behind it (ways_in_sight, mouth_in_sight). What is laid now depends on the current room, so the surround's cache key carries it (the ninth key part); otherwise a surround built from one room would be reused from another and show or hide the plate wrongly. It stays in this branch because the plate is the same join the wall cure opens (acceptance ticket-2) and no other code decides which outside cells a room sees.

## Open finding: rock door over the whole archway

Not done, needs the gate's real aperture. 34444:north|34459:south has leaf boulder sized 1.5 x 3.05 from the baked opening [1.5, 3.05] (side_pieces entrances, ways row leaf.size), while the carved frame of wallkits/dwarven/gate.glb (one mesh, 4.4 x 4.4) has its jambs at about +-1.4 (reveal about 2.8 wide) with a carved head above. hang_boulder_leaf (way_looks.gd) knows only that size; the frame's outer extent is in no row. The bake must write the aperture of each kit gate file so the leaf is sized to it and made of wide rocks. Light Python, hidden ways with a rock leaf in a kit_gate frame: boulder 133, heap 51, inlay 3; hidden rock leaf with no kit gate: boulder 27, portal 9, heap 14, portal heap 2, slab 60. Rock leaf not hidden in a kit_gate frame, left alone: boulder 25 (e.g. 100838:north|116313:south, 101933:east|101934:west, 109672:east|109673:west), heap 1 (95818:west), rockdoor 1 (15279:east|15280:west).

## Moved out

The rock over the whole archway is FIX.1679 (needs a bake).

## House kit check 2026-12-30

Fix 6ca0c4a878 is on main. In tonight's world 118667 west and 118668 east have whole walls and 118668 south a gate. The rock over the arch is its own ticket, FIX.1679, still open. Read from the baked data, no new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
