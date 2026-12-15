---
id: "FIX.1156"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f57870684d67 2026-12-15"
stage: "user"
branch: "chore/tests-dec15"
stage_note: "verified by shots 2026-12-15: Yes. In 52-close the loaded cart at lower left sits on its wheels clear of the wall and neighbouring props. Both play directions show a clear central route to t"
---

# FIX.1156 — Mine cart extends beyond its reserved placement width

## Goal and scope

The mine cart introduced by FEAT.612 (grounded props) can extend sideways outside the space reserved for it.
The model and its orientation must fit the footprint used to keep carts clear of walls and paths.

The cart dimensions come from `data/props/rules.json` under `kinds.mine_cart`.
`src/runtime/rooms/prop_slots.gd` computes the occupied circles in `footprints`.
The facts registry has no separate row for this prop's dimensions.

## Acceptance

- The drawn cart fits the width and length of its reservation and stands on the floor.
- Its occupied circles clear stairs, room edges and walking space.
- Keep the existing footprint tolerances. Inspect a whole furnished room with the corrected cart.

## Validation

Capture room: 52

Run `tests/run_all.sh --no-cache props_smoke` and `tools/quick_gate.sh --add-test=props_smoke`.

## Decisions and evidence

Main at `2133fd5f96` reports the same failure as the test cleanup. Synthetic room 75 draws
`vis612_mine_cart_ore` at 1.650035 wide, 1.276442 tall and 0.975211 deep. The radius is 0.6
and the reserved length runs along Z. Even with the 0.05 tolerance the permitted width is 1.25.
The obsolete minimum model length is independent of this failure.

## Handoff / resume

On 2026-12-15 the prop piece was turned by a quarter turn around Y. The existing model, scale,
slot yaw, radius, length and clearance tolerances are unchanged. The new local bounds measure
0.975217 across and 1.650038 along the row of clearance circles.

The uncached props smoke passed 69,033 checks. Before and after space dumps agreed across 1,425 spaces
and 30,057 rooms. Four stale spaces were reported both times. The default fingerprint fixture refused stale
front stairs, so the comparison used explicit room IDs from the shipped map. Of 31 rooms whose baked rows
mention carts and five controls, 11 rooms changed. All changed lines belonged to 17 cart nodes and their
mesh children. Every drawn cart measured within the reservation. The fingerprint tool warned that it had
no accent seeding. A whole-room visual check is still due after landing.

The parallel performance branch also recorded the mine cart width issue as FIX.1154.

## Verification 2026-12-15: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1156/2026-12-15-52-play-north.png
- <keep>/finds/after-pictures/FIX.1156/2026-12-15-52-play-south.png
- <keep>/finds/after-pictures/FIX.1156/2026-12-15-52-overview.png
- <keep>/finds/after-pictures/FIX.1156/2026-12-15-52-close.png
