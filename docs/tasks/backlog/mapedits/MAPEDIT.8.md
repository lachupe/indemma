---
id: "MAPEDIT.8"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.8"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "425-451"
closed: "2026-11-02"
---

# MAPEDIT.8 The Redhorn Pass drawn as a path in a valley, not a cliff serpentine

## Current triage

Baked heights climb, but broad smooth ridge and missing raised walls do not meet requested serpentine/cliffs; next bake inputs need scoped review.

Evidence: ["TODO.md:425 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 425–451

- **MAPEDIT.8 The Redhorn Pass drawn as a path in a valley, not a cliff serpentine** *the user, 2026-10-04*: "What
  happened to redhorn pass? According to the map and descriptions it should be the scarries serpantine with dropping
  down cliffs. somehow from the room 15166 and further deeper to the east it goes lower and lower and lower. It is a
  path in a valley instead of cliffs." 15166 The Redhorn Pass (372,-151): "If you leave the Redhorn Pass, you may
  certainly find a bad end at the bottom of a cliff." Its package (TODO B.5; the first try, branch worktree-agent-a6b9c747390b1ba72, is retired as tag archive/worktree-agent-a6b9c747390b1ba72,
  plan doc 2.12) never landed. Ticket: B.5 (the pass on a ledge winding along the mountain, the land falling away in
  cliffs beside it, by the words and the readings' heights).
  **Looked at 2026-10-08 (worker "mountains"; captures-2026-10-08/mountains/mapedit8-15166-wide-north/-east-before.png, the afters are the
  same picture: nothing here changes without a bake).** What main draws: the road climbs as the words say (floors
  82.6 at 15164 to 123.4 at 15255, the crest 126.4; tools/redhorn_probe.gd), but it runs on a broad smooth ridge:
  the land beside it follows the rooms (area_land()'s membrane), so a face stands only at the 12 hand drops and
  where two lanes stand apart. Not a serpentine between cliffs. **For the next bake, exactly:** (a) more hand drops
  in `data/world/bake.json` `facts.areas.redhorn.drops` (the shape of the 12 there; each a side with no way):
  `{"room": "15161", "side": "south", "depth": 10, "reach": 2.0}` ("a steep slope covered by fallen boulders blocks
  your way south": a slope, so the longer reach); `15166` north and south, depth 14 ("you will be sliding down the
  mountain side among tons of loose rocks ... a bad end at the bottom of a cliff"; no side is named, both have no
  way); `15256` south, depth 12 ("the valley between Caradhras and its nearest southern neighbour"; today 6.1 and no
  face); `15259` south, depth 14 ("compared to the mountain side west and south"; today 9.2); (b) drop_land() only
  lowers ("the land is never raised"): the words that say the mountain RISES beside the road need its mirror, a
  `walls` list of the same shape raising the land past a side: `15167` north 12 ("To the north, the mountain side
  is too steep for climbing"), `15279` north 10 and west 10 ("the rock walls rising high to the west and north";
  its west is the fall 15252's cell, see MAPEDIT.11 and U), `15254` north 8 ("the mountain races upward in the
  northeast"); (c) one order fact in `data/world/terrain_facts_hand.json`: `{"id": "hand:redhorn-16292-16350",
  "kind": "order", "a": <16292's key>, "b": "mume:11552335", "value": 4.0, "evidence": "MAPEDIT.13: Threshold of
  Moria: Moria's eastern gate stands proudly at the top of this aged, marble stair"}`: the Threshold stands in a pit
  today (56.9; the rooms west, north and south of it at 69 to 71).

## Handoff

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

Status then: needs-verification. Built (data/world/bake.json, facts.areas.redhorn): (a) the four planned drops, 15161
south 10 (reach 2.0), 15166 north and south 14, 15256 south 12, 15259 south 14 (15166 north moves 4 texels only: the
land there already lay lower); (b) the walls as `raises`: Mountain Trail 15279 north 12 (reach 2.5) and west 12, 15254
north 8 (the last two over the fall's cell, `through: ["15252"]`, see MAPEDIT.11). Not written: 15167 north 12 (the
cell north of 15167 is A Narrow Mountain Trail, 15246, a room on the land: a raise never moves a room's texels, so it
would change nothing); (c) the order 16292-16350 is superseded (the East Gate miniature took the Threshold 16350 out of
the bake's table on 2026-10-10, MAPEDIT.13). Code: drop_land()/raise_land() strips now start at the side's own line
(they were half a cell off, rect_texels()' convention), which moves the twelve old drops' lips by one texel too.
Measured (old -> new land): the drops reach 60.7 under 15161 (70.7), 76.7 beside 15166 (90.7), 106.9 under 15256
(118.9), 91.1 under 15259 (105.1); the walls stand 121.7-127.1 over 15279 (109.7). No room of the pass moves.
For the user's eye: the pass from the side, MAPEDIT.8-15166-wide-north and -wide-east, MAPEDIT.8-15167-play,
MAPEDIT.8-15256-wide-north (before/after): is it the serpentine on the mountain's side with the land falling away in
cliffs, as asked? Undo: the five drop lines and three raise lines marked MAPEDIT.8 in bake.json out, and bake again.

**2026-10-24 audit:** folds into FEAT.91 package 9 (ledge trail) with 5/20 for the deathtrap bottoms 15252, 15272, 15273.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
