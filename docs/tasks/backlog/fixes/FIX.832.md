---
id: "FIX.832"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.832 — A hand row has a receipt: every hand line ends each bake taken, moved, waiting or dropped (Fable H2, 2026-12-03)
## Goal and scope

Every hand row (file, id or room key, field) ends each bake with exactly one receipt: `taken | moved (why) | waiting (the frame it names) |
dropped (the user's words)`; never absent, never "ignored". Today about 1,300 hand lines are unanswered: 646 room `elevation` lines (25 keyed
by an `fp:` key no room of the map has: dead, and no check reads room keys), 14 room fields with no hold check (house_model 258, way_models 14,
door_looks 6, door_sizes 4, door_leaves 2, masonry 5, materials 8, sky 15, lamp 3, culture 4, ways 5, no_exits 4, climb 8, scale 2), 3 `set_in`
statements with no row in heights.json, 5 front models neither laid nor moved, 199 rows of gems, landmarks, rivers, summits, sides, instances
checked by schema only.

Fact and owner: new `hand.receipt`, owner `bake/hand_receipts.py:note()` (stage 3), the one writer of data/world/hand_receipts.json; the Godot
stages (found.gd for layout fields, bake_edges/bake_ways for door and way fields) hand theirs in through their own record's `hand` section,
merged by the same module. Every reader of a hand row calls note() where it uses the row.

