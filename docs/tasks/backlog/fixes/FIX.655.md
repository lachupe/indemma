---
id: "FIX.655"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.655 — The Smugglers' Burrow's cave shell tears and stands open: Stream under an Overhang and Landing
## Goal and scope

The user, 2026-11-26: "Another cave tearing". In 110035 Stream under an Overhang (mume:16137126, WATER, the Old East Road), the way into space:smugglers-burrow (wave 2; north 110036 Landing CAVERN, south a vine veil door to 6326 Bend in the Stream outside), the camera sits in rock torn into long jagged strips with dark gaps and no hollow for the room.

Second case, the next room, the user 2026-11-26: "Another cave issue". 110036 Landing (CAVERN; words: a thin stream makes a small underground lake, a landing carved of dark wood with hand-worked walls and ceiling, docks for small boats, an iron-reinforced door east). Drawn: the wooden landing, the door east and Mannish walls, but the room stands open to the sky with no ceiling, broken rock lumps round it, a stone wall to the east side, and no lake or shore (Missing: lake, shore).

Find the cause by rule (the shell's owner rule for a WATER room whose words put it under a natural roof but whose name says "overhang", or the entrance room at the shell's edge) and fix it there.

## Acceptance

- Landing 110036 is underground: a ceiling, the small lake with its shore, the wooden landing at its edge, no sky.
- 110035 has a clean hollow: the stream bed, the earth and root roof its words give, the vine veil south; no torn strips.
- The rule holds map-wide: a census of shell rooms with torn or missing hollows reads 0.

## Validation

Pictures after the bake: 110035 and 110036 (play, eyes0).

## Decisions and evidence

User screenshot 2026-11-26 on main d7ecbc633. Map-edit requests in that room (no opening east, the room lower on the ground, a hill with a proper entrance south, the tower west as a fort instance) stay in the map-edit inbox.

2026-11-28 census (tools/cave_shell_census.py on main a57b46ef5's shipped cave_shell.bin, 602 frames, 3831 shell rooms, 33 s; bands
cave_shell_* in data/count_bands.json, report only): no_hollow 0, open_edge 389, in_built 61, way_uncut 485 rooms. 110035 lands in
open_edge (the vine veil's hidden-way patch meets the rock round its cut 0.6-0.8 units off at 6 wall ends, and one wall band end). 110036
lands in none: its roof is there now, and the dark flat "wings" in the 2026-11-27 pictures lie outside the shell's whole extent (the
burrow's shell spans x 355.3-359.6; the wings run west of it and follow the outline of the stream at 6326), so they are not the shell's
geometry: likely the outside stream's water drawn into the cave view (a follow-up for whoever owns that drawing). Ways into built rooms:
388 of 540 meet the shell's wall before the built room's side (the wall stands at the side, its foot leaning into the cave), e.g.
109768 -> 109770 Hewn Halls (MAPEDIT.1218); ways out: 162 of 467. Clean: space:well-in-the-cavern (26 rooms) lands in none.

## Handoff / resume

Sent to Cave for fix/shell-built-overlap (package s1125u) if it belongs there.

2026-11-26 (fix/batch-a): 110035's torn strips do not show with the branch's shell (FIX.654 merged): a clean hollow over the stream, a
ceiling, the vine veil south. 110036 Landing was a built room (a CAVERN wearing the burrow's Mannish kit, cause "cave") inside the shell:
from above an open box, from inside the shell of 110035 seen from outside its hollow. Rule (bake/cave_shell/rooms.py owner_of(), CAVE_WATER):
a cavern or tunnel whose words hold the cave's own standing water ("underground lake/pool/pond/mere") is the cave's hollow whatever
people's kit its place gives it; hand-worked walls make it rough. Map-wide it moves only 110036 today (Moria's underground streams
running through dwarven halls keep their halls). Picture: rock round the Landing and over it, the wooden landing running south onto the
water of 110035, the door east. The lake is 110035's water (the stream "flows in to create a small underground lake"); a separate lake
inside the Landing's own floor is not drawn (no mechanism lays water in a dry room: a follow-up if the user wants one).

2026-11-28 (fix/shell-way-openings, stage gate): the shell's wall stood across ways leaving it. Cause: a built room is rock last in the
field (`max(d, -rect)`), so the hollow of a way into it tapers to 0 exactly at the room's side and the outline, hence the wall band, runs
along that side straight across the way; the wall's lean and bumps then put its foot 0.1-0.4 into the cave (and bumps up to 0.6 into the
built room: in_built). A way out's flat end (STUB_PAST past the side) leaned over the way's last stretch the same way. Fix, one rule for
all ways (bake/cave_shell/field.py openings()/way_end(), mesh.py walls()): along a side a way crosses into a built room beside it the band
(low, high, rim) is left out, the room's own door and kit walls standing there; a way out's flat end stands upright; no wall point stands
inside a built room (off_built_push()). The census exempts the band's ends at an opening through the same openings(). Rule test:
tests/test_cave_shell.py test_no_wall_stands_across_a_way_leaving_the_shell (red on main, green here). Dry check (shell stage alone on
all 602 frames into scratch, census on it; data/world untouched): ways into built rooms uncut 388/540 -> 3/540, ways out 162/467 ->
8/467, way_uncut 485 -> 28 rooms (20 of them shell-to-shell, unchanged), in_built 61 -> 2, open_edge 389 -> 381. 109768 -> 109770 now
clear; 110035 keeps its vine-veil patch seam (open_edge, 6 seams 0.8: not this mechanism). Left: Moria 38017/37366 in_built, 37785,
37914, 37391, a few hidden-way patches and void ways. Needs a world bake (stale from planes).

