---
id: "FIX.786"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ff9454c51db5 2026-12-03"
stage: "fixing"
branch: "fix/cave-lamp-116785"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.786 — props_smoke red on main: a lamp hung in a cave room read against the flat grid, not the shell's floor it stands on (116785)
## Goal and scope

props_smoke red on main (2026-12-02, and in package hand774b's gate): "lamp of room 116785 (Abandoned Mining Tunnel) hangs under the
lid: its top at 3.89". Owned: tests/props_smoke.gd check_hung().

## Acceptance

- props_smoke green on main; a hung piece is judged over the ground its holder was set on, in a cave shell room the shell's own floor.

## Validation

props_smoke on main's store world: before 1 red (116785), after "ok, 6213 checks ran".

## Decisions and evidence

Measured (a debug print in check_hung, not kept): the lamp's holder at (0.0, 1.19, -4.0) by its north wall, set SLOPE on
Placement.view_ground(), which reads the cave shell's floor (CaveRoomField.height_in(): 1.19 there, where the burrow's ground rises to
meet the wall); its top 2.70 over it (the kind's hang height). check_hung() read GroundHeight.in_room(), the room's flat grid (0.0 there),
so the lamp read 3.89 over a floor nothing stands on. The cave shell is unchanged by the branches of the day (116785 is an earth burrow:
the same roof and ground on main and feat/cave-wood-453, measured with the bake code). Fix: the check reads CaveRoomField.height_in(), the
one ground the game sets props on in every room (a shell's floor, else GroundHeight's).

## Handoff / resume

Updated: 2026-12-02 CET
Commit: fix/cave-lamp-116785
Implemented: check_hung() reads CaveRoomField.height_in()
Validation: props_smoke on main green (6213 checks)
Next action: land (it unblocks hand774b's gate)
Blockers / unverified: none

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-02; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: fix/cave-lamp-116785
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Acceptance 2026-12-02: broken

The user's words (tools/accept.py, 2026-12-02-2339.json):

> I do not see a lamp

## Reopened 2026-12-03: the lamp is not drawn where its words put it (UI Fixes)

The user (acceptance 12-02): "I do not see a lamp" (116785). Cause: the room's words, "on the cart, there is a hooded brass lantern";
the props reading kept `where: "on the cart"` beside the mine cart, and the game never read it: lamp is an arranged kind (rules.json:
`each` 2 to a walled side) whose piece hangs, so MapProps.arrange() found no arrangement in "on the cart" and hung the lantern 2.7 up
by the north wall, 0.7 off the shell's wall where it curves into its vault. The 12-02 fix only moved the test's floor. The class: 46 baked
props (of 30,004 rooms) that their words put on furniture the room holds (candle stands, lamps, notices, pottery on tables, counters,
shelves), each placed by its kind's own rule instead.

### Slice 1: the bake says what a thing stands on (fix/prop-on-786)

tools/props_bake.py stand_on(): an item whose reading's `where` puts it "on" a thing with a top (registry rows marked `top`: table,
counter, cart, shelf, ...) that the room holds gets `on: <the host's name>`; the first phrase after "on" names the host; furniture
stands on the floor; a word two kinds claim (a desk) goes to the kind the registry names so. OverlaySchema accepts `on`. Registry row
prop.on (open until the game stands it and props_smoke checks the drawn nodes). Tests: StandOn in tests/test_props_bake.py.
Next (after the coordinator's "hold over"): step 2, MapProps stands an item with `on` on its host's top (a guest wider than the top
stands beside it); step 3, props_smoke checks the drawn nodes. NEEDS the props bake, then pictures of 116785 and 1012420.

### Slice 2+3: the game stands it there, and the check (2026-12-03; props_smoke ok, 6219 checks)

MapProps.build(): items with `on` go down after the rest; one whose kind has an `on_top` form (rules.json: lamp, a lantern 0.45 tall;
candle_stand, a candlestick; pottery, a jar and a pot) and whose host stood takes top_slot() (the host's top middle at its height, its
turn) and on_top_spec() (never arranged, never hung), placed at that level (place(): HANG footing at the given level), not seated on
the ground; a top narrower than the guest's footprint, or a kind with no `on_top` (notices, signs on a counter), is placed as its kind is.
props_smoke: check_on_fixture() (a kitchen 96 with a table and a lantern `on` it) and check_on_on_map() (every room of the layer with
`on`, on the drawn nodes; reports only until the props bake writes `on`). props_smoke ok on main's store world (the map-wide part waits for the props bake).

## Retake 2026-12-03

The verifier could not answer from the pictures (tools/verify_tickets.py apply): 116785 pictures: a tiny dark lamp is barely visible (close, top centre; south, below the character) in a very dark cave; the user's complaint was 'I do not see a lamp'
Missing view: room 116785, close orbit toward the lamp at eye height ~1.5 m from inside, the lamp centred and lit enough to see

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: from the player's camera no lamp can be seen in 116785 (116785-play-north; only a dark speck in 116785-play-south). Only the close orbit shows a tiny, unlit lantern hanging at the top edge of the north wall (116785-close, top centre), and it gives no light. The view the last verifier asked for (eye height, the lamp centred and lit) was not taken.

Look at: room 116785, close orbit at eye height about 1.5 m from inside, facing the north wall, with the lamp centred and lit

Pictures:
- <storage>/ticket-shots/shots1207-r0/FIX.786/116785-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.786/116785-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.786/116785-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.786/116785-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (ff9454c51d 2026-12-03 FIX.786: a thing the words put on another stands on it (the lantern on); not re-verified by picture.
