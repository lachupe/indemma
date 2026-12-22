---
id: "FIX.347"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.347 — The Crown of Arnor Inn: the innkeeper stands on the bulletin board, labels merge and a click on him opens the ground stack
## Goal and scope

Found 2026-11-02 in a live play test (tools/live_play_driver.gd, the user's character Idwar in The Crown of Arnor Inn, #3926,
Fornost; pictures in storage/play-test/out/shots/03-inn.png, 07-click-innkeeper.png, 08-click-keeper-2.png on the desktop):
the old innkeeper's figure stands on the same spot as the bulletin board. Their two labels print over each other as one
garbled word ("epbulletin board"), and two clicks on the innkeeper's figure (658,392 and 661,383 at 1280x800) both opened the
"On the ground" stack (Bulletin board, Fireplace) instead of his card. Clicking his row in the room panel works (FIX.140's
card: "20 copper a day", MUME's offer line in the Log), so only the 3D pick and the placement fail.

Owned paths: the place of a standing keeper against the room's own objects (src/runtime/world/room_occupants.gd, the props' spots);
the label stacking of figures and objects; the pick order between a figure and an object on one spot.

## Acceptance

- A keeper and a room object never share a spot: the keeper stands clear of the board, or the board is drawn where the
  words put it (mounted on a wall).
- Two labels never print over each other where they can be separated (stack or hide the lesser one).
- A click on a figure picks the figure before the ground stack when both are under the pointer.
- FIX.140's direct click on the innkeeper at The Crown of Arnor Inn offers his actions at once.

## Validation

Repeat the live drive at the Crown of Arnor Inn (the pictures above are the before); a rule test for "no figure on an
object's spot" and "figure before ground stack" in the click order, per the architecture rules (tests guard rules, not map state).

## Decisions and evidence

Related: FIX.140 (its row click holds, its figure click does not here), FIX.186 (two occupants on one spot, a keeper's spot).

## Handoff / resume

Updated: 2026-11-02 (verify-tickets session)
Commit: none
Implemented: nothing
Validation: seen live only
Next action: a worker reproduces at room 3926 and picks the rule (placement, labels, pick order)
Blockers / unverified: whether other inns with a board show it; the board's own place from the room words

Partly fixed 2026-11-03 (fix/play-test-bugs-1102-2 930dc4d65, 87764e753): the keeper's spot keeps clear of the ground's heap and herb markers (GroundItemsView.marker_circles into NotableMobs.taken_in), and the
names in the heap's icon row are spaced by their width (icon_centres), rule tests in notables_smoke. Seen live at the Crown of Arnor Inn: "fireplace" and "bulletin board" no longer print over each
other. NOT seen: the innkeeper's figure was not found in the view (the room panel lists him), so his new spot and a click on him are unconfirmed; the pick order was already figure first
(CommandRunner.thing_at). Stays open for the live check.


Fixed 2026-11-12 (ThinkPad UI-5 worker, branch fix/ui-package-5; package 5). Reproduced off screen at #3926 with
tools/keeper_spot_capture.gd (new): set down in the room the player faces south while the map camera looks north, and
RoomLayout.keeper_spot put the innkeeper ahead of the player's FACING at the far wall, 6.4 on the camera's side: on screen
y=742 of 800, under the hotbar -- the "not found in the view" of 11-03. The figure the live drive clicked (07/08) was the
player's own (Idwar), standing a metre from the ground's heap with the heap's pictures over his head; the player's own
figure was not in the pick, so the click fell through to "On the ground". Causes removed at the source:
- Every keeper stands where the view shows him: RoomLayout.keeper_spot takes the view's look and a `seen` test
  (RoomOccupantsFloor.keeper_seen(): on the map beyond the player along the camera's look, at most
  RoomOccupants.KEEPER_MAP_FAR ahead and KEEPER_MAP_SIDE aside, the picture's upper middle clear of the panels; from the
  eyes as the crowd's seen()); NotableMobs re-lays the spots when the look or the view changes.
- The ground's heap and herb patch keep off the player as the camera looks (GroundItemsView.marker_places(),
  keep_off() from Navigator.place_people()), and the crowd and the keepers keep off them (GroundItemsView.taken()).
- The player's own figure, as narrow as its body, is picked after the heap's pictures and before the heap and the room,
  and does nothing (CommandRunner.own_figure_at(), FigurePick.score(), moved out of room_occupants.gd).
- A keeper at his counter (NotableMobs.anchors_for()) stays there wherever it is in the map camera's picture, clear of
  the bottom bars (keeper_seen(at_anchor)); the narrow upper-middle box is for the free far-side spot only. Probed at
  Faldor's Fine Weapons, Kevlar's Fine Armour, Frar's Bread Forge and Nordri's Treasure Chest (set down): on main the
  shopkeeper stood 8.8-12.4 from his counter at screen y=637 of 800, by the bottom bars; now at his counter, y=278/425.
- An innkeeper's card is placed with room for its price lines, so near the top of the view Rent still stays under the
  pointer (ThingCard.INN_RESERVE; keeper_card_smoke caught it once the keeper stood higher).
Rule tests: notables_smoke (a keeper is seen whatever the facing and look; markers off the player and its row off the
figure; keepers off the markers), tests/keeper_in_view_smoke.gd (new, fast: the innkeeper inside Hud.free_rect, nobody on
the heap or before it, a click on him picks him with a heap lying there, a click on each heap picture picks it, the
pictures not over the player, a click on the player picks nothing).
Fable's check of the result (2026-11-12): must-fixes done (the own figure no longer swallows the heap's pictures; the
scholar of the set-down case stands at y=611, inside Hud.free_rect, under the transient start-up panel only; keepers keep
their counters); should-fix done (keeper_spot's last fallback, an unchecked near spot, removed: the far side pulled
nearer and along is tried, else the far side as before). Left as notes: in first person the heap may lie behind the
player (as the old fixed bearing could); the heap's remembered player is the last room's until the crowd is laid out.
Pictures: storage-notes/ui-package-5-2026-11-12/before and after on the desktop.