Decided by Fable (2026-12-03, <storage>/fable-1203-night/PLAN.md section H2; the user, 2026-12-03 night: "fable is decider for complicated
things ... Improve exits handling and hand edits and objects assignments"; ADR 0216 widened: "never drop hand crafted models, unless
hand-dropped"): a stage that cannot seat a hand model moves it to the room's doorway or middle and notes `moved`. Deleted:
data/lost_places_known.json (the 345 `moved_by_map` are applied already: their `was` refreshed in one mechanical pass; the 3 others answered
by hand) and the `no plate on the land` branch that leaves a hand model unlaid without `moved`.

Slices: a (UI Fixes, about 4 h): contract test 1 (every room key of every hand layer names a room of the map; the 25 dead `elevation` keys
re-keyed from their neighbours with tools/map_rekey.py, none deleted), the module, receipts for `elevation` and `set_in`. b (Blue Mountains,
about 3 h): unseated and no-plate models moved and named. c (Cities, about 2 h, after E2): door and side fields.

## Acceptance

- (1) Pure Python, preflight tier: every room key of every hand layer names a room of the map (bake/keys.py overlay_keys()).
- (2) After the bake: the rows x fields of the hand layers equal the receipts, none `ignored`.
- (3) tests/hand_edits_hold_smoke.gd reads the receipts for the fields it does not measure itself.

## Validation

Python contract tests (1) and the module's own; (2) after the package bake; quick_gate per slice.

Named checks: tests/test_hand_receipts.py asserts that every room key of every hand layer names a room of the map and that every hand row ends the bake with one receipt, none ignored.

## Decisions and evidence

Fable's plan above. No ticket covered it before (FIX.798 "hand heights held" covers heights only; FIX.675 the hold smoke).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

### Slice a (UI Fixes, 2026-12-03)

- Contract test 1: tests/test_hand_room_keys.py (preflight tier). Every overlay key and bare room id of every hand layer names a map room.
- The 25 dead `fp:` elevation lines of layout_hand.json are deleted, not re-keyed (the coordinator's call, refining Fable's "none
  deleted"). They were stale copies from the first write of tools/place_by_hand/bree_hill_1129.json, the one holder of those values. All 178 of
  its elevation rows hold in the rooms' live lines, and Godot and Python key the 25 rooms alike; re-keying would have written older
  values over the spec's. Restore file: <storage>/hand-receipts/dead-fp-elevation-25.json.
- bake/hand_receipts.py: note() (the one writer), the book kept in the story; story_clues() gives each `elevation` line an outcome,
  story_finish() answers them and the `set_in` statements; the write stage writes data/world/hand_receipts.json (bake/manifest.py
  OUTPUTS, kept "bake": not in the store's pack). Facts row hand.receipt; drawn check tests/test_hand_receipts_baked.py (Fable's test 2
  for these two fields).
- Proof, the solve-to-write stages replayed on release run 20261203-055829-release-land with this code:
  - elevation: 3 taken, 4 moved (2 unpaired, 2 short by 0.08 and 0.70), 594 waiting (rooms in a space or on another storey: their frame lifts them);
  - set_in: 9 taken, 3 waiting (HS.38, HS.118, HS.604: no room across their sides on the land, the side facts' face alone; before, no row at all).
  The after-bake test passes on that output.
- Left for later slices: the Godot layout's own receipt for the 594 `waiting` elevation lines of rooms in spaces (found.gd's `hand`
  section, merged by this module), and slices b and c.

### Slice c, side lines (Cities, 2026-12-04)

- The side stage's hand lines answer in the one receipt book: bake/side_hand.py note_fates() notes each side of each sides_hand.json
  line (row "<line> <room> <side>", field `side_line`) through hand_receipts.note(): `taken`, `moved` (why: the family's kind and the
  reason) or `waiting` (why: unlaid, nothing of its family fits (FIX.843); city; another rule's kind; laid nothing; held; no record).
- Deleted: side_hand.fates()/unapplied() and side_pieces.bin's header `hand_lines` (no reader in the game, tools or tests); the
  `hand_unlaid` hold's proof (side_frames.unproven_holds(), side_hand.refused()) and the stage report read the book. The facts row
  hand.receipt forbids `"hand_lines"` in bake/, tools/ and src/.
- The book reaches the side stage from the story: world_bake.planes_stage() passes ctx.finished's receipts to side_pieces.after_planes()
  and writes hand_receipts.json again after it (lean stage 1 keeps the story's write). A trial (side_pieces main()) uses a fresh book.
- Drawn check: tests/test_hand_receipts_baked.py test_every_hand_side_line_is_answered (skips until the next bake: NEEDS BAKE).

## State 2026-12-17 (old bugs batch 16): still open, not one problem long

Measured on the kept release run of today's main (storage tmp bake-kept 20261217-131323-world, hand_receipts.json):
receipts exist for four fields only: `elevation` (layout_hand.json and readings.json: 4 taken, 3 moved, 594 waiting),
`set_in` (9 taken, 3 waiting), `face_line` (16 taken, 12 waiting) and `side_line` (89 taken, 2 moved, 1 waiting:
1619 E, now FIX.1228). Slices a and c are on main (bake/inputs/hand_receipts.py note(), the side stage's book).
Not done (the acceptance's (2) and (3) fail today):
- slice b: house models unseated or without a plate moved and noted (ADR 0216); no `house_model` receipt (258 rows);
- the 13 other room fields of the goal (way_models, door_looks, door_sizes, door_leaves, masonry, materials, sky, lamp,
  culture, ways, no_exits, climb, scale): no receipt;
- the Godot layout's own receipt for the 594 `waiting` elevation lines of rooms in spaces (found.gd's `hand` section);
- gems, landmarks, rivers, summits, sides, instances rows (199): schema only;
- tests/hand_edits_hold_smoke.gd does not read the receipts (acceptance 3).
Each of these is a slice of its own (one reader each calls note()); a worker should take one field family per branch.
Pictures: none (no visible change).

## Children (split 2026-12-20, one problem each)

FIX.832 closes when all of these are done; each child takes one field family per branch.
- FIX.1294 (P0): every hand room field names its answer (receipt, held, words, open ticket); new fields cannot go unanswered; the open count ratchets down.
- FIX.1295 (P0, House Kit): house models moved and receipted (slice b, ADR 0216).
- FIX.1296 (P1, House Kit): door and wall look fields.
- FIX.1297 (P1): way fields.
- FIX.1298 (P2): sky, light, look and ceiling fields.
- FIX.1299 (P2): land, water and plant fields.
- FIX.1300 (P2): prop and place fields.
- FIX.1301 (P1): the Godot layout answers the elevation lines of rooms in spaces.
- FIX.1302 (P2): the other hand layers' rows and the space lines.
- FIX.1303 (P2): hand_edits_hold_smoke reads the receipts (acceptance 3).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
