---
id: "MAPEDIT.88"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.88"
owner: "unassigned"
closed: "2026-11-15"
---

# MAPEDIT.88 — At a Roasting Pit (98326): two rooms in place and a timber outlook, not a tower instance

## Goal and scope

The user, 2026-10-22, after checking the place in MUME: "98326 should not be an instance in the first place. its a two
roomer perfectly fitting in it's place on the map with one more room up from the second one"; "98326 and 98338 are
located north south from each other, connected by up & down"; "And then there is a timber outpost in the 98338".

The rooms (MMapper export adra-2026-09-20, the Lorien Surroundings):
- 98326 At a Roasting Pit (FIELD, 460,-153,0): the pit, wooden stairs down its sand slope. Exits S 98321, E 98327,
  W 98325, up 98338.
- 98338 Outlook in the Plains (FIELD, 460,-152,0), north of the pit: "This crude outlook built of logs and long planks
  ... only about a dozen feet high ... the ladder leading up". Exits N 98337, E 98330, W 98357, down 98326, up 98356.
- 98356 Up in the Outlook Post (INDOORS, LIT, loadflag TOWER; MMapper 460,-153,1, over the pit's cell): the open timber
  platform, "There is no ceiling". Exit down 98338.

Today the tower rule (S-5) folds the three into `space:at-a-roasting-pit`, a tower instance in the pit's cell with a
stone tower model; its six field exits around become "ways in" (FEAT.83 step 8 drew a white tower icon on each).

Change, by hand (no new rule):
- `data/overlays/layout_hand.json` spaces: `space:at-a-roasting-pit` `{"state": "rejected", "origin": "hand",
  "family": "tower", "evidence": the user's words}`. 98326 and 98338 then stand in their own cells in the world.
- 98356 drawn up from 98338 (the platform of the outlook in 98338's cell, not over the pit): a hand position.
- A timber outlook (logs and long planks, about a dozen feet, a ladder, no roof) standing in 98338. No model fits in
  data/things (stone-watchtower, stonewatch-tower, overgrown-watchtower are stone; timber-gatehouse is a gate): it goes
  on the generation list (data/things, Tripo for props) with that description; the user approves list and price.
- The pit's way up to 98338 is its wooden stairs (one stair per vertical way, in the lower room).

## Acceptance

- No space holds 98326, 98338 or 98356; the six field ways are ordinary exits (no Portal, no icon).
- 98326 and 98338 in their MMapper cells, 98356 above 98338.
- The pit room reads as a pit with stairs up north; 98338 shows the timber outlook (or a stand-in until its model).

## Validation

quick_gate with the layout and space tests; space_dump and room_fingerprint against the base differ only here.

## Decisions and evidence

- The rule's own note: "its ends in the parent are scattered over 3x4 cells (6 rooms): a hand may choose the anchor".
- Ways into odd places vary case by case (the user, 2026-10-22); a generic icon per way does not fit this one.

## Handoff / resume

Updated: 2026-10-22 (CEST)
Commit: branch mapedit/88-roasting-pit (ad935bf06), landed with its CHANGELOG
Implemented: `tools/place_by_hand/mapedit88_roasting_pit.json` applied: `space:at-a-roasting-pit` rejected by hand,
98356 (mume:12630875) at [460, -152, 1] (was [460, -153, 1]). `building:timber-outlook` briefed in data/things (Tripo P1
50 credits, or Meshy about 30): not generated.
Validation: on the desktop against main 28d3e38b3: space_dump --all 5 differences, all this place (the space and its
Portals gone; 98326 in the world at (460,-153,0), 98338 at (460,-152,0), 98356 at (460,-152,1)); room_fingerprint
--around=98326,98338: 2 of 2909 differ (98326, 98338: their open sides lose the hedge); quick_gate 7 layout and space
tests, 9 of 9; place_by_hand check: 98326 up / 98338 down "do not meet" (side by side, as the user said; one stair in
the pit), 98325 down to A Hidden Cache as before.
Next action: the user's look in the game.
Blockers / unverified: how the world draws 98356 a storey up over a field room, and the outlook in 98338, not seen in
the game. The timber outlook (2026-10-23, the user's yes, 21 credits: Meshy nano-banana-2 + meshy-t2.5), accepted on
Blender stills: kit mapedits-generated item 3, kind `timber_outlook`, 98338's hand list at (0, -3.5); store 7fed9b32;
props_golden accepted (98338 gained hand:timber_outlook), props tests 4 of 4. The room's words also earn a `ladder`
prop (words:ladder) beside the model's own ladder: not taken out, unseen.
Proposed TODO / changelog text: At a Roasting Pit drawn in place, the outlook post up from 98338, no tower instance.