2026-11-28 (fix/shell-cut-ends, stage gate): the verifier's black holes beside the way into 109770. Cause: the built room draws no side
where a way from the shell crosses into it (the edge is the shell's gap in the cave's frame, side_pieces.gd shell_gap()), and the shell
drew only the band facing the cave: the rock between the way's hollow and the rest of that side had no face toward the room, the cut
wall's ends leaned back into the cave (and their smoothed corner showed its back), the massif's wandering edge rolled the cap down at the
side, and the cave floor's foot rise stood 0.7 over the room's floor with nothing under its edge. Fix, one rule for every opening
(bake/cave_shell/mesh.py, field.py opening_rows()/inward()): a jamb, the rock's flat face along the side wherever the rock meets it, from
under the floor to the cap, facing the room, carried on behind the wall's cut end (jambs(), jamb_runs()); the cut ends stand upright on the
side (upright_by_opening()); the rock stands whole along the side (massif()); the ground comes level with the room's floor over 2 units
(floor_field()); the rim narrows to stay out of the room (rim_off_built()). Hidden ways into built rooms get the full-side jamb in the
tiles and the beside-the-way jamb in their patch. Detector: tools/cave_shell_census.py class cut_end_gap (sight lines out of the built
room across the side, level and from above: the first shell face shows its back, or none and no hollow behind = the void); synthetic test
tests/test_cave_shell_census.py, rule test tests/test_cave_shell.py test_no_void_shows_from_a_built_room_beside_the_ways_opening (red on
main). Dry check (shell stage alone, all 602 frames, into scratch; census on it): cut_end_gap 415 -> 79 rooms (109768 flagged before,
clear after), open_edge 381 -> 375, way_uncut 28 -> 27 (built ways uncut 3 -> 2), in_built 2 -> 3 (Moria 37400, 1 triangle),
no_hollow 0 -> 0; space:well-in-the-cavern in no class. Left: 79 rooms (Moria, Goblin-town, Dunland ...) for a follow-up look.
110035 south is NOT this rule (its south way is a hidden way out of the frame to 6326, no built room): it stays in open_edge (6 seams 0.8,
1 end) before and after. Cause seen offline: the vine veil's patch is baked from its own opened field (secrets.opened()), so its walls do
not meet the tiles' round its cut (the inner west/east seams), and its cap runs flat at full height to the patch's far end, past the
massif's rolled edge (the saw-toothed flaps and the gap onto 6326's ground). Needs its own fix (patch and tiles from one field, the far
end rolled like the massif's edge); not done here.

2026-11-28 (fix/shell-cut-ends, stage gate): the vine veil's patch at 110035 south. Cause: every hidden way's patch was baked from a
field of its own (secrets.opened(): the rooms within 44 units, the way as a walking line), so the wander, the way's melt into the room
and the rooms it left out bent its walls off the tiles' round its cut. Fix, one rule for every patch (bake/cave_shell/field.py
StoreyField cut=/window=, secrets.field_of()): the patch is the storey's own field with the way cut, eased out to the tiles' field over
CUT_BLEND from its edges but its far end; the cut is unbent (no wander carries its end past the patch); a way into a shell room is cut
along its walking line through to that room's hollow, without their rib, the same in both ends' patches, which lap past the shared side;
meshed on the tiles' own grid round the patch only. Its cap is the tiles' rock_top, so it rolls down where theirs does (measured at 110035:
the patch's cap at its far end 1.80, the tiles' 1.75; it was 1.80 before too, so the flat-top look was the seams, not the cap).
opened() removed. Rule test: tests/test_cave_shell.py test_a_hidden_ways_patch_meets_the_rock_round_it (walls meet within the census's
SEAM_GAP, cap at the far end no higher than the tiles'; red on the base at natural (23, 7): a 5.85 seam). Dry check (shell stage alone,
all 602 frames, into scratch; census on it): open_edge 375 -> 203 rooms (patch seams 2043 in 229 rooms -> 625 in 53), way_uncut 27 -> 23,
cut_end_gap 79 -> 79, in_built 3 -> 3, no_hollow 0 -> 0. 110035: seams 6 -> 0 (its 1 band end is at the north side, not the patch);
109768 clear; space:well-in-the-cavern in no class. New rows: way_uncut 112300 (dark-cave, a 32-unit room whose hidden way's straight
census line runs along the end of the shared side), cut_end_gap 15287 (old-orc-caves), 2 small open_edge seams. Needs a world bake.

