---
id: "FIX.113"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.113"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1392-1399"
closed: "2026-11-02"
---

# FIX.113 The Ferry in the Anduin (111275) stands three cells south of its banks, on land

## Current triage

Anduin ferry cannot simply move onto occupied river cell; 2026-10-09 investigation says draw vessel on river water.

Evidence: ["TODO.md:1392 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1392–1399

- **FIX.113 The Ferry in the Anduin (111275) stands three cells south of its banks, on land** (F M · U M · I L · C S)
  *seen off screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/FIX77-111275-after.png); not chased*. Its ways lead east to Forest of Oaks
  (98049, 455,-173) and west to Light Forest on the Riverbank (98121, 453,-173), but MMapper drew it at 454,-176, so
  it is drawn (since FIX.77 as a deck with bulwarks) on a patch of reeds with no river under it, and both ways jump.
  A hand position in the river between its banks (454,-173 holds 98125: check what it is) would be the layer's answer.
  **Looked at 2026-10-09:** no hand position answers it: between its banks (453,-173 and 455,-173) the only cell is
  the Anduin River room (98125); a ferry half a cell off it overlaps the river rooms and the found layer refuses it
  (`refused: under`). It wants to be drawn as a vessel on the river room's own water (FIX.77's deck), not moved.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: mume-da/night-waters
Commit: on this branch (the FIX.113 commit)
Cause: MMapper drew the ferry at 454,-176, three cells south of its banks (Light Forest on the Riverbank 98121 at
453,-173, Forest of Oaks 98049 at 455,-173); nothing moved it, so it stood on reeds with both ways jumping. The
2026-10-09 note's half-cell try was refused by the found layer; the river's own cell is the answer the layout already
has a rule for: a dry room a hand stands in a river room's cell, between the water either side, gets the river placed
under it (LayoutLand.rivers_under(), the Bridge over the Water's case). Left as a plain bridge, though, the ferry stood
BRIDGE_CLEARANCE (5.0) over a trough dipped 1.5 into the Anduin and the banks were raised to it (measured: deck 7.83,
river 2.83): a bridge with bulwarks, not a ferry.
Implemented: a hand position (tools/place_by_hand/anduin_ferry.json -> data/overlays/spaces.json, `mume:8743749`)
stands the ferry at 454,-173 over Anduin River (98125) with a new position flag `afloat` (OverlaySchema.valid_position,
LayoutLand.afloat_by_hand()): MapLayout.settle_surface() then neither dips the river nor lifts the deck nor raises the
banks; the deck lies MapLayout.AFLOAT_DECK (0.6) over the river's own water. The vessel deck (FIX.77) draws no sheet of
its own over a river placed under it (MapTerrain.build()). Measured after: deck 4.93, river 4.33 (the water either
side 4.33), banks 5.27 (west) and 7.36 (east); bulwarks north and south, none on the ways west and east.
Validation: tests/ship_moorings_smoke.gd check_ferry() (cell, river under, banks adjacent, ship_deck, bulwarks,
deck AFLOAT_DECK over the river, no dips) green; it failed before (the ferry at 454,-176).
Rooms to look at: Ferry in the Anduin (111275) from Light Forest on the Riverbank (98121) and Forest of Oaks (98049):
the deck on the river, the step down from the east bank (about 2.4), the river reading continuous under it.
Blockers / unverified: nothing rendered. found.json needs its designated writer's refresh (the layout inputs and the
bake's positions changed: found_fresh_smoke red until then; `tools/found_refresh.sh --map=<map>`). Until then the
stored rivers-under answer is refused at load (hand_bridge_missed()) and the rule runs again, as for any new hand bridge.
Proposed TODO / changelog text: FIX.113: the Ferry in the Anduin floats on the river between its banks (a hand
position with the new `afloat` flag: the river under it keeps its level, the deck lies 0.6 over the water, the banks
are not raised), instead of standing on reeds three cells south with both ways jumping.
Seen off screen (xvfb, 2026-10-15): storage/captures-2026-10-15-waters/FIX113-98125-before.png (no ferry, the
two yellow jump lines from the banks) and FIX113-111275-after.png (the ferry's deck on the river between the banks,
no jump lines). The deck is the whole cell, 16 by 16, wider than the river it spans (about a third of a cell): a
ferry-shaped deck is FIX.77's open "decks are square cells". A hand `size` of [1, 0.5] (full width between the banks,
half a cell along the river) is the smallest change if the user wants it narrower; not done, since half-cell rooms in
the world frame are what FIX.152's sampling red was about.

