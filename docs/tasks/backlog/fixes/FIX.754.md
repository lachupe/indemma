---
id: "FIX.754"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "b5d85a693a3c 2026-12-04"
stage: "fixing"
branch: "fix/lane7-props-drawing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.754 — Scattered bones, skulls and armour drawn as props do not change with zoom (the amount rule rises only for cover kinds on the dial)
## Goal and scope

The user, 2026-11-26, at A Scorched Trail 17755 (MAPEDIT.1243): "the skulls and bones here do not seem to react on zooming in
and out. Shouldn't they?" The room's words: "you see the charred bones and armour scattered on the ground" (amount `many`).

The user's amount rule of 2026-11-17 (FEAT.306, "Amount is per installation, from the words"): scattered pieces rise
clearly when zooming in, littered ones far more. That rule acts on the dial, but `bones` is a registry kind drawn by the
`props` builder (data/props/registry.json), and "Props are not on the dial (no multimesh)" (FEAT.306): so scattered or
littered bones, skulls and armour stand the same few pieces at every zoom. Related: MAPEDIT.1000 ("countless bones and
skulls, moaaar!"), MAPEDIT.198 ("LITTERED with decaying corpses of animals and bones").

Fix at the source: one rule for every kind whose installation's amount is `many` or `littered`, whichever builder draws
it (props or cover): it stands on the dial and rises by its amount; a counted prop stays exactly n.

## Acceptance

- At 17755 the bones and armour pieces grow in number when zooming in and thin when zooming out, as the cover kinds do.
- A counted prop ("a skull", "two lamps") never changes with zoom.
- A check forbids a `many`/`littered` installation that no dial rank owns.

## Validation

The dial smoke (tests/filler_dial_smoke.gd) extended; quick_gate; pictures of 17755 near and far.

## Decisions and evidence

Found by the map-edit worker of 2026-12-01 (branch mapedit/land-200-100-1201) from MAPEDIT.1243.

## Handoff / resume

Updated: 2026-12-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: find where props of amount many/littered are placed (PropAmounts, PiecePlacer) and put them on the dial
Blockers / unverified: whether bones at 17755 come from the props builder or a cover row (read from the code, not seen)

Slice 1 (Lane 7 props drawing, 2026-12-04, fix/lane7-props-drawing): a scattered or littered prop's spares are on the dial.
PiecePlacer.thinning() (the one rank owner) gives each spare past ceil(pieces / the amount row's `near`) the t at which it has
thinned out (between the dial's starts, the last first); PropAmounts.expand() writes it (DIAL_END); MapProps.build() hands those
holders to DialRanks.thin() (room meta THINNED) and DialFollow.hold_thinned() draws them each frame at DistanceDial.faded_at() (the
extra ranks' smoothstep reversed): all near, fewer far, counted and few never. Check tests/prop_amount_dial_smoke.gd (every kind that
scatters, many and littered: near > far >= 1; counted/one/few carry no rank). Facts row prop.amount_dial. Design choice (nodes on the
dial, not the cover's batches) and the open question of direction (props thin far, the cover's extra ranks grow far) are written
for Fable's review in <storage>/houses-sides-1202/lane7/PROPS-DRAWING.md. Not done: pictures of 17755 near and far; kinds that do
not scatter (scatter_max <= 1, arranged) stand one piece whatever the amount.

Confirmed by the user, 2026-12-04 (relayed by the Coordinator), of Fable's taste calls in the lane 7 review: many/littered props show every copy near and a half or a third far (PiecePlacer.thinning()); the cover follows in FIX.873. The user's words:
"Agree, i thought second was already done".

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 17755 (A Scorched Trail: bones near and far)
Capture views: far

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the same skulls, ribs and bones stand at the same spots at every zoom: close at 16 m (17755-close), play at 46 m (17755-play-north, cropped to the same area) and overview at 120 m (17755-overview, cropped). Zooming in adds no pieces. 17755-far is too far to count.

Look at: room 17755 A Scorched Trail in daylight, one fixed framing on the trail at three zooms (16, 46 and 120 m), cropped to the same area so the skulls can be counted

Pictures:
- <storage>/ticket-shots/shots1207-r0/FIX.754/17755-play-north.png
- <storage>/ticket-shots/shots1207-r0/FIX.754/17755-play-south.png
- <storage>/ticket-shots/shots1207-r0/FIX.754/17755-overview.png
- <storage>/ticket-shots/shots1207-r0/FIX.754/17755-close.png
- <storage>/ticket-shots/shots1207-r0/FIX.754/17755-far.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (b5d85a693a 2026-12-04 Props clear the floor they stand on; scattered props thin out on the d); not re-verified by picture.
