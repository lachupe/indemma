---
id: "LEGACY-the-chasm-of-unqalome-as-it-is-drawn-now"
kind: "mapedit"
status: "done"
priority: "P1"
area: "Decisions waiting for the user"
legacy_id: "LEGACY-the-chasm-of-unqalome-as-it-is-drawn-now"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6743-6751"
---

# The chasm of Unqalome as it is drawn now

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6743–6751

- **The chasm of Unqalome as it is drawn now** (FEAT.16; pictures: captures-2026-10-08/mountains/, `-before` and
  `-after` by view): (1) *Stone or rock overhead:* answered 2026-10-08 ("Sounds good, if descriptions back it up"), done:
  natural rock on the trail's 26 rooms.
  (2) *The void wider?* From the rim the floor is seen only as a strip, since the void is one cell wide and the
  faces lean into it. Options: (a) leave it (the turns below are seen, the floor is "far below"); (b) steeper faces
  over a fall in such a space (a rule: no talus and less reach where the lower side is a fall); (c) the layout's
  void two cells wide (rooms stretched: you refused stretched rooms in the first design).
  (3) *From the Top* (60190) the slot south of it has nothing under it, by the design: dark below the face. Should
  a turn of the trail lie under it (the layout), or is the dark right there?

## Handoff

### 2026-10-15 the user's answers (session mume-cf)

(2) Steeper faces where the lower side is a fall (option b: no talus, less reach). (3) From the Top (60190): keep it dark below the face (option a). To build under FEAT.16.

### 2026-10-15 build-mapedits (batch build-mapedits: FEAT.16 (2) and (3), the roofs, MAPEDIT.18 (1))

Status then: needs-verification. Branch `worktree-agent-a0cd8211bbff406ad` (worktree .claude/worktrees/agent-a0cd8211bbff406ad).
- (2) Built as the user chose (option b): a face whose lower side is a fall is steeper. Rule, not an overlay entry:
  `Storeys.fall_across()` (tools/found_gd/layout/storeys.gd: the room across is a deathtrap, in a space that shows what lies below)
  and `MapRoomView.build_cliff()` (src/runtime/rooms/map_room_view.gd, FALL_REACH 1.0, FALL_FORWARD 0.3, FALL_TREAD 0.35): no
  scree at the foot, the foot out 1.0 from the cell's line at the most (it was up to 4.0 plus up to 3.5 of scree), the
  rim's forward lean 0.3 of what it was and the benches' treads 0.35 as deep, over the face's column wherever this
  room is the higher ground. The crest, the buttresses and the wandering rim stay (no straight line). Only in spaces
  with `below: shown` (the chasm's patch:mume:7103648 on adra.xml); faces over a deathtrap elsewhere are unchanged.
  Undo: revert the hunks naming FALL_ in map_room_view.gd and fall_across() in storeys.gd.
- (3) From the Top (60190): nothing built, by the answer: the slot south of it stays dark below the face (seen in
  FEAT16-60190-play-after and -down-shaft-after, as before).
- Pictures (off-screen, xvfb, Forward+, shipped layers, noon; <mume>/captures-2026-10-15/build/):
  FEAT16-60197-down-{before,after} (orbit 180, pitch 1.5, 40: the void's opening wider, the inner faces upright, the
  turns below seen further in), FEAT16-60816-down-{before,after} (orbit 0, 1.5, 40), FEAT16-60817-from-north-{before,after}
  (orbit 180, 1.0, 60: the ring's inner faces less bulging), FEAT16-60816-steepest, FEAT16-60190-play,
  FEAT16-60190-down-shaft.
  Verdict: steeper and the opening wider, but a modest change at these views: the rock that still fills much of the
  one-cell void from above is the faces' crests and the lower turns' own faces, not talus. If the user wants more, the
  next steps are FALL_REACH lower and the lower turns' faces kept out of the view from the rim.
- Look at: 60816, 60197 and 60817 from above (the views named), and 60190.
- Checks: tests/chasm_smoke.gd and storeys_below_smoke in the batch gate (see the commit). Compatibility not looked
  at (no shader changed). found.json: no refresh needed for this ticket (code only).

### 2026-10-15 the user's look (session mume-cf)

After walking the chasm (60816 and on): "Otherwise unqalome looks glorious": the steeper faces are accepted. The one fault seen there, Ice Mound (60221)'s way down (a DOOR, SPECIAL exit to 60222) drawn with nothing to show it, is its own ticket. Status: done.