### 2026-10-15 sea-mapedits (batch sea-mapedits: MAPEDIT.2, 5, 6, 3; FIX.112, FIX.69, FIX.113)

Status then: needs-decision (the user's look). Branch: worktree-agent-ac3229b7ae080eb6c (worktree .claude/worktrees/agent-ac3229b7ae080eb6c); pictures off screen
(xvfb, the shipped layers, noon), Forward+ `-after.png` and, for the shader, Compatibility `-after-compat.png`, in
/home/aza/mume/captures-2026-10-15/sea/. No found.json refresh is needed (nothing of the layout or the layers changed).
Seen again (FIX113-111275-orbit-before.png): the ferry stands on the river between its banks, but its deck is the whole
cell, a 16 by 16 plank square over the Anduin (about 5 units wide there) and over both banks: it reads as a platform
or a bridge, not a ferry with water round it.
Question for the user: (A) a ferry's hull about 4 wide and 10 long lying in the river's channel, with short gangplanks
to the west and east banks and the water showing on both sides (recommended: a new deck look "ferry_hull" by a hand
field on the ferry's waterfront entry, MapProps.deck_look(), RoomObjectView.build_bridge(), its bulwarks along the
hull's long sides; the room's floor and the walk unchanged); (B) the same hull with the river widened under it (waits
for a bake); (C) a raft about 6 by 6, no gangplanks. Not built until the user chooses.

### 2026-10-15 sea-mapedits, round 2 (branch sea2: the user's answers 17 and 18)

Status then: needs-verification. The user, 2026-10-15 (answer 17): the ferry 111275, shape A: "a hull about 4 wide by 10 long in the river channel, short gangplanks to both banks, water showing on both sides".
Built: the ferry's waterfront entry (data/overlays/readings.json, mume:8743749) has `hull` "ferry" (OverlaySchema
accepts `hull` ship or ferry); MapProps.deck_look() gives it "ferry_hull", and RoomObjectView.build_ferry_hull()
(src/runtime/bodies/object_view.gd) lays a deck FERRY_BEAM 4 across the river and FERRY_LENGTH 10 along it, on a dark hull
0.9 deep, bulwarks along its long sides open in the middle, and a gangplank 3.4 long out of each long side to the
west and east banks, tilted down a little. MapRoomView.build_vessel_rails() puts the north and south bulwarks at the
hull's ends, 4 long. The room's floor, the position (`afloat`) and the walk are unchanged; the rest of the cell is the
river room's own water and banks. Pictures off screen (xvfb, Forward+, shipped layers, noon) in /home/aza/mume/captures-2026-10-15/sea/.
FIX113-111275-orbit-before.png (the 16 by 16 square) against FIX113-111275-orbit-after.png, -near-after.png,
-top-after.png: the hull lies in the channel with the river showing either side, the gangplanks reach its edges.
Seen beside it, not the ferry's: straight dark lines on the cells' lines either side of the river (the banks' steps,
the east bank 2.4 higher) and two boat props lying on the west bank.
Check: tests/ship_moorings_smoke.gd (the ferry's appearance "ferry_hull", its end bulwarks at the hull's ends, the
schema's `hull`). For the user's eye: Ferry in the Anduin (111275) from Light Forest on the Riverbank (98121) and from
above; pass = a ferry's hull on the water, water on both sides, gangplanks to both banks.
Undo: drop `hull` from the ferry's waterfront entry (it goes back to the whole-cell ship deck).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
