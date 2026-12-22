---
id: "MAPEDIT.18"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.18"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "770-803"
closed: "2026-10-16"
---

# MAPEDIT.18 End of the Worn Trail: things hanging in the air, the tower sunk and small beside the stables

## Current triage

Tower/hanging props partially fixed; unsupported hanging bodies and tower terrain/foot presentation remain.

Evidence: ["TODO.md:770 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 770–803

- **MAPEDIT.18 End of the Worn Trail: things hanging in the air, the tower sunk and small beside the stables** *the
  user, 2026-10-08, from a screenshot at End of the Worn Trail (87, mume:5213486)*: "A few issues. Hanging items
  (torch, stone blocks) on the left side, previous room, i think. And huuuge building for the stables next to a small
  icon of the tower, which somehow dropped down quite a bit. And also there are hanging objects on the right side,
  above the castle. I would Raise the level of the room with the tower." Later the same day: "The dark tower may be
  zoomed a bit, for sure. THe room is like a mountain" (read as: the tower larger, its place standing high; the
  words "dark tower" may as well mean MAPEDIT.16's dark keep: **ask the user which**).
  Built 2026-10-08 (branches worn-trail, tower-sizes): hanging props fixed, castle tower floaters dropped, tower anchored, dark keep scaled, wall-less props stand by themselves; history in docs/history/todo-done-2026-10.md
  mapedit_block_smoke. **Open:** a hanged body, a torch or ivy with no wall is now not drawn at all (A Hangman's
  Gallows, 10965, lost its body): they want a thing of their own to hang from (a gibbet, a post, a tree).
  bound. The lister names parts that touch nothing in 79 more of the 783 one-mesh models; none of those was looked at.
  **Open, for the user's eye:** the foot is a plain grey block with straight edges, the footprint's ground shows as a
  cone against its east face and the trail's soil skirt as tan faces at its corner: the land itself should be the
  mountain (a bake that lays the land of (34,-45) and the cells east, north and south of it at the trail's level, and
  tools/world_bake.py's seat rule honouring `stands`), then the foot goes. The stables' north side still stands on a
  bare face 10 over the river. found.json was not refreshed, and whether the entry's two new fields make it stale
  was not checked.

  **Follow-ups on the branch `tower-sizes`, 2026-10-08 evening (pictures: captures-2026-10-08/walls/TOWER-SIZES-*):**
  - *The later note was about the Barracks' dark keep* (the user: "I mean the dark tower is too big atthe moment. Its
    door looks like room. It might be just scaled down a bit"): MAPEDIT.16 item 2, `tallest` 40 to 30. On its 48 x 48
    place, wall paintings 2, carved reliefs 2, chains 1: nothing fits them without a wall). All from pieces that
    exist; no gallows piece exists, so the gibbet is built from boxes: **a Meshy gallows and a torch on a post would
    be better** (the brazier is 0.36 tall, the ivy clump reads as a small plant, the banner post is dark and its
    banner hardly shows).
  - *The rock foot under the Worn Trail tower, a proposal:* draw it as RockMass draws a cave's cap instead of a
    block: a height field over the cell and a margin round it on RockMass's 1.6 grid, level at the trail's floor
    under the model and the strip to the trail, falling outside that by RockMass.flank() to the land's own heights
    (land_between()), its foot wandering with the noise and sunk 0.7, in vertex colours with turf on the flatter
    parts and RockMass's boulders at the toe; the footprint's own ground is then not drawn under it. That needs a
    flat-topped style in RockMass (it now always rises to a crown over the cells). The other way is the land itself:
    a bake laying (34,-45) and the cells round it at the trail's level, with world_bake.py honouring `stands`.

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

Status then: open. Skipped in this batch: both remainders are outside a small overlay edit. (1) A hanged body, a torch or ivy with no
wall (A Hangman's Gallows, 10965) want something of their own to hang from (a gibbet/post): a prop asset and the props
rules (data/props/rules.json, night worker 'props' tonight); the record already asks for a Meshy gallows and a torch on
a post. (2) The Worn Trail tower's plain grey foot and the stables' north side on a bare face 10 over the river want
the land at (34,-45) and round it laid at the trail's level: a bake with tools/world_bake.py honouring `stands` (or
RockMass's flat-topped style, code). Neither is a hand overlay line. See also FIX.76 (open).

### 2026-10-15 the user's answers (session mume-cf)

(1) A Hangman's Gallows (10965) and wall-less torches: generate a Meshy gallows and a torch on a post (option a; Meshy credits approved for these two). (2) the tower's foot: in the bake-mapedits batch.

### 2026-10-15 build-mapedits (batch build-mapedits; item (1) only, item (2) is the bake-mapedits batch's)

Item (1) built on branch `worktree-agent-a0cd8211bbff406ad`; needs-verification for that item (the status line is left
to the bake batch, which holds this record for item (2)).
- **No Meshy credits spent**: the gallows and the torch on a post the user approved were already generated on
  2026-10-09 (the models night, Meshy kit night-generated: `night_gallows`, `night_torch_post`, also `night_gibbet`;
  data/props/meshy_kits/night-generated.json, provenance there), which this record had not caught up with. Blender
  stills of both looked at: a plank platform with steps, post, beam, brace and an empty noose; a torch in an iron
  basket on a post in stones. Making them again would have bought the same thing.
- **The hanged body hangs from the gallows**: a new rules key, a kind's `carries` (data/props/rules.json `gallows`;
  MapProps.carried() in src/runtime/rooms/map_props.gd): where a room lists a gallows and a hanged body, the body is drawn in
  the gallows' noose (procedural `hanged_body`: the body without its own rope, at 0.8, its feet 0.3 over the
  platform; the noose measured in Blender) and is not drawn on a gibbet or at a wall; the noose the words name
  (10965's reading `rope:hanging`, "A rotting noose", "on the gallows") is the model's and stands nowhere else. The
  gallows is 4.6 tall (3.6), stands in a quadrant of the room (at the edge it stood in 10965's hedge), turned square
  to the sides (`square`, new) with the noose towards the middle. Elsewhere a hanged body with no wall keeps its gibbet.
- **A torch with no wall stands on its post**: already so since 2026-10-09 (`torch`'s `standing`, night_torch_post);
  confirmed at the Marble Staircase (86): MAPEDIT18-86-torch-after.png.
- Pictures (off-screen, xvfb, Forward+, shipped layers, noon; /home/aza/mume/captures-2026-10-15/build/):
  MAPEDIT18-10965-play-{before,after} (before: a caged gibbet in the north hedge; after: the gallows with the body),
  MAPEDIT18-10965-eyes-{before,after}, MAPEDIT18-10965-gallows-after (first person, bearing 135: the body in the
  noose over the platform), MAPEDIT18-10965-gallows-close-after, MAPEDIT18-86-torch-after.
- Still to see: the gallows' far corner reaches into 10965's east hedge (a quadrant slot is 4.7 out); the body is a
  plain built figure, as the gibbet's was.
- Checks: tests/props_smoke.gd's 10965 check now asks for the body carried by a gallows standing on the ground.
- Undo: revert the `gallows` entry in data/props/rules.json, the carried()/`square` hunks in map_props.gd and
  `hanged_body` in object_view.gd.

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

Land part (2) only (part (1), the hanged body at 10965, goes to the user). Nothing for the bake to add: the tower's
cell (34,-45) already stands at the trail's level since the bake of 2026-10-10 (`stands: anchor` honoured), and the
cells east and north of it are The Nan Duin (264, 262: river rooms, which must lie under their banks) and the one south
is Worn Trail (89, a walked room at 24.1): raising them would be a measure of our own, not the user's ("I would Raise
the level of the room with the tower"). What remains is the client's: the tower's plain grey straight-edged foot and
the stables' north face over the river (RockMass flat-topped style, FIX.76). Pictures: MAPEDIT.18-87-play,
-87-from-east (before/after; no change at the tower).

### 2026-10-15 the user's look (session mume-cf)

A Hangman's Gallows (10965): "great gallows, but can we get actual corpses?": the gallows is accepted; the hanged body (a plain procedural dummy) should be a real corpse model (in work). Marble Staircase (86), the torch on its post: "86 nice, fixed". Left: the corpse; the Worn Trail tower's foot (FIX.76).

### 2026-10-16 corpse-icemound (branch `corpse-icemound`; with FIX.217)

Status then: needs-verification (the user's eye at 10965). Item (2), the Worn Trail tower's foot, stays with the bake batch
(FIX.76).
- **A real corpse in the noose.** Nothing in the catalogues was one (the Meshy ghoul and skeleton are rigged mobs
  standing, the dungeon's skeleton heap lies on the floor, the packs' zombies are Standout 7 bodies), so it was
  generated with Meshy (approved that day): a picture (nano-banana, 3 credits; library `things/props/hanged-corpse`;
  a first prompt naming a hanged man and a noose round the neck was refused by the picture model's safety check, no
  credits taken), image-to-3D meshy-t2 (15; job storage/meshy/props-night/hanged-corpse). The peg Meshy put on the
  rope's top was cut away (`tools/blender/cut_above.py --above 0.88`, new). Installed as `mapedit_hanged_corpse`
  (assets/props/meshy-mapedits/Hanged_Corpse.glb, 2,432 triangles; kit data/props/meshy_kits/mapedits-generated.json,
  provenance `meshy-mapedits-generated-2026-10-15`): a gaunt grey man in a ragged dark tunic and patched breeches,
  a hood, limp arms, head bowed, a noose round his neck and its rope over his head.
- **Wired** (data/props/rules.json): the gallows' `carries` `hanged` is the corpse, 1.65 tall with its rope, at the
  measured noose (dx 0.37, dz 1.11), its feet 1.0 up, 0.1 over the platform's top (0.196 of 4.6), its own noose in
  the gallows' loop. The gibbet (`hanged`'s `standing`) holds the same corpse in its cage (1.25, dy 0.62, dz 0.6; the
  cage measured at 0.17 to 0.55 of the gibbet's 3.4). At a wall: the corpse (1.75, feet 0.85 up) under the old rope
  (procedural `hanged_rope`, src/runtime/bodies/object_view.gd; `hanged_body` is gone).
- **Pictures** (off screen, xvfb, Forward+, shipped layers, noon), /home/aza/mume/captures-2026-10-15/corpse-ice/:
  before/MAPEDIT18-10965-eyes and -play (the grey dummy); after/MAPEDIT18-10965-eyes (first person, bearing 135: the
  corpse in the noose, head bowed, feet just over the platform), -play, -close. Looked at: it hangs in the noose and
  nothing floats. The corpse is dark against the hedge and smaller than a standing figure (1.48 to the top of its
  head). Not pictured: a gibbet room and a wall-hung body (tests/orcish_set_smoke.gd holds both to the model).
- **Checks**: tests/orcish_set_smoke.gd (the corpse in the cage, at a wall, and in the gallows' noose with its feet
  0.03 to 0.4 over the platform); props_smoke (10965 carried). The gate is in FIX.217's handoff.
- **Undo**: revert the `hanged` and `gallows` hunks of data/props/rules.json and the `hanged_rope` hunk of
  object_view.gd; the kit's files can stay as unassigned pieces.

### 2026-10-16 the user's look

"MAPEDIT.18 and FIX.217 both look good to me." Done.
