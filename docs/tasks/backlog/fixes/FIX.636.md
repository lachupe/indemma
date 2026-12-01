---
id: "FIX.636"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-11-27: No dark block stands in the river at 12773 in any of the three views."
---

# FIX.636 — Dark block standing in the Glanduin river at A High Clifftop 12773
## Goal and scope

At 12773 A High Clifftop (Eregion) a dark block stands in the river (capture 2026-11-24, gallery3 17). Identify and fix the cause.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25 (Special Objects session; the rule decided by the Coordinator while the user is away, per ADR 0043 and FIX.635): the dark block is
space:cave-in-the-cliff's portal (Portal_shaft: Landing and Foot, world_capture --dump-near), standing in the River Glanduin (12721, WATER),
whose words say "A black patch half way up the cliff side suggests that there may be a cave extending into the cliff face"; its way up
leads to 13237 Cave in the Cliff. SpaceRules gave every space entered by a vertical way the head of a stair or a shaft, "whatever the place
is", which stands where the way starts: in the water.
Rule (src/shared/map/space_rules.gd): a space that is a cave (by kind or by its rooms under rock) entered by a way UP out of a WATER, SHALLOW
or RAPIDS room draws the cave icon (a mouth in the bank's rock, facing the water), unless the words name a stair (their own stair score).
Census (found pass run on the branch, .found/found.diff.json; every space whose front is a vertical way from a water room: 25, of which 3
go up into rock):
- space:cave-in-the-cliff (12721 River Glanduin up 13237 Cave in the Cliff): stair -> cave
- space:a-small-water-cave (4745 Drifting in the Green River up 19029 Inside a Large Water Cave): shaft -> cave
- space:deep-beneath-the-earth (110754 The Silverlode up 119884 An Open Cavern; no portal drawn today): stair -> cave
None names a stair. The 22 ways DOWN into water or under it (dives, sinkholes, swamps) are unchanged: not this ticket.
Before pictures (main 9a124e5fa): 12721 and 4745 each show a dark shaft box in the river; 110754 draws none. After: after the landing bake.

After s1125e/s1125f (found refreshed, world baked): NO visible change at 12721 and 4745. The found data and the baked portal say "cave", but
a space entered up or down is drawn at the stairwell of its room (LocalSpaceRoot.stairwell_model(): STAIRWELL_ICONS stair/shaft, FIX.518);
adding "cave" there changed nothing (tried, not kept). Verified the data, not the drawing: the drawing is this job's.

Placement decided by Fable, 2026-11-25 (the Coordinator asked for the review; the user may overturn it):
1. Where: on the river room's bank side, never in the stream. Side, in order: (a) the side whose land neighbour is higher than the water
   and which the words name as cliff/bank/wall (12721: east, the clifftop); (b) else the side with the highest land neighbour; (c) else a
   closed side (no exit) across the water's flow (4745). Never a side with a water exit. Sill: a climb above the waterline, 2 units or a
   third of the bank's height, whichever is less ("half way up the cliff" is the view, not the sill). Flush with the side plane, inset
   into the bank, opening facing the water.
2. What: CaveMouth's inset, as the sideways case. Where the side draws a cliff or bank face (12721), a mouth seat on that side at sill
   height; where none (4745, water_edge), a free rock knob on the bank line, half in the water (FIX.635's swim mouth raised by the sill).
   The bake decides: instance_rules writes cave_mouth / cliff | water_edge / side / sill; the client draws the row, no word parsing.
3. Climb: two or three wet rock footholds from the waterline to the sill, part of the knob or seat; none under a 1-unit sill. No stair,
   rope or ladder.
4. Boundary: way UP, from WATER/SHALLOW/RAPIDS, target a cave (kind or rock), neither room's words say stairs/steps/ladder/rope/shaft/well.
   Only then the stairwell drawing hands the way to CaveMouth at the bank side. All ways DOWN keep FIX.518; up from land stays a stair head.
   stairwell_icons_smoke gets the same exception by rule.
5. Avoid: a mouth past the bank line into the water; a black disc with no rock round it; a mouth mid-cliff with no footholds; a knob on a
   side with an exit; a stair or shaft foot left inside. Inside, the cave's side towards the river (13237 "looks out over the valley")
   gets the matching opening in its shell wall.

Implemented 2026-11-25 (worker on fix/cave-mouth-up-636, Fable's points 1-5):
- Bake (point 1, side and sill): bake/instance_rules.py bank_of() on the way's row (`bank` side letter, `sill`): never a side with an exit;
  (a) higher land beside named cliff/bank/wall, (b) highest land, (c) a closed side; sill min(2, a third of the bank: 1.0/3.04/4.6 by
  rank, a named cliff the last). bake/sites.py keeps the rule's bank/sill under a reading; mouth_land writes mouth_seats.json `banks`
  ("room:up" -> side, sill; mouth_water.up_banks()). Census on today's data: 12721 east sill 1.53 (a), 4745 north sill 0.33 (c);
  110754 has no way in (only 119884 down), nothing drawn, as before.
- Client (points 2-5): BankMouth (src/runtime/rooms/bank_mouth.gd). A way up from WATER/SHALLOW/RAPIDS into a space the rules drew "cave"
  (no hand icon) is handed by LocalSpaceRoot.configure() to configure_portal() at the bank side; CaveMouth.build_cave() draws the knob
  (CaveMouth.build_knob(): rock with its dark opening) raised by the sill on wet rock, 2-3 footholds from the waterline (none under 1),
  no stair/rope/ladder; ModelFooting.knob_on_land() -> BankMouth.to_shore(): back from the side line until the bank stands out of the
  rock (its back at the bank's foot, in the water). WayBuilder draws nothing of the room's own way up in the stream (the climb wall
  "Ascent Plain" that stood mid-river after the shaft went). stairwell_icons_smoke: the exception by rule (only a way up).
- Fallback on today's world (no `banks` yet): the same rule on the map (b)/(c): 12721 east (HILLS, sill 1.01, 2 footholds), 4745 north.
- Not done: the seat cut into the cliff's face at sill height for 12721 (point 2, first half) needs the land stage to lay a pocket for a
  vertical way (mouth_land lay() at the bank side): a separate bake job; today the knob stands at the cliff's foot in the water. The
  matching opening in 13237's shell wall (point 5, inside) is the cave shell's (FEAT.212): a separate job.
- Pictures (off-screen, branch head): /tmp/claude-1000/-home-aza-mume/2dbe11cd-774b-5a93-bd5f-067bbb57ed23/scratchpad/worker636/final/ 12721-play, 12721-eyes0, 4745-play, 4745-eyes0, 110754-play, e12721 (eye at the east side),
  n4745 (eye at the north side), o12721 (orbit from the west).

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/cave-mouth-up-636
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: SpaceRules: a cave entered up out of water is a cave mouth, not a stair or shaft head; instance_rules entrance_of gives that way a bank mouth (cave_mouth, set into the cliff by the words), as FIX.635
Validation: found run diff (3 spaces); before captures of 12721, 4745, 110754
Next action: land with a bake (mouth_seats.json `banks`); pictures of 12721, 4745 after it; follow-ups: the cliff-face seat (land stage) and 13237's inside opening
Blockers / unverified: the bake's `banks` table and the 1.53 sill at 12721 show only after the landing bake (today's pictures are the client's map fallback)

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> At 12773 a big flat-faced dark box-like cliff block stands into the river at the plateau's south (play-south, play-north). A row of dark square tiles runs across the clifftop.

Look at: 12773 play-south: the dark box face in the water south of the plateau; the row of dark squares on the top

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.636/12773-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.636/12773-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.636/12773-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.636/12773-close.png

Capture rooms: 12773