Decided by Fable, 2026-11-12, user asleep:
- Q1 keeper frame: the keeper stands ahead along the view's look and passes the view's own seen test (one rule at the
  source), re-laid on entry and on a view switch, not on every camera turn.
- Q2 click on the own figure by the heap: both -- the heap keeps clear of the player's figure (the substantive fix) and
  the own figure is picked before the ground stack and does nothing (no card, no tooltip).
- Q3 the mounted bulletin board: out of scope; a new ticket (FIX.460) draws mounted
  fixtures on a wall per the words, the fireplace (drawn on its hearth and also a heap row) with it.

Live check pending for the user: FIX.140's direct click on the innkeeper at the Crown of Arnor Inn in live play (no live
test through the user's character while the user was away).

Slice (2026-12-04, branch fix/lane7-figures, FIX.806): not solved further here. The keeper's spot now reads the one floor
rule (FigureFloor) and keeps off the doorways (FIX.364); the board/heap clearance, label stacking and figure-first pick
stand as before (keeper_in_view_smoke). Left: the live click check, the mounted board (FIX.460), and the verifier's
doubled Innkeeper/Barman with `#mobs theory` (theory mobs drawn beside the live crowd in a capture; not looked at here).

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> the off-screen pictures of 3926 show no innkeeper and no labels at all, so his spot, the labels and the click cannot be seen

Look at: room 3926 with its mobs present (live or a capture that places the innkeeper): his figure clear of the bulletin board, labels apart, a click on him opens his card

Pictures:
- <storage>/ticket-shots/2026-11-25-0347/FIX.347/3926-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.347/3926-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.347/3926-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.347/3926-close.png

## Capture (FEAT.355)

