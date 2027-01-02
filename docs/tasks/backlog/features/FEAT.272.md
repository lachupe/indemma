---
id: "FEAT.272"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "vertical-0101"
stage: "in-progress"
branch: "feat/vertical-pair-0101"
worktree: "mume3d-vertical-pair"
assignment: {"session": "vertical-0101", "name": "vertical-0101", "machine": "archalpha", "worktree": "mume3d-vertical-pair", "branch": "feat/vertical-pair-0101", "started": "2027-01-01T14:57:36Z"}
implementers: ["01a2cf17-7478-7b72-a844-a31a55044b70", "vertical-0101"]
review: {"reviewer": "Fable review of the review round 0102 (fresh read-only agent)", "model": "Fable 5.2", "day": "2027-01-02", "sha": "a73b509f9e", "verdict": "hold", "remaining": "S2 rules page and its ADR are not written (ADR 0506 still open; the rule in fact is bake/ways/kinds.py derive()); pilots cover 251 of 2,581 pairs, indoor houses only, three pictures fail on sight; the branch does not merge (ceiling_shaft.gd of FEAT.897 owns the shaft) and works in the House kit's ground; an in-memory diff of old against new kind for all pairs; the user's six decisions. Keep the branch as a record, rebuild the half-storey threshold and tools/way_pairs.py on main, drop the rest", "source": "<storage>/topics/reviews-0102/fable-272.md", "holders": ["Fable review of the review round 0102 (fresh read-only agent)"], "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad"}
---

# FEAT.272 — Ways up and down drawn as real things from the room's words (hole, hatch, ladder, cut steps, tree, well), never a flat decal
## Goal and scope

The user, 2026-11-13, on a "down" exit in open grass drawn as a flat rectangle of grey-to-black stair bands with a leaves
clump on it: "This exit down also sucks. Like fully square, ugly. We need a new concept for exits down and exits up."

A way up or down is a real 3D thing in its place, never a decal, and its kind comes from the room's words:
- hole / burrow: a hole in the ground under an earth or rock lip;
- trapdoor / hatch: a wooden hatch in the floor;
- cellar: a hatch or steps down beside the house;
- ladder / rope: a ladder or rope up a wall, a tree or a shaft;
- slope into a pit: a ramp cut into the ground;
- steps cut into rock: carved steps in a rock face;
- tree: the tree itself, with branches to climb;
- well: a well with rim and winch.
The list grows as more kinds are found. Each sits on the side toward the other room.

When the words say nothing: variety, everything that fits. The user: "Everything that fits. Staircases, ladders, hole.
If rooms are next to each other - ladders cut into terrain etc etc. Propose variants, add variety." So a set of default
variants chosen by the situation (outdoors or in, rooms touching or apart, rock or soil, the height between) and by a seed,
e.g. steps cut into the ground with cheeks, a stone stair, a ladder against a cut face, a rope down a hole, a rough path
up a knoll.

Hidden ways (under leaves, grass, a stone): as D4 for secret doors: until found, only the ground cover; once found, the
cover pulled aside (leaves swept, a slab shifted) showing the hatch or hole.

## Track 2026-11-29

The user, 2026-11-29 (verbatim): "exits down and up got stale and a bit out of hand. We need a refreshed study with the focus: when and which stairs, ladders etc are applied; how to make sure they fit (age, type, culture, directions); openings for the exits!; exits from bridges down (a ladder next to the bridge is the best); proper marks from up to down; proper connector; proper terrain handling; when needed new types of connectors, rendered, applied. General exits: the black oval/circle/square marking the exit must fit the opening, and should NOT be plain black: some colour variation, some depth."

Raised to P1. This ticket is the track parent; the plan page is docs/plan/tracks-messages-and-ways-2026-11-29.md. Where the code stands: kinds are chosen in the CLIENT (tools/found_gd/ways/room_ways.gd way_of/derive/worked from words, the CLIMB flag, terrain; data/props/ways.json), placed in tools/found_gd/layout/room_layout.gd and tools/found_gd/ground/ground_ways.gd, built in src/runtime/rooms/room_ways_builder.gd (ladder, trapdoor, rope, hole, bare flight in code; hole lining flat dark), cave_mouth.gd and portal_icon.gd (flat dark openings). Only cave mouths have a shaded dark. Models exist only for stairs, winding stairs and scree (assets/props/meshy-stairs, meshy-ways); none for ladder, trapdoor, hatch, well or hole. The choice never uses culture or age.

