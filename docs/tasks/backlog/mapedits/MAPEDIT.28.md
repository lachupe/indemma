---
id: "MAPEDIT.28"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.28"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "288-299"
closed: "2026-11-02"
---

# MAPEDIT.28 The camp and the Decaying Tower on the Road to Fornost

## Current triage

Camp/tower/gully hand spec landed and found refresh completed; retain game presentation verification.

Evidence: ["TODO.md:288", "git f14da417 2026-10-11", "git f2ec5da1 2026-10-11 found refresh"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 288–299

- **MAPEDIT.28 The camp and the Decaying Tower on the Road to Fornost** *the user, 2026-10-11: "117950 is a tower, some
  small, decayed tower and it should be squeezed into 117943. rooms from 117803 to 117935 should be a miniature. 117815
  and its adjacent rooms, up to 117818 should be just moved where they belong on the map, without the arrow. Then
  everything should fit."* He chose reading C, the camp (not the 9-room chain, not the id range, which holds 83
  Chetwood and Midgewater rooms). **Done 2026-10-11, branch mapedit28-decaying-tower**: one hand spec,
  tools/place_by_hand/mapedit28_decaying_tower.json. The rule's patch:mume:14342778 rejected; the camp's 28 rooms
  are the hand miniature space:mume:6745393 in the one cell (228,-60) east of 117802 (scale 1/7), 117803 walked west
  to 117802 and 117935 (stretched to the camp's east side) walked east to 117818; the tower house:mume:10765055
  stands by hand in the south half of 117943's own cell, 117951 a storey over 117950; Creek Gap and the 7 rooms only
  reachable through it (117816-117818, 117820, 117821, 117952, 117953) stand in the world beside 117814 as their exits
  say. Arrows 2 -> 0, direction failures 2 -> 0 in the area, none new map-wide. Owed: the found refresh (7 entries,
  all explained). Not seen in the game.

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.28.
Pictures: MAPEDIT.28-117802-play, -117802-wide, -117943-play, -117943-wide, -117943-close, -117943-close-e, -117943-tower-s, -117943-tower-n, -117951-play, -117950-play, -117950-side, -117943-eyes, -117942-eyes, -117944-eyes-w, -117814-play, -117815-play.
Reading: the camp miniature (east of 117802) and Creek Gap (117815, beside 117814, no arrow) look right. Looks wrong: the Decaying Tower (house:mume:10765055, 117950 with 117951 over it) is a low, roofless walled square in the camp's south-west corner (-117943-tower-n, -117951-play), not "some small, decayed tower": its rooms are drawn as rooms inside the 1/7 miniature at a 16 x 8 footprint, with no height. Also a long straight dark line across the land from the camp's north-west corner (-117943-tower-s) and tall rock spires against the camp's fence. A tower look needs a design choice (a tower model or a portal icon at that spot, or a different footprint), so nothing was edited.
Status then: open (a real fault needing a choice). No edit; undo: none.

### 2026-10-15 the user's answer, and build2

The user (2026-10-15, through the coordinator, item 14): the Decaying Tower (117950/117951) drawn as a ruined tower
model, "a bit bigger than usual"; an existing ruined-tower asset if one fits, Meshy only if nothing does. While there,
the long straight dark line across the land and the rock spires against the camp fence: fix if small, else record.

Built on branch `build2`:
- **The tower**: house:mume:10765055 is a `miniature` with a `model`, the overgrown watchtower
  (res://assets/town/meshy-mannish/Overgrown_Watchtower.glb: a square stone tower, roofless, its top grassed, ivy,
  rubble and steps to its door, on a rocky mound), the model the `ruined_tower` look already uses for ruined towers
  drawn as portals (EntranceModels). It stands over its two rooms, its door towards North of a Decaying Tower
  (117943), and comes off while the body is in the tower (LocalSpaceRoot.build_shell()). "A bit bigger": its
  footprint is 12 deep (at [0, -10], size [16, 12]) instead of 8, so the model stands half as large again; it reaches
  4 south of 117943's cell. **No Meshy credits spent.** Written in tools/place_by_hand/mapedit28_decaying_tower.json
  and applied with tools/place_by_hand.py (data/overlays/spaces.json, 3 lines). Undo: in the spec, display unsaid,
  footprint at [0, -8] size [16, 8], no model, and apply again.
- tests/space_shell_smoke.gd: the tower has the model, a shell from 117943 taller than it is wide, off with the
  body in 117950 (headless: shell 1.65 x 2.26 x 2.40 world units, at the camp miniature's scale).
- **The long straight dark line**: not fixed, recorded. It is not the land, the distant map or the instance's
  surround (pictures with each hidden, MAPEDIT28-117943-tower-s-diag-*, are unchanged): it belongs to the rooms' own
  ground round the camp's frame, a thin dark ruled line along the camp cell's west and east edges, several cells
  long. Needs its own look (which room's edge draws it).
- **The rock spires against the fence**: not fixed, recorded. Tall dark standing slabs along the camp's north edge
  either side of the tower (MAPEDIT28-117943-tower-s-{before,after}); with the larger footprint the tower now stands
  among them. They are the boundary of the rooms beyond the camp's edge; which rule stands them was not traced.
- Pictures (off-screen, xvfb, Forward+, shipped layers, noon; /home/aza/mume/captures-2026-10-15/build/): MAPEDIT28-117943-tower-s-{before,after}
  (orbit 180, 0.8, 24: before a low walled square, after the ruined tower), MAPEDIT28-117943-close-{before,after}
  (orbit 0, 0.6, 16), MAPEDIT28-117943-eyes-{before,after} (first person from 117943 looking south: the tower's door
  and steps), MAPEDIT28-117943-tower-n-{before,after}, MAPEDIT28-117802-wide-{before,after}.
- found.json: the tower space's display and footprint changed in a shipped layer; a refresh by its writer may be
  needed (`tools/found_refresh.sh --map=...`), not run here.

Status then: needs-verification.

### 2026-10-15 build2, second pass (the coordinator's look: a slim column buried in the spires)

- **The tower bigger, wider as well as taller**: a new space field `model_scale` (OverlaySchema, LayoutPlacement,
  LocalSpaceRoot.build_shell()): the model drawn that much larger than its footprint, its front (the door) still on
  the footprint's front. The Decaying Tower has `model_scale` 2.0 on its 16 x 12 footprint: the overgrown
  watchtower now stands 3.3 x 4.5 x 4.8 world units (headless), about twice the first pass's, its mound reaching
  south past the camp's edge and a little to either side; its two rooms are as they were.
- **The spires, traced and gone by a rule**: they were the rock band of Brushy Creekbed (117816), the world room
  south of the camp, along its north side, whose cell across holds the camp's miniature: rock of the world's size
  (2 to 3 units tall) against a place drawn at a seventh. RoomBands.faces_miniature() (src/runtime/rooms/room_bands.gd): a
  full-size room's side whose cell across holds a miniature's rooms (MapLayout.realised(), drawn smaller than a cell)
  gets no rock, band or bank; the place closes its own edge (the camp's fence). Hedges are left as they were. The
  rock ridge between Highland (117822) and Brushy Creekbed, west of the tower, is a side between two world rooms and
  stays.
- **The long straight dark line, traced in part**: the one thin long mesh near the tower is Brushy Creekbed's soil
  skirt (SoilSkirt, 16 long, 0.95 tall) along its north edge: the world room's floor stands about a unit over the
  miniature's ground, and the skirt closes that step. The line running north from the camp's north-west corner was
  not found by the probe (40 units round the tower) and stays recorded; a look at how a world room's floor meets a
  miniature's cell (the level of the miniature's ground) is the next step.
- tests/space_shell_smoke.gd: the tower stands over 3.5 tall from 117943, and no piece of Brushy Creekbed over 1
  unit tall stands within a unit of it.
- Pictures (after, same views; /home/aza/mume/captures-2026-10-15/build/): MAPEDIT28-117943-close-after,
  -tower-s-after (the spires gone either side of the tower), -eyes-after, -tower-n-after, MAPEDIT28-117802-wide-after.
  Status: needs-verification.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
