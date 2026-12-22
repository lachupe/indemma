---
id: "MAPEDIT.45"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.45"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.45 — NOC round 2: the user's walk of the baked block (collected, processed at once on the user's word)

## Request

Request: the user's walk of the Misty block after MAPEDIT.35/36 were baked (5f73b38c4), 2026-10-16: "I guess put all
my remarks together and process at once when i say so." Collected here; nothing is done until the user says so, then
one batch: cells first, then one re-read and bake (docs/tasks/misty-block-ship/reproduce.sh, deleted: git log --diff-filter=D -- docs/tasks/misty-block-ship/reproduce.sh).

1. A Sloping Bridge 8088, its way down (FEAT.15 a, the user 2026-10-07 and again 2026-10-16 with a picture: "I had a
   request to fix this bridge down exit ... Why dont we do it with all the noc changes?"; "And do the river fix with
   it too"). Today: 8088 at (439,-52); the way down 8088 -> Ledge 8207 (439,-53, a full room south of the bridge,
   drawn as a rock block with a stair) -> On a River 8194 (440,-53); the river 8079 -> 8080 (439,-51) -> 8194 by an
   arrow -> 8195 (441.5,-53), round the bridge, not under it. To do: the river under the bridge (8194 one west, at
   river level under 8088, as FIX.159's rope bridge over the Sloping Ravine: a river room under a bridge on its course,
   rule L-2b); the Ledge "should take less place and be placed higher" (a half cell between bridge and water); 8080
   meets 8194 without the arrow; "the water should flow, it should be visibly under the bridge".
2. Mountain Peak 8220 (FEAT.15 b, 2026-10-07): "may be moved west, to be above the up/down connection" (its way down
   to 8219; 8221 between), "the peaks must be smaller then the rooms below".
3. The climb from Dangerous Climb 8264 to At the Top 116257 (MAPEDIT.19 C, built 2026-10-16), the user with a picture:
   "This cliff looks broken atm. May be we need a new way of stairs for this very steep climbs? May be it shouldn't be
   that high? Or is it the highest point?" Measured on main (tools/arrow_census.gd, storage/noc-shift/census_baked.json):
   8264 114.9, 116255 117.4, 116256 143.1, 116257 147.7: 25.7 of the 33 rise between 116255 and 116256, half a cell
   apart (the long ladder against a sheer face). Not the block's highest: Mountain Summit 8670 167.2, Mountain Peaks
   8233/8223 163.2, 8220 161.1. Options: spread the rise evenly over the three steps (about 11 each); a lower top;
   a way look for very steep climbs (steps cut in the rock or a ledge path winding round, not one ladder).
   The user, 2026-10-16, after reading the texts: "Though the desc fully suggests, the peak is much higher above. So the
   room should be down below and peak higher." So: 8264 down at the trail (about 104, by Trail 8265 103.4 and Bend in
   the Trail 8269 110.8: "at the bottom of a huge mountain ... the white peak" far above), At the Top much higher (about
   160-165, beside the block's summits 161-167), the rise even over 116255 and 116256. About 60 over a cell and a half:
   the steep-climb way look (steps in the rock or a path winding round the peak) is part of this item, not an option.
   Then the user: "So we also dont need to go that high either." So: At the Top about where it stands (145-148), 8264
   down to the trail (about 104): a rise of about 43, about 14 a step over 116255 and 116256.
4. Not a map edit (a FIX of its own when processed): the room panel at At the Top 116257 showed its name and number
   with Dangerous Climb 8264's description ("You are standing at the bottom of a huge mountain ..."), the user 2026-10-16
   with a picture, MMapper disconnected: "The room name says At the top. But desc states you are at the bottom ... I
   think we go with the peak?" The map's own text for 116257 is "You have finally reached the top! ..." (116255 and
   116256 have their own too): the panel kept the room before's description while the name changed. Check headless:
   walk 8264 -> 116257 offline and compare the panel's name and description. The peak stays the peak.