What tools/verify_tickets.py sets up for this ticket's pictures: the innkeeper's spot with the room's mobs, and the room's
objects lying there (#ground, FIX.347 2026-11-25: the bulletin board and the fireplace in the heap, as the live drive had them).

Capture room: 3926
Capture set-up: #mobs theory; #ground bulletin board, fireplace

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> in the Crown of Arnor Inn the innkeeper stands by the west wall with his own label, clear of the others, but the pictures show no bulletin board, no 'On the ground' heap and no click, so the original complaint (keeper on the board, click opening the ground stack instead of his card) cannot be seen; at play distance the inn's labels still print over each other ('Experienced Dunadan officer' over 'Docile horse')

Look at: room 3926 with its mobs and its objects (bulletin board, fireplace heap): the innkeeper clear of the board, labels apart at play distance, and a click on his figure opening his card (20 copper a day), not the ground stack

Pictures:
- <storage>/tmp/tickets-setup2/FIX.347/3926-play-north.png
- <storage>/tmp/tickets-setup2/FIX.347/3926-play-south.png
- <storage>/tmp/tickets-setup2/FIX.347/3926-overview.png
- <storage>/tmp/tickets-setup2/FIX.347/3926-close.png

## Fix 2026-11-25 (solo warrior batch 4, branch fix/inn-labels-347; user away, decided by the worker)

The labels: one rule for every room and every view. The words' crowding (LabelKinds.declutter(), FEAT.299) ran in third
person only, so in the high view -- the play camera of the pictures -- nothing gave way and the inn's names printed over
each other. Now:
- The crowding runs in every view (the reach and the size settings stay third person's).
- A figure's name (Nameplate, `liftable`) whose place is taken stacks a line higher, up to LabelKinds.LIFT_STEPS (3) lines,
  before it gives way (LabelKinds.laid(): greedy by importance, then nearness to the figure; a word clear where it stands
  keeps its place; kept boxes never meet). The lift eases in at LIFT_SPEED; the word's box for the layout is its own place.
- The heap's and the herb patch's rows of pictures and names (GroundItemsView.RowWords) are fixed words: laid first, never
  moved or hidden, so the figures' names stack or give way clear of the "On the ground" names.
Decisions: stack up only (a name below its head would cover the figure); three lines at most, then the lesser name
fades as before (the room panel lists everyone); no shortening (names already wrap at three lines, Nameplate).
The heap and the click: the keeper's spot keeps off the heap and the pick is figure first (2026-11-03/12 above; rule tests
keeper_in_view_smoke, notables_smoke). For the judge to see it, the capture console has `#ground NAME, NAME|off` (laid
again after every #goto), allowed as `@ground` in tools/verify_capture.sh and reset by tools/verify_tickets.py; this
ticket's Capture set-up line lays the bulletin board and the fireplace. The click itself is not in a picture (the console
has no click command yet); its rule test is keeper_in_view_smoke.
The capture console's camera_settled waits for the names to be laid (LabelKinds.at_rest()): a first capture caught names
still easing apart. Pictures (this branch, off screen, @mobs theory, @ground at 3926): <storage>/tmp/labels347/after/ --
3926-play-north/south and 3926-close (the officer and the docile horse apart, the fireplace's row clear, the innkeeper by
the west wall with his own label), 117080 and 3920 play north/south; the before is <storage>/tmp/tickets-setup2/FIX.347/.
Rule tests: readable_size_smoke (high view gives way; two names on one spot stack and never meet; the box is the own
place; a fixed row is kept and names stack clear of it; eight names on one spot: four drawn, stacked, the rest give way).

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Failed twice before. The click on the innkeeper cannot be seen in stills (live check pending). No bulletin-board label is visible, and the play views are flooded with overlapping name labels. The close view shows two Innkeeper and two Barman figures.

Look at: live click on the innkeeper at 3926; label crowding in play views; the doubled Innkeeper/Barman

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.347/3926-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.347/3926-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.347/3926-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.347/3926-close.png

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit 930dc4d65; main commit 0a0df0bb6: FIX.347: keeper spot and ico

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: main 0a0df0bb6 "FIX.347: keeper spot and ico..." per sweep note; 2026-11-26 shots not judged
