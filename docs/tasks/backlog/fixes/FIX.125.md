---
id: "FIX.125"
kind: "fix"
status: "superseded"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.125"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2794-2811"
closed: "2026-10-29"
---

# FIX.125 Up/down rooms in the open drawn flat, and the castle tower side by side

## Current triage

Vertical ways packages landed, including indoor closeout, but golden queue still has unresolved pairs; use current golden not old counts.

Evidence: ["TODO.md:2794 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2794–2811

- **FIX.125 Up/down rooms in the open drawn flat, and the castle tower side by side** (F H · U H · I H · C L) *the
  user, 2026-10-09*: 7027 Bruinen River Bluff over 7051 Edge of the Moors, 6465 A Sloping Trail over 6464 On a Bending
  Trail (5998 beside them, no up/down), the castle yard 5047, walls 5046 and tower 5045 (XML ids, adra.xml). Causes
  (found 2026-10-09): the place readings' storey and elevation are read by no code; 7027/7051 is consumed by the land
  bake with the upper room baked 0.59 LOWER (relief 13.06 vs 13.65); CITY/ROAD+CITY/ROAD pairs are classed "built" in
  MapElevation.classify() and left for a local space that does not exist outdoors; the tower was rejected by hand
  (spaces.json tower:mume:15159112, 2026-09-30). The user's answers, 2026-10-09:
  - "Z movements have highest priority for checks": an up/down exit is the biggest hint that something differs; it
    must trigger more checks and raise the renderer's awareness. Every pair of this kind found and handled
    automatically, and kept from breaking afterwards (a map-wide check: the upper room drawn above the lower).
  - The look: `---\___ | --higher here--\-----`, the rooms separated by a vertical wall or a very steep side, with a
    ladder, stairs or a slope placed there, whichever fits the room's words.
  - Outdoor ROAD+ROAD pairs outside towns and walls are terrain, not "built" (agreed).
  - The readings' storey/elevation applied ("YES. DO THAT ... we already have tooling to apply it"; see Y.1, "turn them
    on everywhere", 2026-10-04).
  - "The tower must be a tower": the yard, walls and tower stacked; an instance is fine.
  - Package 2 (indoor storeys): closed, nothing left to wire. 225 pairs all in spaces, cellars or caves; the 18 tree
    stacks were not landed (trees already raised in place); branch readings-p2-stacks kept for reference.

## Handoff

### 2026-10-15, night-ways (branch night/ways): the queue as it stands, no change

The named cases are held always and pass (tests/vertical_ways_smoke.gd, run tonight with --queue: 7027 over 7051,
6465 over 6464, the castle's tower 5045 over 5046 over 5047). Its golden queue (tests/golden/vertical_ways.json)
holds 253 pairs: beside 239, storeys 7, far 5, same_cell 1, cellar 1 (log: storage/night-2026-10-15/ways/vq.log).
The small categories, read tonight:
- same_cell: Under the Barn (3141) up to Barn (3143), rise 0.00: the cellar is in another space
  (patch:mume:4335860) than its barn (house:mume:10489673), both drawn at one floor in one cell. Written up in
  FIX.95 with a proposed hand entry.
- cellar: Long Winding Stairwell (102658) up to Durin's Hall (102655), rise 0.00, left for a local space that does
  not stack it (FIX.52's open question on Durin's Hall over its stairwell group).
- storeys, the wrong way round inside a rule space: Bottom of a Chasm 111539 up to Slippery Ledge 111540 (-9.20,
  patch:mume:7602225), Forsaken Council Chamber 13324 up to Sheared Observatory 13322 (-4.60, patch:mume:648794), The
  Sacrifice Hall 17481 up to On the Top of the Hill 17391 (-4.60, patch:mume:15856662); and too flat: 37868 up to
  37866 and 38016 up to 38017 (1.60, patch:mume:1399634), Blue Mountains 543 up to Above a Mine Entrance 744
  (-0.72, the world), 102491 up to 98502 (0.09, the world). The patches' storeys come from Storeys.storey_level()
  (tools/found_gd/layout/storeys.gd:274): its bounds keep a way up from landing under the room it leaves for the first way, but a
  storey reached by several ways votes, and these probably lost the vote (not traced tonight). Changing it moves whole storeys and needs a found refresh.
- far: 8020 -> 101335 (11 cells), 113256 -> 112516 (8), 113306 -> 113229 and 113241 -> 113236 (4), 11580 -> 11584 (6):
  rooms of one frame far apart on one level, a placement (FIX.52-like) question.
- beside (239): rooms side by side with a way up between them that no facing ledge carries; the bulk of the record,
  layout work by area.
Too big for a night worker and layout-heavy (each change moves rooms or storeys and needs the found layer refreshed);
kept open.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §2): superseded; one class: a room up stands beside its room; merged into FEAT.74
