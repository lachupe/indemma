---
id: "FEAT.18"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.18"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1198-1250"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.18 Room heights from the text

## Current triage

Room height/sloping work landed in stages; bridge deck seam, ground contact, kit spans/posts and surround continuity remain.

Evidence: ["TODO.md:1198 (live snapshot 2026-10-12)"]

## The user, 2026-10-17

- "We are redoing the whole way terrain is being rendered right now, on the other machine ... entrances heights are being redone." On hold here: the other machine's terrain rework owns it; do not start work on this ticket from this side until that lands.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1198–1250

- **FEAT.18 Room heights from the text** (F M · U H · I M · C M) *the user, 2026-10-08*: "Height likely needs
  adjustment in many places", and of the word search: "Make it more automated, and search for keywords and the check
  the room and surrounding. Add todo for the cloud agent. Also what the agent has to do with the information". Nothing
  records how high a room is inside; every ceiling is drawn at one height. `archive: tasks/cloud-room-heights/ (git tag docs-archive-2026-10-21)`
  (TASK.md; `find_candidates.py`, `check_heights.py`, `propose_heights.py`): the search lists 1,205 roofed rooms in
  1,060 halls (LOW 399, HIGH 303, VAST 280, SHAFT 183, MEASURED 168, OPEN_SKY 32; Moria 248); a cloud session reads
  each hall with its neighbours and the proposals script turns the readings into `ceiling_rise` values, not applied.
  The game needs: the `ceiling_rise` field of the branch `memorials`; a ceiling LOWER than the walls for low rooms and
  crawlways (pressing in first person); no ceiling, only dark, where it is out of sight; tall props no longer cut;
  the stair light and the lantern set against the real height. Three halls are read as examples
  (`rehearsal/`); the share of false matches a class is the cloud session's to count.
  **Step 1 applied 2026-10-08** (the user: "Apply heights, no idea how it would look like. Apply"): the cloud session
  Step 1 applied 2026-10-08; step 2 built (branch heights), seams (moria-seams) and step 3 (heights-three) 2026-10-09; history in docs/history/todo-done-2026-10.md
  **step 2**:
  - *Walls rise with the ceiling.* The walls stay 3.1 m and the ceiling springs from their top, so a high room reads
    as an ordinary room with a steep tent on it, not as a high room; where the neighbour is not raised a black
    slot opens between the wall's top and the raised ceiling (Hall of Lore, Durin's Hall). Pillars keep their height
    and end under nothing.
  - *One vault a hall.* The nine rooms of the Hall of Lore draw a ridge a room with dark steps between; a hall wants
    one vault (or one dome, the Dining Hall's "vaulted dome") over all its rooms.
  - *Timber ceilings ignore the rise* (Bree's Towering Stable: the pictures before and after are the same), and a
    cave's rock ceiling barely shows it (Goblin-town's Great Hall); each kind needs its own tall form.
  - *The play camera shows none of it* (ceilings are hidden from it: 0 pixels differ in all six halls): height has
    to be told there another way (taller walls, a shadow, the camera's distance).
  - *Light.* The lantern's pool does not reach a ceiling 8 to 14 m up: the raised part is near black in first person;
    the stair light and the lantern want setting against the real height.
  - *A room overhead.* 106 rooms of the proposals have one by the map, the cap finds 2 (RectIndex.above() in the
    room's own frame): check the Stairwell (37815, risen 14 m under the Mustering Stairs) against the storey above.
  - Still to draw: a ceiling LOWER than the walls (low 181, crawl 39), no ceiling but dark where it is out of sight
    (78 rooms now drawn 14 m), none where it is open (54), tall props no longer cut.
  **Step 2 built 2026-10-08** (branch `heights`, not landed): (1) *the walls rise*: of a said rise the ceiling's own
  form takes a share (a vault 0.3 of it and 4 at most, the rock 0.45 and 6) and its edge the rest, 4.4 at most under
  rock and 2.4 under a roof's lid (`RoomCeiling.outline_of()`: `lift`, `tops`); `RoomSides.raise_walls()` stacks courses
  of each wall piece and corner post up to it (`MapRoomView.stack_courses()`, the stacking of a wall's foot), a lintel
  wall over a doorway, the plain piece over a detailed one, and every room of a house goes up to its highest room; a
  ceiling comes down as a skirt to a lower one beside it. (2) *One vault a hall*: `ceiling_hall` (the reading's hall
  id) in the layer; rooms of one hall, frame and storey share one profile across the hall's rectangle
  (`hall_of()`, `profile()`), a cave's rooms one dome. (3) *Out of sight*: the 78 rooms carry `ceiling_unseen` in the
  rise's place; their walls go up 4.4 and over them is one flat unlit dark sheet, no form and no light (not "no mesh":
  a sheet closes the view into the rooms beside and the backdrop's lighter tone). (4) *Light*: a spot straight up from
  the middle of each risen room (`MapRoomView.build_vault_fill()`), the carried light's as a way's fill is, or the
  room's lamp's. Pictures: `captures-2026-10-08/heights/step2/`, `sheet2-*.png` (INDEX.md). Still wrong, seen there: a
  kit's banded wall repeats its band up the wall (Bree's stable, the caves' wall pieces in two tiers with a seam); the
  skirt over the way into a lower room is a large blank slab (the Dining Hall); pillars keep their height; the far
  rooms of a long hall stay dim; a rise over 4.4 + 4 is only as high as that (a hundred feet is drawn 12); the play
  camera shows the taller walls and nothing of the vault; low and crawl ceilings (220) and the open ones (54) are
  not drawn.
  `sloping_runs_smoke` holds it on the map as the game lays it. Open: two bridge decks on two heights meet at a step
  nothing draws (Mahal's Wells, 37565 and 37568); corner posts and door leaves stand up to 0.5 off the ground under
  their middle on a slope (30 of 5,550 pieces round six rooms); the surround's ground beside an open-sky room inside
  Moria is lit as outdoors (the pale patch west of Azaghal's Way).
  such a room goes dark with height too. Open: elven, orcish and timber kits have no PLAIN_SPAN (their courses are
  the whole plain wall); corner posts repeat whole; a cave's wall wants a tall piece.

## Refresh 2026-12-22

The hold of 2026-10-17 is over: that rework of the terrain landed long ago and the bake now owns the land's heights. Before any work, check the open points of this record on the current map and file what is left as a bug each.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