5. A Crude Camp 8236 (the user, 2026-10-16, with a picture: "Doesn't look pretty. I guess it could be a miniature squeezed
   in the room west of it, not disturbing the landscape."). Its one way is west to 8211 (447,-53); MAPEDIT.36's first
   pass squeezed it into the north half of (448,-53) with Mountain Peak 8216 in the south half, drawn as a block on the
   slope. To do: a miniature (a camp, icon or small model) inside 8211's cell, entered from 8211 by its east side; 8216
   back to the whole cell (448,-53).

6. The line of 8258 sunk into a gorge (the user, 2026-10-16, with a picture at 8258: "this is not how it should look like.
   The trail room i Am in should be up there with other rooms. on the same level as 8254. and the same applies for most
   rooms reachable from 8254 with normal east west etc. At least in the next vicinity."). Cause (census_baked.json):
   MAPEDIT.36 put 8258, 8259, 8260 in the south halves of (450..452,-52) under the lake's north halves (8489, 8488,
   8487); the client reads the land a cell at a time, so they stand at the lake's 92-94 while 8254 and 8255 stand at
   119 and 118 and 8238 at 122. To do here: 8258-8260 whole cells at the trail's level, the lake into cells of its own
   further north (squeezed among its own rooms at the lake's level). Check every room reached from 8254 by a compass
   way nearby stands within a step of it. The general fix (rooms in part of a cell standing on their own land, client and
   bake, MAPEDIT.19's blocker) is its own ticket. The panel here showed 8258 with another room's text ("The river to the
   north must have dug this alcove ..."; 8258's own: "A large sheet of rock from the south overhangs this area ..."):
   item 4 again, not tied to one room.
   The user, then: "The lake rooms should be down below, at the bottom. This 8487 and two rooms to the west." So the
   lake (8487, 8488, 8489) stays low, at the bottom (today's 92-94 or lower), below the trail's 119; only 8258-8260 go
   up to the trail. "Also I think making 8490 part of the instance with 8491 is a nice idea": Beneath the Trail 8490
   (a storey under A Small Sidetrail 8492) goes into the secret cave's space with Under the Mountain 8491, entered
   from the lake 8489 (its south) and from 8492 above (its up), whichever the space's anchor allows; its cell under
   8492 freed.

7. Underground Junction 9216 and Limestone Cave 9217 in Goblin-town (the user, 2026-10-16: "Why are 9216 and 9217
   separated like this? I still dont understand why placement code cannot just join the rooms together"). MMapper:
   (439,-85) and (438,-85), side by side, 9217 west of 9216. Drawn: (439,-85) and (435,-85), by data/overlays/pandora.json
   (area noc; Pandora rooms 14474 at x 800 and 14484 at x 792, both matched "high"): the Pandora map itself draws them
   four cells apart, and the Pandora layer lies over spaces.json, so the fix goes through the placer (tools/pandora_place.py,
   the area's exceptions in data/world/pandora_areas.json), not a hand line. To do: 9217 on 9216's west side. The general
   fix, a join pass, is FEAT (see the ticket filed with this).

8. Narrow Part of the Broken Trail 8436, its way east (the user, 2026-10-16, with a picture: "Not very obvious exit east in
   this room"). 8436 at (463,-51) h 30.6; End of the Broken Trail 8350 east of it was put at (464,-51.5) a cell deep
   (MAPEDIT.36's Broken Trail fix), so half of 8436's east side meets it and the rock by Bend in the Path 17900 (h 46)
   and the Hovel 8346 stands across the other half: the way reads as a wall. To do: 8350 the whole cell (464,-51), its
   side meeting 8436's in full and drawn open (no rock across it); check the cell west of At the Wolf Gate stays free.

9. Trail to the High Pass 8349, its ways (the user, 2026-10-16, with a picture: "Also exit down in the next is really
   strange"). 8349 at (466,-55) h 21.6; its up, End of the Broken Trail 8350, at (464,-51.5) h 34.4, two west and 3.5
   north; its down, Trail to the High Pass 101449, at (466,-57) h 18.6, two south with Small Hill 8352 (17.0) between:
   neither way meets, both drawn as ramps to nowhere. 8349 is the unstable slope ("You have to move very carefully so you
   don't disturb the rocks on the unstable slope ...") linking the Broken Trail down to the High Pass: 8350 (item 8, at
   (464,-51)) -> 8349 -> 101449 as one short descent, 8349 beside 8350 and 101449 close under it.
   The panel showed 8349 with 8436's text ("The trail bends among the fallen rocks ..."): item 4 a third time; it follows
   the walk, so item 4 first.
   The user, then: "I guess 8349 should be at least placed closer to its down room, like west of it." So: 8349 to
   (465,-57), west of 101449 (free; Hidden Valley 8348 is a storey down at (464,-57)); its down a step east, its up to
   8350 the longer climb north.

10. Two houses in the rock by Sharp Bend 8298 (the user, 2026-10-16, with a picture: "This two rooms should be removed. I
   mean two houses in the rock"). The only roofed rooms there (census_baked.json): the Hut (enclosed:mume:11187317,
   17787-17790, the miniature MAPEDIT.35 put in the cell west of End of the Path 8344, drawn as a house at h 61.5 in the
   slope) and the Animal Pen 8343 (INDOORS, sharing (462,-57) with Narrow Gap 8289, roofed at h 60). Taken to be these
   two (to confirm on the user's look). To do: the Hut drawn as a portal (an icon or doorway at the path's end), still
   entered from 8344; the Animal Pen a fenced yard, no roof, no building.

11. A Slag Pit 101262 covered by rock (the user, 2026-10-16, with a picture from Bend in the Trail 8280: "Slag pit is
   covered by rock"). 101262 at (459,-54) h 65.8, south to 8283, down to Goblin-town's Drafty Tunnel 101281; its
   neighbours stand higher (8280 h 72, 8279, 109561), and the rock between the cells is drawn over the pit. To do: the
   pit open from above, a hollow with its rim on the land round it (its way down into Goblin-town a hole in its floor),
   no rock mass over its cell.

12. Bubbling Spring 8306 (the user, 2026-10-16, with a picture: "this room needs a small shift to the north. Sqeeze and a
   water source"). 8306 at (459,-57), its one way north to Rocky Path 8293 (459,-56). To do: 8306 the south half of
   8293's cell (8293 the north half), at 8293's level; the spring and its little pond drawn ("The water bubbles merrily
   from a crack in the rocks and flows into a little pond ... the pool never seems to get any fuller"): a water source
   at the rocks and a small still pond, no stream leaving it.

Rooms / stable keys: per item above.
Expected result: per item; the user looks after the batch's bake.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

### 2026-10-16 the coordinator: processed (the user: "Fix what i mentioned here")

Cells and spaces by hand (tools/place_by_hand/noc_mapedit38.json; the Pandora move in data/world/pandora_areas.json, the
pen's sky and the spring in data/overlays/readings.json, the climb's prominence in data/world/relief_hand.json), then the
block re-read and baked (reproduce.sh, step 8 the found pass on the land). Heights after (census): the climb 8264 107.5,
116255 121.3, 116256 140.4, At the Top 145.0; the line of 8258 121-124 with 8254 at 119; the lake 63.9-65.1, one level;
the bridge's deck 111.7, its river a storey under it, the Ledge beside it.
1 done: 8194 a storey under A Sloping Bridge in its cell (a hand `over` needs the room under unmoved, and the bridge stays
  for its ways west and east), 8080 meeting it; 8195 on east by the bend (a path); the Ledge the west half south of the
  bridge. 2 done: 8220 at (446,-58) by its way down 8219 (its way west to 8221 a path). 3 done: a cell a step (steps 14,
  19, 5); the steep-climb look not built. 4 done: FIX.225. 5 done: house:hand:crude-camp, a miniature in 8211's cell.
6 done: 8258-8260 whole cells at the trail, the lake its own cells low, 8490 NOT in the secret cave after all: its words are
  of an open stony shore ("beneath some thorny bushes, you find a stony shore ... A small dark entrance to a cave"), and
  the cave's stored place reading holds only Under the Mountain; 8490 the shore a storey under 8492, the cave entered
  from it as the rules have it (the user to confirm), 8492/8493 halves, 8482/8483 west/east halves.
7 done: 9217 at (438,-85) by `place.moves` (it alone). 8 done: 8350 (464,-51). 9 done: 8349 (465,-57); its up to 8350 an
  arrow. 10 done: the Hut a portal; the Animal Pen sky open. 11 not done: the slag pit under rock is drawing code.
12 done: 8306 the south half of 8293's cell, the spring prop.
Left for the user (needs-verification, the walk). Open: 11, the steep-climb look (3), and the land as a whole (the height audit:
155 plain ways more than a storey apart, of them about 10 peak rooms raised three storeys as blocks; the user to decide).

### 2026-10-16 round 4 (the user's look at round 3)

The bridge: 8195 a cell and a half from under it ("could be 1.5"); the deck +7.0 over its cell's land, at its banks
(8087 114.7, 8199 116.9; it stood 107.9, below them: "the bridge is lower then it should be"); the Ledge a storey under
8087 in the south half of its cell, between the water (103) and the deck ("the ledge also below water level"). 8237,
8238, 8239 a storey up ("8237 still no higher then the ways down": prominence alone moved them 1.5-2.5). 8223 and its
zone south one west; 8221 and 8222 whole cells ("do not squeeze them"). The Hut hidden (the roof census: its lid,
built over its four rooms, was the "flying houses" by 8349). A Crude Camp roofed by its words. Screenshot at 8464 (a
sheer face on a slope): FEAT.52 B. Baked with FEAT.52's A and B in one bake (branch land-rework).

### 2026-10-16 round 5 (collected; the user's look at 4e7be6ddd)

1. Hidden Valley 8348 (the user: "should be its own instance, with the door to the south"): at (464,-57,-1), its one way
   south to Road through the Lower Pass 8301 (an arrow). To do: a hand space of its own (display portal, a door on
   8301's north side), its room in its own frame.
2. West of End of the Path 8344 (the user: "lack icon / building"): round 4 hid the Hut. To do: a door in the rock west of
   8344 (a portal), with no roof built over the slope (check with tools/roof_census.gd: no lid outside the hut's frame).
3. Left from round 4: the bridge deck 113.8 under its banks (8087 115.9, 8199 118.0): about +3.0 elevation, checked
   against world_surface_smoke's bank test.
4. The waterfall rooms (the user, with a picture at Above a Waterfall 8469: "8469, 8470 are totally broken ... we need
   artificial river and waterfall about where this rooms are. Between the southern trail and northern trail. The river is
   to the west and then the river is to the east. It is in the valley in the middle and we lack and dont have the valley
   ... The two rooms mentioned are probably better be in an instance. they dont fit well, the area is crowded. But we do
   need the river down below right where the rooms are."). Today (census after 4e7be6ddd): Tunnel through a Mountain 8471
   (454,-52.25) h 79 south to Trail through the Mountains 8274 (454,-53) h 88; A Sparkling Spring 8470 (454,-51.75) h 70;
   Above a Waterfall 8469 (455,-51.75) h 66, down to Under the Waterfall 8468 (455,-52.25,-1) h 61; the southern trail
   (8257 100, 8274 88, 8275 80) at y -53, the northern (8481 79, 8480 85) at y -51. To do: 8471, 8470, 8469, 8468 one
   instance entered from 8274 by 8471 (a tunnel mouth); the valley between the two trails cut down at y -52 (x 453-456),
   and a river in it flowing west to east with a waterfall where 8469 stood: water and a fall drawn with no room in it
   (new: the bake's water course along cells, or a hand water strip; FEAT.15 a's "a river strip that is no room").
5. 8237, 8238, 8239 (the user, with pictures from 8237, 8254, 8238, 8258: "Why is the room so small? And when going down
   (the lone long stair looks awful btw) The room completely disappears ... And what is this triangle anyway? Similar thing
   happens with the northern pair"). Cause: round 4 stood them a storey up (z 1, with 8238 +5.2 and 8239 +8.2 elevation);
   the window draws the body's storey and those under it, so from 8254/8258 they are not drawn (the bare mountainside),
   and their ways down cross a storey, drawn as a stair slab (the triangle, the long stair). To do: back on the ground
   storey (z 0), no hand elevation; the land carries them: relief_hand class peak/ridge, high p (8238 "atop one of the
   lower peaks", 8237 "Trail over a Mountain Top"), FEAT.52 A lifting the land to them; their ways down then slopes.
6. At the Top 116257 (the user, with a picture standing on it: "And this is not a room"): drawn as a strip on a steep
   slope, no summit. Cause: FEAT.52 B's tilted plates (tools/world_bake.py tilted_plates()) tilt a room's texels towards a
   neighbour its way leads to by a moderate step; right for a trail, wrong for a top. To do: a peak or top room (relief
   class peak, or its name says top/peak/summit) keeps a flat summit; only the land round it slopes; check every such room
   in the block (8220, 8223, 8250, 8260, 8314, 8231, 116257 ...) stands on a level top.
7. A Small Crossing 8483 in first person (the user, with a picture: "ALso this happens, in FPS"): the eye inside rock, slabs
   and boulders through the view. 8483 is the west half of (453,-51) since this batch (8482 the east half), half a cell
   wide; the rock on its sides (its west way's "boulders", the faces to neighbours on other heights) stands where the eye
   is. To do: give 8483 room (a whole cell, or 8482/8483 north/south halves where their ways allow), and check first person
   in every half-cell room of the block for rock within the eye's reach (a headless test over the eye's spot).
   Then A Narrow Trail 8484 in first person (the user, with a picture: "And this"): the north half of (453,-52), a rock arch
   over the eye and slabs floating round; its words want a gorge ("an extremely narrow trail ... On all sides there are huge
   mountains ... The passage is limited to travel either south or north"). Item 7 widened: once item 4 takes 8468-8471 into
   their instance, the cells beside are free: 8483, 8484, 8485 whole cells in a line north-south, a gorge between rock
   walls (8485 Dead End its south end), no half cells under rock.
8. A Crude Camp 8236 (the user, with a picture: "The orcish camp is now also broken"): since round 4's "roofed" (readings.json
   sky) it stands as a slab raised over the land. To do: take the hand sky out (back to round 2's open miniature in 8211's
   cell, which the user found "placed well"); the rock shelter over it as a drawing of its own, later, not by the sky.
9. The Ledge 8207 (the user, with a picture standing on it: the world gone, the ledge alone in the dark in a ring of rocks:
   "Wtf happened with the ledge? It should be just a ledge under the bridge or s of it."). Cause: round 4 stood it a
   storey under 8087 (z -1); the window draws the body's storey and those under it, so the world above is not drawn. To do:
   the ground storey (z 0), the north half of (439,-53) under the bridge's south edge, a hand elevation of about +4 over its
   cell (between the water, about 109, and the deck, about 114: "slick with spray ... Directly above is a large block of
   granite"); 8195 the south half of (439,-53), so the under-bridge answer holds (its course needs 8195's cell (439,-53)).
   The lesson, for every item: no storey up or down for one outdoor room; heights by the land or a hand elevation.
10. On a River 8195 (the user, with a picture: "This room should be EAST, EAST of the place where it is."): today (439,-53),
   under the bridge's south edge (the under-bridge rule wanted water in line south of the bridge). To do: 8195 at (440,-53)
   (its course on east to 8196), the river under the deck kept by found's stored answer (LayoutLand.stored_under_holds():
   it holds while the rooms exist; reject a found proposal that drops it). Then water lies under the bank 8199's south side,
   which pulls the bank's ground down at the deck's end (world_surface_smoke's bank test, red with 8195 a cell and a half
   in round 4): fix the client's abutment (MapElevation.abutment()) so a bank's ground meets the deck with water beside it.
   The user, then: "Just make THIS room 8194 take both under the bridge space and the south of under the bridge space." So:
   On a River 8194 two cells deep, (439,-52) under the deck and (439,-53) south of it ([439,-52.5], size [1,2]); 8195 at
   (440,-53), east of 8194's south half; the Ledge (item 9) beside the water, not in it. Code: a hand line may say a river
   room lies under a named bridge (today only the rule's own answer is taken: stored_under_holds() refuses a hand-moved
   river, and SpaceNesting.warn_shared_cells() exempts only layout._under); plus the bank abutment fix above.
   The user, then: "Or just draw a fake river under the bridge - i do not care. I just wanted to see water under the bridge."
   So, replacing the above: 8194 stays where the rule stands it (under the deck); 8195 east at (440,-53); the Ledge beside
   the water; and a drawn water strip with no room (the same new piece item 4 needs for the valley's river and fall) under
   the deck, from 8080 on into 8195, so water shows under the bridge whatever the rooms do. No hand-under-bridge code.
11. The climb to At the Top, laid out by the user (2026-10-16: "this room 116257 is nowhere near 'at the top' there is no
   top up from it. Do it like this, we have 3 room space. In the first room, where 8264 is right now, squeeze 8264 and
   116255 into one room space with a ledge in between, like a stair. Next room space, to the east, ledge leading into it,
   two rooms squeezed in 116256 and 116257. The same ledge between them. And the last third room is completely occupied by
   the mentioned peak. Which is i don't know at least 1/3 higher then the lower room."). To do:
   - (445,-51): 8264 the lower half, 116255 the upper half, a hand elevation of about +4.5 on 116255 and a ledge (climb)
     between them;
   - (446,-51): reached from 116255 by a ledge; 116256 the lower half, At the Top 116257 the upper (+4.5), a ledge between;
   - (447,-51): no room; the peak, the land rising there above At the Top by at least a third of the climb (8264 about 102,
     116257 about 133: the summit about 145 or more). New: a hand summit point for the bake (a cell's height with no room
     in it), also for the Grey Mountains' other empty peaks.
   Replaces round 3's layout of the climb.
12. A hole in the land by Steep Trail 123123 (the user, with a picture: "Also a hole in the terrain"): 123123 at (447,-42)
   h 128.4, its way east to 8604, west to Trail End 123122 (121.8); east of it a sheet of ground lifted like an arch with
   nothing under it (a dark void, sky-coloured edges). To do: find the cause (FEAT.52 B's tilted plates against a ledge,
   or a seam between grounds: FIX.93's kin), fix it, and add a headless check for holes in the drawn ground over the block
   (no point of a cell without ground under the sky; the ground's sheets closed where two grounds meet).
13. Zaugurz's entrance at High Ledge 8604 (the user, with a picture standing there: "There i am standing at the entrance to
   zaugurz orcs city. There has to be some icon. Cave, big cave etc"). 8604 (MMapper 445,-38) east to Collapsed Inner Cave
   17927 of cave:mume:4037107 (the Zaugurz caves, 28 rooms), drawn as a long crossing; the space's hand anchor is
   elsewhere (mume:4037107 north, "entered at the bottom of a crack"), so 8604's way in has no mouth. 8604's words: "The
   cliff face to the east has a large door sealing off what appears to be a cave ... A cave opens up to the east". To do:
   the space's anchor on 8604's east side (a big cave mouth with a door, icon cave or a gate model), the crack's way a plain
   way in. Likely with item 12: the hole east of 123123 is next to 8604, where the crossing's line runs through the rock.
   Item 12 again from Angmarian Trail 8657 (445,-42) (the user, with a picture: "This again"): the hole east of 123123, and
   the Zaugurz Outpost's walls along their front standing over a dark gap. The hole check covers the outpost's edge too.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
