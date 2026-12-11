---
id: "FIX.799"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d87dd699b719 2026-12-03"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.799 — Cave mouth holds: 266 lines held 'mouth' with no piece, prove them by spans (T4)
## Goal and scope

The side pass holds 266 land lines "mouth" (side_pieces.run(), side_small.under_mouth(): the cave mouth's lip of land on the side line)
and lays no piece on them; side_checks.holder_stands() proves the hold without looking (any reason but model/twin returns True). Some of
them may be open lines the player can walk past. Measured 2026-12-02 in storage/houses-sides-1202/census.txt (held "mouth" with no piece: 266).

The houses track (FEAT.271 plot, FIX.793 T4) proves icon and gem holds by the spans their model stands on (bake/side_takers.py,
side_checks.holds_cover(): no open stretch over GAP_MOST outside the spans). Fable's review (2026-12-02, storage/houses-sides-1202/
fable-review.md) kept mouths out of that track: "If T4 turns red on mouths, that is a new ticket, not a wider slice."

Owned paths: bake/side_small.py (under_mouth, face_spans, mouth_spans), bake/side_pieces.py run() (the "mouth" hold), bake/side_checks.py
SPAN_HOLDERS. Coordinate with Cities (FIX.793 S3 owns the rest of T4: mouth and frame_left).

## Acceptance

- A "mouth" hold is proven by holds_cover() on the spans the mouth's laid land stands on (mouth_spans()), the rest laid as a course, as
  E21 rule 2 (face_spans(), `trimmed`) already does for a mouth's own face; one path for both.
- T0 lists every "mouth" hold left open; the count goes to 0 by rule, with no recorded number.

## Validation

tests/test_side_takers.py style contract tests; a side_pieces dry run (report) before/after; quick_gate.

## Decisions and evidence

- Fable's houses review (2026-12-02): one span rule for every holder; mouths out of the houses track's scope.

## Handoff / resume

Updated: 2026-12-03 (Cities, fix/walls-s4-793)
Commit: fix/walls-s4-793 (with FIX.793 S4a)
Implemented: side_small.mouth_hold(): a side held "mouth" carries the spans the mouth's laid land stands on (mouth_spans(), the face's
footprint or the closed side's), proven by holds_cover() (SPAN_HOLDERS gains "mouth": unproven_holds() fails one left open); where the land
leaves more than GAP_MOST open the side is laid as its course past the spans (the `trimmed` path of E21 rule 2, one path for both). A cave
way's own face drawn as the knob is held "knob" (the rock is that way; no footprint to prove).
Validation: side trial on the S3 edges: held "mouth" 160 -> 115, the rest laid as their course past the mouth; T0-T10 0; tests MouthHold in
tests/test_side_small.py.
Next action: E4 slice (fix/holds-proof-799), below.
Blockers / unverified: whether a lip the land lays on the line is walkable in play (the census reads it closed).