Study plan (one step at a time; Fable's review of 2026-11-30 applied). First steps: the S1 script, then the client half of FIX.715.
- **Fix now, not behind the study** (clear bugs): MAPEDIT.1293 and 1285 (flicker), MAPEDIT.1262 (arrow in stone).
- **S1 Census, a SCRIPT, not a reading run** (tools/exits_today.gd and tools/readings_climbs.py exist; folds in FIX.512 and PERF.29's goal). Columns per pair of ends: kind source (hand, words, CLIMB, terrain, otherwise; the "otherwise" share is the key number); do the two ends disagree; exit flags (door, hidden, one-way); stacked or not and the height difference; terrain and indoor/outdoor at both ends; instance, miniature or open land; region culture (ADR 0126: by region, never from words); age words; ways per room; what is drawn today (model, code mesh, or arrow only, per ADR 0097); does a model exist for the kind; who reads ways today (bake/side_facts.py, trail_rooms.py, surface_paint.py). Also: bridges with a way down. Re-checks the stale tickets named below. Recorded in indemma-knowledge.
- **S2 Rules for choosing**, not a five-way matrix: the kind comes from words and situation; culture and age are look modifiers (material, variant). Rules only for cells with enough rooms; small cells become hand entries; the cap on ways per room is decided from the counts. Bake-decides (ADR 0041, 0042), in two halves: first the bake records kind and look, and the client's word reading is deleted with a ratchet test like tests/test_no_client_door_look.py; placement (room_layout.gd, ground_ways.gd, room_ways.gd of about 2000 lines, the builder) stays on the client for later; found/hidden state stays at runtime. Ends in an ADR that supersedes ADR 0098 and records the bridge decision below.
- **S3 Openings and marks and connectors up to down (S3 and S5 merged)**: floor and ceiling holes that fit the way, plate rules (FIX.606), the ruin over a way down (MAPEDIT.1291), the stone that does not cover its hole (MAPEDIT.1181), what joins the upper and lower end (arrow, rail, flight, shaft), arrival points, slope or stair where needed (MAPEDIT.1263).
- **S4 Bridges down (DECIDED by the user, 2026-11-30)**: the default is a ladder BESIDE the deck, at the end nearer the lower room, its foot on the bank or a pier (ADR 0108 is the room under a bridge). Through the deck only when the words name a hatch or a hole in the bridge. Named stairs become a flight down on the bank. This replaces today's THROUGH_DECK behaviour (the user's 2026-09-30 "an obvious ladder ... let it be"). An ADR records it when S2 lands. MAPEDIT.1296's "for all bridges with exit down" (room 667) is this rule.
- **S6 New connector models**: ladder, hatch, trapdoor, well, rope, wanted per S1/S2; starts with the reuse check in keep/meshy, then the request list (docs/model-requests.md).
- **S7 The exit marker**: the black oval/circle/square fits its opening and is shaded, not plain black: FIX.715 (the client half starts at once).
- **Review**: Fable reviews S1-S2 before any rule code; then the user's acceptance of the rules.

ADR 0098 is to be superseded by the ADR written after S2. Related ADRs: 0045, 0097, 0108, 0042, 0023/0044, 0126 (culture), 0014. No ADR yet on the exit marker, connector kinds or culture/age: S2 writes it. Note: data/props/ways.json's `_about` names a stale path (src/world/room_ways.gd; now tools/found_gd/ways/room_ways.gd); it is data, left untouched; fix it with S2's change to that file.

Children (every ticket about a way up or down, current):
- Map edits (new 2026-11-29 group): MAPEDIT.978, 1211, 1293 (ladder flicker/through; fix now), 1285 (plate flicker; fix now), 1262 (arrow in stone; fix now), 1263 (slope/stair needed), 1291 (ruin over a way down, dark opening), 1296 (ladder at the side of the bridge, all bridges with exit down; room 667), 1181 (stone does not cover the hole), 1165, 1183, 1253 (exit down misplaced or missing), 1213, 1214, 1220, 1221 (rooms above/below the exit). Sides: MAPEDIT.980, 982 (black square opening; see FIX.715).
- Bugs: FIX.524 (way down as a black upright square; with FIX.715), FIX.606, FIX.600, FIX.642, FIX.331, FIX.383, FIX.523, FIX.371, FIX.379, FIX.430, FIX.639, FIX.647, FIX.650, FIX.84, FIX.96; FIX.715 (openings not plain black). FIX.512 (census of every way) is folded into S1; PERF.29 has the same goal.
- The older children of the 2026-11-17 epic below stay as listed.
- Stale, re-checked by S1 (kept, not deleted): FIX.232, FIX.246, FEAT.146, FEAT.186, FEAT.141 (its D3/D4 handoff corrected; D3 answered 11-08), FEAT.74 (10-21). FIX.387 is superseded by MAPEDIT.270.

## Acceptance

- No up/down exit anywhere is drawn as a flat decal or band texture on the ground.
- Every up/down exit has a kind: from its words where they name one, else a default variant; the bake records it.
- The default variants differ visibly between neighbouring places of the same situation (seeded).
- A hidden up/down is invisible until found and shows its uncovered way once found.

## Validation

A census of up/down exits by kind (words vs default, per variant); captures: the user's open-grass case, a cellar
hatch, a ladder up a tree, a well, a rock-cut stair, a hidden one before and after finding; the user's eye.

## Decisions and evidence

- The user's answers, 2026-11-13 (Discussions session): the kind table above yes; defaults = variety (quoted above);
  hidden = like D4 (FEAT.141 D4 answered 2026-11-08: a natural door with a leaf of the surround, invisible until found).
- Today (docs/decisions/current-project-decisions.md, "Directions, miniatures and instances"): a non-stacked up/down is one
  narrow flight in the lower room facing the upper room, the upper room shows the return arrow; FIX.290 (no bare wedge);
  the open-land case is the flat band decal this replaces.
- Heights: FEAT.74 (a real step in the land between up/down neighbours, the cut face) stays the owner of the land's step;
  this ticket owns what stands on it. FEAT.224 (cave mouths decided in the bake: the stone-ring funnel only as a
  hand-picked exception, 2026-11-10) owns cave mouths; a "down" into a cave follows it.
- Fits FEAT.271: a cellar hatch beside a seated house sits on its socket's edge; ways up/down inside a house belong to
  its inside place. Fits FEAT.268: special places carry their own ways.
- The bake decides the kind and placement once; the runtime opens a found hidden one (the 11-09 principle).

## Handoff / resume

Updated: 2026-11-29 CET
Commit: docs only
Implemented: nothing; decisions recorded. Not to be started before the coordinator schedules it (the user: tickets only).
Next action: S1, the census of every up/down way (see "Track 2026-11-29"), then Fable reviews S1-S2.
Blockers / unverified: the word table (an existing reading may already hold it; check readings before a new run)

## Merged in 2026-11-17: FIX.47 (Bare square openings and stairless wedges for the ways up and down)

Source record FIX.47 (legacy id FIX.47; screenshot 2026-10-03). The user's request words, verbatim:

- **FIX.47 Bare square openings and stairless wedges for the ways up and down** (F H · U H · I M · C M) *the user,
  screenshot 2026-10-03, Felak-Azan #119445 (Dwarven Hall, Moria)*. The way down is a flat square hole with a frame
  in the floor, and the way up a plain grey triangular wedge leaning on the wall, with no steps on it: "rather ugly".
  Indoors (and in carved halls above all) a way up or down should read as a real stair: steps going up along the
  wall or into a stairwell, steps going down into the floor's opening, with a rail or edge stone, in the place's own
  material (dwarven stone here). Look at `room_ways.gd`, `data/props/ways.json` and the stairwell pieces (3.4, 2.8,
  FIX.39); give the stair kind real steps first, then decide the opening's look for ladder, hatch and shaft. Judge
  from files and headless counts; seeing it is *screen*, ask first.

  **Answers (the user, 2026-10-04, via the coordinator), all yes:** (1) holes up in built places (106) get cut steps
  instead of a climb with holds; (2) the winding stair's opening gets a kerb like the straight flights; (3) worked tunnels
  (TUNNEL + CITY masonry, 188 up / 193 down) get steps instead of smooth ramps; (4) Felak-Azan's way up as a hand `ways`
  entry instead of the word reading. Map Editing's queue: one code branch for 1-3, plus the hand entry.

  **Which tunnels are worked (the user, 2026-10-04):** "by the words and by the zone - in cities or buildings etc,
  stairs."

Outcome lines kept (the stages built 2026-10-04 to 2026-10-08, from FIX.47's record): stone flights for worked slopes and holes, kerbs on every flight down, the hand `ways` of Felak-Azan, a fill light over built ways under rock, STONE_LIFT; Felak-Azan 119445 re-measured 2026-10-15:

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

## Merged in 2026-11-17: FEAT.15 (Ways up and down in open country: four places the user pointed out)

Source record FEAT.15 (blocked, on hold since 2026-10-17). The user's words, verbatim:

- **FEAT.15 Ways up and down in open country: four places the user pointed out** (F M · U M · I M · C M) *the user,
  2026-10-07*, hand entries (one odd place each), none started. (a) The granite bridge: river 8080 and 8194 are
  joined under A Sloping Bridge (8088) but no room is under it; the Ledge (8207) "should take less place and be
  placed higher", 8194 "moved slightly more to the west", and "a cosmetic link with the water room to the north ...
  the water should flow, it should be visibly under the bridge" (a river strip that is no room: new). (b) Mountain
  Peak 8220 "may be moved west, to be above the up/down connection" (its way down leads to 8219; 8221 lies between),
  "the peaks must be smaller then the rooms below". (c) A Trail 8482 down to A Small Crossing 8483 ("walk up to the
  trail"): a slope north along the ground. (d) Dangerous Climb 8264, 116255, 116256, At the Top 116257: "a mountain
  with a reachable peak" on 8264's cell and the two empty cells east of it. Open country is not read by the place
  readings (no space); the map has about 1,100 ways up with an end outside a space.

## The user, 2026-10-17

- On hold (the user, 2026-10-17: "feat 12 and 15 correct", to holding them): the whole way terrain is rendered is being redone on the other machine; start nothing here until that lands, then re-check what is left against it.

## Epic: exits down and up (2026-11-17)

The user, in MAPEDIT.930 (request b856c198734430a51fcd176b5122a715, 2026-11-17T14:38:21Z, viewing room 120941): "add to the exit down problems. Huge stairway down, covered by a tiny grass piece, which is also flying in the air about 0.5m above the ground. We need a proper exits down overhault". The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal, "Yes, do both".

FEAT.272 is now the parent (epic) of every ticket about a way down or up: what is drawn, how big it is against the room, where it stands, whether it floats or is covered, where it arrives, and which kind it is. FEAT.74 keeps the land's step between up/down neighbours (this epic owns what stands on it) and FEAT.224 keeps cave mouths (a way down into a cave follows it). The ticket FEAT.272 is not changed in priority by this note. First step, before any rule is changed: a census of every way down and up on the map: its kind, what is drawn, size against the room, position, cover, arrival point; the children below are the user's complaints the census must explain, and each child's fix waits for that census.

Children, grouped by complaint (each line: ID (room): the user's words; a ticket under two complaints is listed under both). Each child carries the line `Epic: FEAT.272 (exits down and up), 2026-11-17`; no child's status, stage or priority was changed.

**too big or a bare wedge**
- MAPEDIT.930 (120941): "Huge stairway down, covered by a tiny grass piece"
- FIX.523 (8050 Stairway, Rivendell): "file a ticket about the exits in rivendell."
- MAPEDIT.711 (16350): "scale down the stair and the gate by 30%"

**wrong position or stands apart**
- MAPEDIT.225 (1310): "a miniature is not needed here. Dissolve it: place its rooms in the world."
- MAPEDIT.465 (12353): "the up and down exits should be closer to each other and probably have something connecting them"
- MAPEDIT.194 (543): "Screenshot showed character stuck in the up exit (ladder)."
- MAPEDIT.743 (5426): "the current entrance is placed like 2 storey too high, for some reason. Research WHY"
- MAPEDIT.772 (12353): "the up / down ledge here is however completelly broken. Part of it is in the upper room, part lies in this room."
- MAPEDIT.759 (13538): "ladder up in this room, room 1w, room 2w are all too tall, they like stand in the air"
- MAPEDIT.199 (667): "This plank exit needs to be on the bridge body."
- MAPEDIT.200 (727 and 728): "The old ruins entrance: it fits well, but it still floats, so ground it."

**floating or covered**
- MAPEDIT.930 (120941): "which is also flying in the air about 0.5m above the ground"
- FIX.524 (518 Foothills): "Another report about exits down and black squares etc"
- FIX.518 (ways down into instances): "All are replaced by default rocks and a black circle standing vertically."

**arrives at the wrong place or flickers**
- MAPEDIT.924 (4732): "when going down in this room, the char goes into the lower room, but from its SOUTHERN exit leading into it from above"
- MAPEDIT.270 (1983): "exit down is flickering"
- FIX.387 (1983 (of MAPEDIT.270)): "exit down is flickering"
- MAPEDIT.535 (12892): "When in upper room, the north down room is a blue square, flickering a bit"
- MAPEDIT.405 (11251): "down leads also to the water"
- FIX.379 (11251 (of MAPEDIT.405)): "down also leads to water"
- MAPEDIT.235 (113715): "you jump down into the room 113711"

**no way drawn or no opening**
- MAPEDIT.767 (12335): "exit down is not drawn"
- MAPEDIT.740 (5425): "in the rooms there are no openings towards the stairs direction. We had this solved once!"
- MAPEDIT.741 (5424): "eastern stair is a secret and needs a doorleaf"
- MAPEDIT.742 (5426): "same thing with the stair E U"
- FIX.430 (12926): "no real opening, no doorway downwards"

**wrong kind (ladder, stairs, rope, ring of stones, tree)**
- MAPEDIT.796 (15242): "the ladder placed in this room is broken, totally. Needs fixing"
- MAPEDIT.683 (5047): "We likely need a better UP exit ladder or stair for such places."
- MAPEDIT.729 (5047): "the stair is specified - cracked stair with missing steps."
- MAPEDIT.344 (17445): "in this rooms there are circles of stones marking exits down."
- MAPEDIT.262 (112597): "this is rangers home IN A TREE, not a cave. exit is up"
- MAPEDIT.211 (1119): "ticket for a better model for this up the tree room type"
- FIX.371 (8551 Below a Ledge): "the up exit is totally unbelievable"
- FIX.377 (110245 (of MAPEDIT.348)): "the zig goes up, the zag returns the same way"
- MAPEDIT.348 (110245): "the ledge up, the zigzag is broken."
- FEAT.186 (trail west of NOC): "it just looks unlikely to walk a level exit that falls three storeys"

**also under it**
- FIX.232 (open country): "stand proud of or sunk in the drawn ground"

Considered and left out (not about a way down or up): FIX.492 (15257 Redhorn Pass north, "looserocks": a secret way north behind a heap of rocks, a level exit); MAPEDIT.931 (4655: "make it an instance and place this broken numenorean watchtower icon here", an instance icon, not an exit).

## Map-edit package 2026-12-21

- S3: 5424 west and the hidden stair east (MAPEDIT.741, "eastern stair is a secret and needs a doorleaf"); 5426 east (MAPEDIT.742, "same thing with the stair E U").
- S2: 5587 north (MAPEDIT.1173, "exit north may be a normal stair going north up here"). It meets 5630 one storey up already; only the look of the way is missing.

Capture lines: `mapedit741:5424:side:west`, `mapedit742:5426:side:east`, `mapedit1173:5587:side:north`

## Map-edit audit 2026-12-22

MAPEDIT.1285 stands in the "Fix now" list. The user, 2026-12-01, room 14532: "still flickering". The plate that complaint was about is no longer drawn in the current data. The way down from 14532 is a ground way now: a ladder on the face of the land and an arrow. `way_builder.gd:6-8,18` lays no well, dark bottom or lip there. This is read from the data and the code, not seen in a picture. Take the capture below, move the camera slowly, and close 1285 if nothing shimmers. If it still does, the cause is a new one: two surfaces other than the old plate. A leftover of the same family, read in code: at a square opening the lip and the kerb stand at height 0 and do not follow tilted land (`room_ways_builder.gd` `lining()` and `stair_edge()`; `way_mouth.gd:286-287`). Round openings follow the land. This is the second half of FIX.796's step 4 ("lay the lip on GroundHeight.at()"), recorded there as not started, and FIX.796 is done, so it has no open owner. The lip is a raised box, so expect it half buried or floating rather than flickering. At most 222 holes down in rooms with a tilted or level surface plate can be affected; how many of them are square is not counted. Steepest plates to look at first: 8572, 8224, 8475, 16333, 8099, 112197, 7451, 115377. Acceptance: a made-up room on land tilted 0.4 with a square hole has every lip corner on the land; a level room keeps its present lip. Capture lines: `slope-down:14532:orbit:90:0.6:26`

## 2027-01-01 · Fittings first, layout trials, then selection across the map

User: “Before that study the actual connections and fittings themself.” Review all ways, placement, model quality and variation. “Important remark, if the 3xit is secret, we got to have proper, simple way to cover AND uncover the exit in real game.” Check discovery separately from door state. Test corner ownership with and without a visible separator. Then compare instance shifts with supported stacks. User: “About randomly picked rope, do this as second step after the one before. Go over all exits, over all fittings we have in the game and pick the best possible based on circumstances.” Proposal and static screen in indemma-knowledge findings/vertical-0101 @ afc21138, studies/vertical-2027-01-01/proposal.md. Pilot 7807–7812 mountain trail, kiln bank and kiln shaft. Rectangle checks only. The visual review and map-wide selection remain open.

## 2027-01-01 · Claude fittings and layout study

Claude API study saved in indemma-knowledge findings/vertical-0101 @ 7e317ab0, studies/vertical-2027-01-01/api.md, gallery.html and register.html. All 13 tagged imported way meshes reviewed from source geometry, 351 small-instance layouts screened, 2,581 edge recommendations checked for coverage, 527 secret-cover suggestions. Kiln trial needs the iron door clear of the seam. Existing WorldTerrain discovery invalidation confirmed in code. Keep ticket open for in-game fit and concealment checks. No bake or game change.

## 2027-01-01 · Northern corners and camera visibility

User: “Most oftne players see the room fro man angle, likely south to north. So exits hidden in the southern part are not as visible and connection are prefert to gravitate to the norther corners”. Prefer a visible NW or NE corner among valid placements with unambiguous ownership. Check the final approach and descending lip from the oblique south-to-north play view after clearance and support adjustments, including cutaway. Preserve explicit direction and secret concealment. The default already tries NW for down and NE for up. Updated proposal in indemma-knowledge findings/vertical-0101 @ 8e0ccc60.

## 2027-01-01 · Connector atlas and paired opening trials

Private knowledge findings/vertical-0101 @ 64545f31, studies/vertical-2027-01-01. See atlas.html (16 proposals), catalogue.html, outdoors.md and paired.md. Tested paired.py on 386 ordinary pairs. Pilot 17716–17717 ladder text NW vs east support and 118092–118093 stairs separate expanded boxes by 0.369 plan units. Paper trials only. Check both landings, apertures and closed skins before new assets, layout changes or global fitting picks. No game change, Godot run or bake.

## 2027-01-01 · Pilot implementation

User “Sounds good, go ahead with the paired placement and opening catalogue. Start with the barn and logging shed and show me the before and after in Godot.” Pilot before kiln, existing assets, same views of both rooms per pair, isolate from release bake. Codex workers implement, lead reviews and architects.

## 2027-01-01 · Barn and logging shed Godot pilot

Pilot on feat/vertical-pair-0101 @ 14a8efc22f. Private knowledge findings/vertical-0101 @ 91f0db75, studies/vertical-2027-01-01/comparison.html and pilot.md. 316 Python tests passed, uncached way_records_smoke passed, two reviews before Godot. Matched real room captures show one NW barn ladder and aligned hayloft and shed attic apertures. Staged ways plus fresh upper floor construction, no release bake. Open follow-up: ceiling shaft has a visible cap from below, miniature stair pitch ~55°, verify fresh baked tiles and motion before rollout. First look for user. No landing requested.

## 2027-01-01 · Five paired openings and upper landings

Paired indoor section trial at feat/vertical-pair-0101 @ a73b509f9e. Timber recesses at the upper floor cut, miniature stair pitch and lip, approach checks and bounded landing turn. Private study findings/vertical-0101 @ c85f3633, studies/vertical-2027-01-01/sections.html and sections.md. 32 Godot captures across five pairs. Verified constructed openings on both pilots, synthetic cottage discovery, shut, open, reclose and reset. Direct approach crosses 139 of 163 measured stair cuts, none of 88 ladders. Eleven Python catalogue tests and four uncached Godot suites passed. Keep open for layout trial, blocked approaches, real motion, lining, winding stair and secret art, fresh baked tiles and first look before landing. No release bake or full gate for this pilot.

## Independent review 2027-01-02 · a73b509f9e · Fable review of the review round 0102 (fresh read-only agent)

- reviewer: Fable review of the review round 0102 (fresh read-only agent)
- model: Fable 5.2
- day: 2027-01-02
- sha: a73b509f9e
- verdict: hold
- remaining: S2 rules page and its ADR are not written (ADR 0506 still open; the rule in fact is bake/ways/kinds.py derive()); pilots cover 251 of 2,581 pairs, indoor houses only, three pictures fail on sight; the branch does not merge (ceiling_shaft.gd of FEAT.897 owns the shaft) and works in the House kit's ground; an in-memory diff of old against new kind for all pairs; the user's six decisions. Keep the branch as a record, rebuild the half-storey threshold and tools/way_pairs.py on main, drop the rest
- source: <storage>/topics/reviews-0102/fable-272.md
- holders: Fable review of the review round 0102 (fresh read-only agent)
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad

## Decisions by Fable, 2027-01-02

Decided by Fable, 2027-01-02 (this session runs on Fable; the user answered 'Go on' twice to the open question, and the project rule leaves design questions that neither reverse the user's words nor change what is seen to Fable, recorded as Fable's). Source: <storage>/topics/reviews-0102/ fable-272.md. (1) The new ways come first in open country (the hole in the grass of 2026-11-13, rock-cut steps, hidden holes); ways inside houses belong to the House kit's whole-house plan. (2) Fit before variety, by the user's later word of 2027-01-01 ('pick the best possible based on circumstances'): the seed chooses only among equally fitting looks; rope or ladder appear only with words or a ruled support. Acceptance line 3 is rewritten to this. (3) The upper end between rooms not stacked stays 'just an arrow' (the user, 2026-10-11) until a built cue is shown and liked. (4) The pilot's shared cut is accepted as a pattern; the pale recess and the 56.6 degree stair are not; barn and shed go to the user with their faults named. (5) No room moves inside this ticket; each is a map edit the user asks for. (6) An open secret or hole in a floor follows ADR 0624, dim not black, with lining and ladder in sight. First work: the S2 rules page and its ADR, then the in-memory diff for all 2,581 pairs.

## 2027-01-02 · Logging shed stair comparison

Logging Shed 118092 to attic 118093. Private knowledge findings/vertical-0101 @ 854a416a studies/vertical-2027-01-02/index.html. Four matched Godot views per stair plus attic. Prefer 8.00 straight with log2 moved clear. Half-turn needs 41% more ceiling opening. Revised straight eye frame room-ready flag false, upper 800 rows SSIM 0.99979 against settled trial. Visual only on archived pilot a73b509f9e. No bake, landing or movement changes.

## 2027-01-02 · House Kit and Moria handoff

User: “Looks great, continue. Align with moria and house kit workers! They might be able to integrate your work right now”. Private knowledge findings/vertical-0101 @9d36892b studies/vertical-2027-01-02/integration.md and precheck.py. House Kit Rivendell owns the decision after house-precheck lands and Combe parent split analysis finishes (861264581389). Delivered rectangles, clear approaches and door constraints cfe8ad96e969. In-memory ways_of and ends_held at c625f2ff3c passed unlined bounds, no real house form checked. Moria handoff 2ed36072f8f0 and 5914f07bc2dd preserves authored routes. No Walker overlap, no game edits, no bake. Keep archived pilot out of main.

## 2027-01-02 · Moria stair measurements

Moria requested the surviving two flights for architectural acceptance (c9353a248936). Delivered e4248df9acb5, storage/moria-m4/landed26/vertical/README.md. Four placed meshes at c625f2ff3c / world 799b9b7677. Centred body passes both directions. Single-file transfer starts losing outside support at 0.80 m. Keep arch soffit, 2.043 m minimum over interpolated route. No shared geometry or lane changes.
