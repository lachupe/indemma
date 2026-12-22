---
id: "FIX.47"
kind: "fix"
status: "superseded"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.47"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2338-2410"
closed: "2026-11-18"
---

# FIX.47 Bare square openings and stairless wedges for the ways up and down

## Current triage

Vertical ways opening/model work implemented in stages; current outstanding head/gap/placement cases remain.

Evidence: ["TODO.md:2338 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2338–2410

- **FIX.47 Bare square openings and stairless wedges for the ways up and down** (F H · U H · I M · C M) *the user,
  screenshot 2026-10-03, Felak-Azan #119445 (Dwarven Hall, Moria)*. The way down is a flat square hole with a frame
  in the floor, and the way up a plain grey triangular wedge leaning on the wall, with no steps on it: "rather ugly".
  Indoors (and in carved halls above all) a way up or down should read as a real stair: steps going up along the
  wall or into a stairwell, steps going down into the floor's opening, with a rail or edge stone, in the place's own
  material (dwarven stone here). Look at `room_ways.gd`, `data/props/ways.json` and the stairwell pieces (3.4, 2.8,
  FIX.39); give the stair kind real steps first, then decide the opening's look for ladder, hatch and shaft. Judge
  from files and headless counts; seeing it is *screen*, ask first.
  **Done 2026-10-04 (branch worktree-agent-a387fd3ad8cfb4dec), look unseen:** Felak-Azan's up is kind `slope` (read
  from the room above's "downward-sloping tunnel"), its down kind `hole` ("a natural opening in the rock"), both
  material `stone` (a built place). Map-wide (adra.xml, .probe/fix47_ways.gd) the bare ones in built places were 26
  slopes up and 29 down drawn as a grey ramp, and 120 holes down drawn as a lined pit with holds; flights down
  (420) had steps but no edge. Now (RoomWaysBuilder.hewn()) a slope in stone is built as a stone flight, a hole
  down in stone gets a narrow winding stair cut round its sides under its lip of stones, and every flight down
  (stairs, hewn slope) a kerb along its opening inside the cut, a wooden flight a rail too; recount 0
  (.probe/fix47_recount.gd). stairs_smoke.gd asserts it (stepped_checks()). Ladder, trapdoor, rope and slopes or
  holes in natural rock unchanged.
  Open questions: should a hole *up* in a built place (106, a rock face with holds) also get steps? Should the
  winding stair's opening get an edge too? Should worked tunnels (TUNNEL + CITY masonry, material `rock`, 188 up /
  193 down ramps) get steps, or stay ramps? Felak-Azan's "slope" up was read from a sentence about a tunnel to the
  south; a hand `ways` entry may suit it better (not written: overlay not touched).
  **Answers (the user, 2026-10-04, via the coordinator), all yes:** (1) holes up in built places (106) get cut steps
  instead of a climb with holds; (2) the winding stair's opening gets a kerb like the straight flights; (3) worked tunnels
  (TUNNEL + CITY masonry, 188 up / 193 down) get steps instead of smooth ramps; (4) Felak-Azan's way up as a hand `ways`
  entry instead of the word reading. Map Editing's queue: one code branch for 1-3, plus the hand entry.
  **Done 2026-10-04 (branch fix47-leftovers, look unseen):** (1) a hole up in a built place is a flight of stone
  steps up the wall (RoomWaysBuilder.hewn(); 106 map-wide); (2) the winding stair in a hole down gets the flights'
  kerb (stair_edge(); 120 holes); (3) slopes in worked tunnels are steps: a slope between a tunnel and a built room
  is stone (RoomWays.material_for(); 5 up, 5 down map-wide) and a slope in rock lined in worked masonry is cut as
  steps (8 more). The 188 up / 193 down above match neither reading: all TUNNEL/CAVERN slopes in rock are 359 up and
  351 down, natural masonry nearly all; the rest stay ramps until it is said which those are. (4) Felak-Azan
  (fp:3e71c06376d6) has `ways: {up: stairs}` by hand in data/overlays/spaces.json.
  **Which tunnels are worked (the user, 2026-10-04):** "by the words and by the zone - in cities or buildings etc,
  stairs." **Done (fix47-worked, landed 3888e726):** RoomWays.worked() makes a slope stone steps when either end's name or
  description says steps, stairs, carved or cut, or either end is CITY or INDOORS or stands in a house, compact, keep,
  village, quarter, stack or tower space; natural tunnels and caves keep ramps. This replaces both readings above.
  Map-wide 87 up / 88 down are steps, 406 / 413 stay ramps. Watch: "cut" makes about 30 outdoor slopes each way steps;
  drop it from RoomWays.WORKED_WORDS if that reads wrong.
  **Seen 2026-10-08 (branch walls, off screen at 119445):** the way there is a flat dark slab against the north-east
  corner; its look (the way stairs' rock, src/runtime/rooms/way_openings.gd) is worker "looks"'s today, not touched.
  **Seen again on the looks branch (1d5a8d5f, off screen; captures-2026-10-08/walls/FIX47-*):** through the eyes the
  way up is a real flight of steps to the ceiling's opening, its side one plain brown face with no courses beside
  dressed ashlar; from the map camera it is still a flat dark slab against the wall, darker than the walls, and no
  steps read from above. So the slab still reads wrong where the user looks from: lighter treads, or the wall's
  stone on its side, are the looks worker's to try.
  **The light, looked at 2026-10-08 (branch walls; diagnosis and a trial, nothing changed):** under rock the room's own
  lamp has no energy (MapRoomView.LAMPS, UNDERGROUND 0.0), so the only light is the carried lantern, an omni 2.0 over
  the character (MapLighting.carry()), and its spot straight down from the same height. The flight stands about 5
  units off and rises to 4.5: a tread looks up, the light reaches it at a grazing angle on the lowest steps and from
  below on every step over 2.0, so the treads' tops get next to nothing, while the walls face the lantern and are
  lit; the map's camera sees only the treads' tops. The stair's mesh is sound (96 of 576 normals look up, the walls'
  layer, the palette shader with the hall's tint 0.69/0.67/0.60 at saturation 0.2 on white vertex colours; the walls
  are tint 1.0, saturation 1.0). Trials, off screen: the spot hung at 4.2 changes nothing (its cone does not reach
  the stair); the lantern hung at 3.8 makes the steps faintly readable, still far darker than floor and walls
  (captures-2026-10-08/walls/FIX47-*-lantern-*). So two things together: the light's height, and the stair's own
  tone under that light against the kit's textured walls. Options for whoever owns the light under rock (it changes
  every dark room, so not done here): (a) hang the lantern higher under a ceiling; (b) give a way's steps the walls'
  kit texture or a lighter tint at full saturation; (c) a small fill from above over a way up in a dark room, as a
  cave's mouth has its daylight (MapRoomView.build_mouth_lights()).
  **Built 2026-10-08 (the user: "Do as you suggest"; branch walls).** MapRoomView.build_way_fills(): a room with no
  light of its own (under rock, or its lamp at no strength) gets, over each built way up or down, a soft warm spot
  straight down from 3 units over the way's top, as wide as the way, no shadow. It is the carried light's
  (MapLighting.apply_lamps(), meta `carried`): whole within 12 units of the bearer, gone by 21, and only as strong as
  the carried light is, so a dark room nobody stands in or by stays dark and nothing would show where no light is
  carried (the game has no such state today: the lantern's strength follows the sky's preset). At most the ways of
  the bearer's room and the rooms next to it are lit, and an unlit one is hidden from the renderer as a lamp is.
  And the built steps among kit walls are a shade lighter than the walls' flat colour (RoomWaysBuilder.STONE_LIFT
  1.3). Measured off screen at Felak-azan, mean luminance of 255: the treads 37.7 before, 55.6 after (the floor by
  the lantern 44.3, the walls 58.6, both unchanged; no pool on the wall beside the flight); the flight's plain end
  from the play camera 41.8 before, 56.6 after. tests/stairs_smoke.gd holds it (a fill over each built way under
  rock, none in a lit room, none without a way). Left: from the play camera's own bearing that flight still shows
  its tall plain end, a block with no steps to read (its treads face away); a way drawn by its mark alone (water)
  has nothing to light; a ledge's treads were not given one (a ledge stands under the sky or is its room's side).

## Handoff

### 2026-10-15, night-ways (branch night/ways): what remains, no change

Every sub-case above is built (stone flights for worked slopes and holes, kerbs, the hand `ways` of Felak-Azan, the
fill light over built ways under rock, STONE_LIFT). Felak-Azan (119445) today, the layout as loaded: its way up a
stone flight placed by `well` (at [3.95, 2.15], facing 0, 1.8 x 3.4, `joined: turned`), its way down the linked hole
at [5.05, 5.05]. What is left is the record's last line: from the play camera's own bearing the flight shows its tall
plain end (the solid stone flight, RoomWaysBuilder Mesher.flight(), is boxes down to the floor, so its high end is one
tall face), its treads facing away. That is a look, to be judged from the play camera, and is the looks owner's:
options are (a) turn a flight in a well so that it rises away from the play camera (its head at the north), where the
well allows it, (b) build the solid flight's exposed end as a stepped stringer or in the walls' coursed stone, (c)
leave it. Needs the user's eyes; nothing changed. Kept open.

## Closed 2026-11-17: merged into FEAT.272

The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".
The request words are copied verbatim into FEAT.272 (section "Merged in 2026-11-17: FIX.47 ..."); this record is kept as evidence, status superseded by FEAT.272.