PARTLY (Fable's review, 2026-12-03): S4 proved the mouth only; holder_stands() still ended `return True` for every other reason, so this
ticket does not close with fix/walls-s4-793 (its commit's `Fixes:` trailer notwithstanding).

Slice E4 (Cities, 2026-12-03, fix/holds-proof-799): every held reason has its proof, or it is none. side_checks.HOLD_PROOFS names the
proof per reason (SPANS mouth, icon, gem, bridge; MODEL; TWIN; COVERED stretch; WAY open, knob, aloft, ring, over_wall, small_room; OPEN_BY
unstated, sea_cliff, fall_air, drop; DRAWER miniature, frame_left, kit_client, kit_in_way); a reason it does not name proves nothing. A
bridge's deck sides by the deck's spans (side_small.deck_spans()); a fall's and a drop's by their deciders' open_by; DRAWER by
tools/side_closers_census.py after the bake. Fact side.hold. Measured (<storage>/cities-icons/fix799-holds-measure.md): of 1,385 holds,
917 were on their word; after the proofs the stage leaves 0 unproven, and the census finds 6 DRAWER sides open: 4 miniature sides of
open-air rooms (2422 W, 7860 E, 7868 E / 8193 W, 8193 E: the frame's land closes them) and 2 flush-only sides (102652 S kit_client, a
timber building; 1618 W / 1619 E frame_left, an elven cave). Nothing is laid yet (the coordinator: counts and views first).
Not yet: laying an unproven hold's side (after the views); the census's `held` cause failing in a test.

E4 views (2026-12-03, fresh Sonnet verifier, <storage>/cities-icons/f799-views/VERDICT.md): of the 6 DRAWER sides the census read open,
102652 S (kit_client, a roofed timber building) is a MISSING_WALL; 1618 W / 1619 E (frame_left, the Havens shore) and 2422 W (miniature,
open air) read CLOSED_OK. Cause (found after the views): the DRAWER reasons kit_client, frame_left and kit_in_way say "the room's own
builders keep this side", but the client takes every held key but `sea_cliff` (SidePieces.CLIENT_HELD) as another drawer's and builds
nothing there; the 98 others are closed by other keys' pieces on their line by chance. Next (approved by the coordinator): DRAWER holds
are proven at the stage as COVERED (another key's pieces cover the line, side_stretches.covered()); one not covered is laid as its own
side by the stage (the room's kit wall or its course), never held; the census's `held` cause fails in the after-bake tests.

coordinator, 12-03, (A); (B) refused per Fable's review

user, 12-03 (rule): a miniature or instance (space/place logo or entrance front) behind a stretch of a side always owns it; precedence at
the top of plan(). The user's words: "It just is a bit more complicated sometimes - there might be a miniature or instance logo behind. In
this case the miniatore or instance should always take ownership though" (ADR 0234).

Slice (A) round 5 (Cities worker, 2026-12-03): candidates, then owners, built. side_pieces.prepare() / candidates() (pure, key-seeded, writes
nothing; a test lays every key twice) / commit(); side_stretches.plan() on the candidates' cover (bare()), a miniature or instance behind
first (behind_instance()), the ring where it is a line's closure next; side_stretches.islands() the one reading of where a key lays for the
plan and for T10 (reach() deleted); city_ring.plan_ring() before any key, tower_spans() (a gate tower's footprint as spans laid round),
place_rings() on the candidates; clear_towers(), the gate's enclosure drop and the unrested pass after laying deleted (facts
side.stretch_owner forbids them). A key left with nothing of its own is held `stretch` when covered() proves it (others' islands, the ways,
its own closed spans); a way laying nothing is held `open` (WAY). Trial 16 (side stage on FIX.833's edges): T0 land 0, T10 0, holds
unproven 0; frames T0 1: 1618 W / 1619 E (FIX.843's hand line mapedit1119-havens-rocky-crag: its family alone, Fable's call C, and nothing of
it fits; no other key on its line). Miniature/instance rank: 80 stretches change owner. Views: <storage>/cities-icons/f799a-views/views.txt.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 102652 1618 2422 (the DRAWER sides the E4 views read: south, west, west)

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 102652 still stands open. Its stone-paved floor has no wall on any side, the south included, and a black, undrawn square fills the east half of its rectangle (102652-close, 102652-play-south, both brightened). 1618's pier meets the shore land at the west (1618-close). 2422 is too dark to read (night).

Look at: room 102652, eye height in daylight toward the south and the east; room 2422 in daylight, west side

Pictures:
- <storage>/ticket-shots/shots1207-r0/FIX.799/102652-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/102652-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/102652-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/102652-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/1618-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/1618-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/1618-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/1618-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/2422-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/2422-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/2422-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.799/2422-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (d87dd699b7 2026-12-03 FIX.793 S4a: one course a stretch (side_stretches owner, T10); FIX.799); not re-verified by picture.
