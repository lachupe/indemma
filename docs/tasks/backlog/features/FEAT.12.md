---
id: "FEAT.12"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.12"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1129-1160"
closed: "2026-12-12"
---

# FEAT.12 Openings where a way passes through a wall, and their models

## Current triage

Way opening/model work partially landed; kit-specific openings, partial-wall placement and duplicate openings remain.

Evidence: ["TODO.md:1129 (live snapshot 2026-10-12)"]

## The user, 2026-10-17

- On hold (the user, 2026-10-17: "feat 12 and 15 correct", to holding them): the whole way terrain is rendered is being redone on the other machine; start nothing here until that lands, then re-check what is left against it.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1129–1160

- **FEAT.12 Openings where a way passes through a wall, and their models** (F M · U M · I M · C M) *the user,
  2026-10-07*, walking the orc mine and the catacombs: the opening, the stair and the arrows do not line up ("openings
  might be a bit adjusted"; "May be we need some round, cave natural openings?"); 2026-10-08: "Push the way-kit at
  least, and add todo to link them up and test". **Landed 2026-10-08 (cd6deff2, CHANGELOG; `way_kit_smoke` in the
  Landed 2026-10-08 (cd6deff2, 9f543995; branch looks for the colour and way-placement fixes); history in docs/history/todo-done-2026-10.md
  measures all of it (no picture), with a map the orc mine and the catacombs. **Left:**
  (a) seen off screen on 2026-10-08 (captures-2026-10-08, 09-way-kit-*): the stairs stood as dark blue-grey slabs and
  the narrow mouth grey in brown caves. **Done on branch `looks` (2026-10-08):** the rock and stone pieces, a stone
  Still unseen by the user in the game; not looked at: the timbered opening's joints against the walls, the arch
  (no dressed-stone way on today's map shows it) and the backing behind its slits; the loose stones at a ledge's foot
  (`dress_ledge()`) are still the open country's grey;
  (a2) the user, 2026-10-08: "was this mine's central opening fixed? The stairway leads up at the NE corner of the
  lower room, but there is an opening in the middle in the upper room. I'd like to sort such things out first."
  tests/way_placement_smoke.gd). Left: FIX.98 (such a way and the exit's opening are two openings for one way);
  the timbering is still a frame of timber at another wall of a room that has a timbered opening;
  (b) the cleft is drawn nowhere on today's map (every full-storey way in natural rock leads into a mine, or is laid
  along the face), and a storey up it is 1.71 wide at the feet, 0.84 at shoulder height and 0.46 at 1.8: a figure
  squeezes through; say whether to keep it for a full storey, use it for half a storey, or drop it;
  (c) the lintel is drawn nowhere either (no way wider than 2.5 climbs through natural rock);
  (d) the throne is NOT used: the hole in its seat shows from above (and it is an armchair, not "immense"); redo it
  or take a community model (FEAT.13); the scree slope reads as rough steps: redo it too, or leave it to the few
  rooms whose words name loose rock;
  (e) the 14 pictures are not in the picture library's git record: `tools/images/img.py index` on the laptop, where
  storage/meshy/way-kit/library-index.json is;
  (f) not done: a side with a wall kit of its own (dwarven, elven) gets the gap where the way is and no piece; a side
  cut into pieces (a moved or long room) keeps its gap at the piece's middle; a hand's `place` for a plain way on a
  side does not move the gap; the face's notch still reads the room's own way (`MapRoomView.ledge_head()`), so on a
  one-way climb the two copies of the face differ where the wall no longer does; the boulder banks of open country
  (hundreds of ways) have no opening at all and are untouched;
  (g) read in code, not seen (the adviser, 2026-10-08): where a path is laid along the face, the lower room's wall
  pieces stand 1.08 deep in its top lane all along the side but for the gap, as they did before;
  (h) the mine is told by words (`WayOpenings.MINE_WORDS`) because the place reading's masonry lines are not applied.

## The user's verdict (2026-12-12)

> "This is obsolete"

Closed as obsolete.