2026-11-28 (fix/shell-rim-flaps, stage gate): the second failed verification at 110035 south (saw-toothed flaps on the south and west
outer rim, a strip along the inner west wall, a dark shard at the south-east rim, green ground by the grassveil). Detector first:
tools/cave_shell_census.py classes rim_step (an edge of the rock's top, walls + rim + cap welded, past which the highest face lies more
than 1.5 below, or nothing and it stands over 0.35 above the rock's foot; the tiles cut exactly under each patch as the game does,
clip_out(); edges by shafts, built rooms, openings, way ends and on a patch's cut line are cut on purpose) and stray_shard (a floor
triangle rising over 0.5 at under 0.35 up). On the shipped world 110035 read rim_step 13 (worst 3.75) and stray_shard 3. Causes, one
rule each for every shell (bake/cave_shell/mesh.py, secrets.py): (1) the cap was kept cell by cell, so its outer edge stepped a unit at a
time against the void (up to 0.9 high) and its inner edge stepped over the rim: cap_mesh() keeps a cell with a corner on the rock and
draws corners past the rock's edge (rock_edge() = EDGE_OUT) or short of CAP_IN back onto those lines (onto_line()); (2) walls and their
rim stood at full height where the rock's top had rolled down (a way out's end, a hidden way's far end): the wall's top is never above
rock_top(), the rim's outer edge lies on the cap and stays on the rock (rim_in_rock()); the rim no longer folds round a sharp rock corner
(rim_unfolded()); (3) the ground at a way out's flat end heaped into mounds (the vine veil's mouth stood up as shards): floor_field() is
level within OPEN_LEVEL of way ends as of openings; (4) a patch was cropped by triangle middles, leaving holes at its corners where the
tiles are cut: secrets.crop() clips exactly to the box; (5) the tiles' wall closing a hidden way at the box's near edge leaned out of it
and stayed as a shard over the room when the patch showed: the box reaches LEAN_CLEAR (3.5) past where the tiles' hollow begins
(secrets.reach()). Also the bed under a water bank lay over the water's bed (now under it). Rule test tests/test_cave_shell.py
test_the_rocks_top_rolls_down_to_its_foot_at_its_edge (red on main), census tests tests/test_cave_shell_census.py. Dry check (shell stage
alone, all 602 frames, into scratch; data/world untouched): rim_step 3328 -> 303 rooms, stray_shard 496 -> 499 (34 new, 31 gone: a
different mechanism, untouched), open_edge 198 -> 200 (open_edge now closes the band's top with the rim; 198 is the shipped world under
that rule; new seams 0.8 at a few exactly cropped patches), way_uncut 23 -> 23, cut_end_gap 79 -> 78, in_built 3, no_hollow 0. 110035:
rim_step and stray_shard clear (its 1 band end at the north side stays); 110036 clear; 109768 clear; space:well-in-the-cavern: one
room left, 118524 Narrow Tunnel (2 edges, 3.7 over nothing, not looked at). Left: rim_step 303 (Dunland's Chasm Trail and pits lead).
The ends of ways out now show the rock rolling down to an open mouth (their end wall as high as the rock, no flying rim). cave_shell.bin
31.1 -> 36.8 MB (bigger, exactly cut patches). Needs a world bake (stale from the shell stage).

## Acceptance 2026-11-27: broken

The user's words (tools/accept.py, 2026-11-27-0018.json):

> May be norther side got fixed, southen is still torn apart

Capture rooms: 110035, 110036, 6326

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Both rooms still show long jagged dark flat strips/wings sticking out of the cave shell (110035 south view, 110036 north view); user's last word was south side still torn.

Look at: 110035 south and 110036 from the inside/low angle

Pictures:
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110035-play-north.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110035-play-south.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110035-overview.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110035-close.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110036-play-north.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110036-play-south.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110036-overview.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/110036-close.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/6326-play-north.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/6326-play-south.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/6326-overview.png
- <storage>/ticket-shots/2026-11-27-1602/FIX.655/6326-close.png

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 110035 now has a hollow with the stream and the north way to the 110036 dock is open (110035-close). Its south end is still torn, the same complaint as the last failure: 110035-play-north shows saw-toothed rock flaps hanging off the rim, a gap onto green ground beside the grassveil mound, and light-brown strips along the inner west and east seams (vine-veil open_edge, not this fix). 110036 (110036-close) is now a plain rock cave floor with a wooden dock south and a wooden leaf east. It has no hand-worked/Mannish walls, no lake or shore inside the room, and the dark wing slabs still float in the void to the west (110036-overview, now FIX.679). 6326 outside looks whole (6326-close).

Look at: 110035 south end at the vine veil, low angle from inside; 110036 for the lake/shore and worked walls

Pictures:
- <storage>/tmp/shots-s1128a/FIX.655/110035-play-north.png
- <storage>/tmp/shots-s1128a/FIX.655/110035-play-south.png
- <storage>/tmp/shots-s1128a/FIX.655/110035-overview.png
- <storage>/tmp/shots-s1128a/FIX.655/110035-close.png
- <storage>/tmp/shots-s1128a/FIX.655/110036-play-north.png
- <storage>/tmp/shots-s1128a/FIX.655/110036-play-south.png
- <storage>/tmp/shots-s1128a/FIX.655/110036-overview.png
- <storage>/tmp/shots-s1128a/FIX.655/110036-close.png
- <storage>/tmp/shots-s1128a/FIX.655/6326-play-north.png
- <storage>/tmp/shots-s1128a/FIX.655/6326-play-south.png
- <storage>/tmp/shots-s1128a/FIX.655/6326-overview.png
- <storage>/tmp/shots-s1128a/FIX.655/6326-close.png

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Better but still torn at the south end of 110035, which is the user's last complaint. Fixed: the east inner seam (110035-close: the east wall now curves smoothly into the rock, and the green gap east of the grassveil mound is gone). Still there: (1) a jagged light-brown strip with a notch along the inner west wall (110035-close, 110035-play-south); (2) saw-toothed, stepped flaps along the south and west outer rim (110035-play-north, 110035-overview); (3) a strip of green ground showing west of the grassveil mound (110035-play-north); (4) a dark shard sticking out of the southeast rim (110035-play-south). 110036 is the same as last round: a plain rock floor with a dock, a door east and no lake or shore. The dark wings west of 110036 are still there (110036-overview and play-south; now FIX.679). 6326 outside looks whole.

Look at: 110035 south end at the vine veil: the inner west wall strip, the stepped south and west outer rim, the green ground west of the grassveil mound, and the southeast rim shard

Pictures:
- <storage>/tmp/shots-s1128b/FIX.655/110035-play-north.png
- <storage>/tmp/shots-s1128b/FIX.655/110035-play-south.png
- <storage>/tmp/shots-s1128b/FIX.655/110035-overview.png
- <storage>/tmp/shots-s1128b/FIX.655/110035-close.png
- <storage>/tmp/shots-s1128b/FIX.655/110036-play-north.png
- <storage>/tmp/shots-s1128b/FIX.655/110036-play-south.png
- <storage>/tmp/shots-s1128b/FIX.655/110036-overview.png
- <storage>/tmp/shots-s1128b/FIX.655/110036-close.png
- <storage>/tmp/shots-s1128b/FIX.655/6326-play-north.png
- <storage>/tmp/shots-s1128b/FIX.655/6326-play-south.png
- <storage>/tmp/shots-s1128b/FIX.655/6326-overview.png
- <storage>/tmp/shots-s1128b/FIX.655/6326-close.png

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Better, but the south end of 110035 is still torn, as the user said. Fixed: the south and west outer rim is now a smooth rounded edge with no stepped flaps (110035-play-north, 110035-overview), the dark shard at the southeast rim is gone (110035-play-south), and 6326 outside is whole (6326-close). Still there: the jagged light-brown strip with its notch along the inner west wall beside the figure (110035-close, also in 110035-play-south), and a slanted light-brown slab leaning in from the inner east wall above the water (110035-close). 110036 is unchanged: a plain rock floor with a raised rim, a dock south and a door east, and no lake or shore inside it (110036-close). The dark wing slabs west of the shell are still there (110036-overview; FIX.679).

Look at: 110035 from inside at the vine veil end: the light-brown strip on the inner west wall and the slanted slab on the inner east wall (110035-close)

Pictures:
- <storage>/tmp/shots-s1128c/FIX.655/110035-play-north.png
- <storage>/tmp/shots-s1128c/FIX.655/110035-play-south.png
- <storage>/tmp/shots-s1128c/FIX.655/110035-overview.png
- <storage>/tmp/shots-s1128c/FIX.655/110035-close.png
- <storage>/tmp/shots-s1128c/FIX.655/110036-play-north.png
- <storage>/tmp/shots-s1128c/FIX.655/110036-play-south.png
- <storage>/tmp/shots-s1128c/FIX.655/110036-overview.png
- <storage>/tmp/shots-s1128c/FIX.655/110036-close.png
- <storage>/tmp/shots-s1128c/FIX.655/6326-play-north.png
- <storage>/tmp/shots-s1128c/FIX.655/6326-play-south.png
- <storage>/tmp/shots-s1128c/FIX.655/6326-overview.png
- <storage>/tmp/shots-s1128c/FIX.655/6326-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/shell-rim-flaps gone (2026-12-01); back to the open pool.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: branch fix/shell-rim-flaps gone 12-01; B1/B2 shell work landed; FIX.654 same cause; 110035/110036 unverified
