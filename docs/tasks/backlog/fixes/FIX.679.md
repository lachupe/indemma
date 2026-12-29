---
id: "FIX.679"
kind: "fix"
status: "done"
priority: "P2"
area: "render/caves"
renamed_from: []
owner: "unassigned"
verification: {"visual": "110036: no outside water in the cave view"}
topic_plan: "self"
fast_check: "test_no_outside_water_in_cave.py"
deep_check: "capture 110036"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.679 — Smugglers Burrow 110036: the outside stream (6326) is drawn into the cave view as dark flat wings
## Goal and scope

Found by the cave shell census (tools/cave_shell_census.py, 2026-11-28) while checking FIX.655: 110036 (Smugglers' Burrow)
lands in no shell class (its roof is there now), yet the 11-27 verifier pictures show dark flat "wings" in the cave view. They
lie outside the shell's whole extent (the burrow's shell spans x 355.3-359.6; the wings run west of it along the outline of the
stream at 6326): most likely the outside stream's water drawn into the cave view. Find what draws that water there (the
water layer, the distant tiles or the land's river under a roof) and keep outside water out of a roofed cave's view.

## Acceptance

- At 110036 (and 110035) the cave view shows no outside water; the stream at 6326 is still drawn from outside.
- A rule, not a case: no water of an outdoor room is drawn inside a cave room's view (a check over the map or a test).

## Validation

Off-screen pictures of 110036 before/after; plain quick_gate.

Named checks: a new test: test_no_outside_water_in_cave.py (to be written by the fix: no water of an outdoor room is drawn inside a roofed cave room's view).

## Decisions and evidence

- Census evidence on FIX.655 (Decisions line of 2026-11-28).

## Handoff / resume

Updated: 2026-11-28 Europe/Berlin
Commit: none
Implemented: nothing yet (filed).
Validation: none
Next action: find the drawer of the wings.
Blockers / unverified: the water explanation is a guess from the shell's extent.

## Capture

Capture rooms: 110036, 110035, 6326
Look from the west at the burrow and the stream.
## State 2026-12-17 (old-bugs batch 11)

FIX.655 (closed 2026-12-11 in the bulk close, not re-verified) changed 110035 and 110036 a lot since the wings were seen (11-28).
FIX.816's verifier looked at 110036 on 2026-12-07 ("natural caves, as their names say") without naming wings, but was not asked to look
for them. Not judgeable from code: picture wanted on today's main, 110036 overview and play-south (the two views where the 11-28 verifier
saw the dark flat slabs west of the shell), noon. If they are still there, find their drawer from the picture's node dump.

## Pictures of main 220527f020, 2026-12-25

The two views asked for on 2026-12-17 (overview and play view of 110036, noon: r110036-over.png, r110036-play.png in storage/rented/results/tmp-shots-bugfix-main-1224-1224-235450-3940171/pics) show no dark flat wings and no outside water. The worker also found, checked by Bugfixing in world_terrain.gd, that the outdoor world is hidden while a space's frame is drawn, so the stream of 6326 cannot be drawn there. No code changed. Not photographed: 110035 and the look from the west. Proposed: close as no longer seen; needs someone other than Bugfixing to confirm.

## Look 2026-12-25

Not decided by the pictures of the 10:15 bake: see storage/topics/bugfixing-1224b/look-findings.md for what is still to be looked at.

## Finding 2026-12-25 evening (Bugfixing)

No code changed. No outside water in any of eight pictures of 110035 and 110036 on main c563da061d (storage/rented/results/main-1225-204815-446709/pics, opened). The flat olive plane is the ground outside the cave's mouth to the south (InstanceSurround Ground, way_tiles()), laid on purpose and held by instance_surround_smoke; a small strip shows through the mouth, more with the camera turned to the side. Proposed: close as not a fault; the look of that ground (plain, straight far edge) would be a choice for the user and serves 1136 ways in 779 frames.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Plain ground seen outside, if anyone wants it changed.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
