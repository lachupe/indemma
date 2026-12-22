---
id: "FIX.344"
kind: "fix"
status: "done"
priority: "P2"
area: "camera/land"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.344 — The camera's line to the body goes through the land at 8223 (Mountain Peak) on release 2026-11-01g's land
## Goal and scope

Release 2026-11-01g landed with one new map-tier red. It was let in for the night because it is cosmetic (the
Coordinator, 2026-11-02), and the user may still refuse it.
- camera_keep_out_smoke: "At 8223 (Mountain Peak) the line from the camera to the body is clear of the land in every
  pose (2 of 144 through it, worst -6.37)".
- Deterministic (a lone rerun gives the same numbers). Green on main before g (3657ef12c).
- Cause: g's land, not its code.
  - E (bake/surface-native) gave the same bytes in its proof bakes.
  - g's world differs from main's in 41 of 837 files. The land changes are the pandora-seed-only bake inputs
    (89ea96f04), the pits 118572/118574 as cliff sides (d20ab16f1), and 8580 north read steep in the bake input.

## Acceptance

- The camera at 8223 keeps clear of the land in every pose. Either the land round the peak lets the line through, or
  the camera's keep-out handles that pose. The 0.25 over-allowance is not raised for one room.

## Validation

camera_keep_out_smoke on the map tier; the release compare if the fix changes the land.

## State (2026-11-12, ThinkPad UI-10 worker)

Found already fixed: 6e40ae6fc (2026-11-02, on main) holds it; the record was left `open`. camera_keep_out_smoke on
main's store map at a6574ba7c (arch, 2026-11-12): 8223 Mountain Peak 0 of 144 poses through the land, every room green.
FIX.357 (same package) moved the side reads to one pass against the lifted line; the smoke stays 0 of 144 at 8223.
Set to needs-verification for the user's look at 8223 (pictures in storage-notes/ui-package-10-2026-11-12/ on the test machine).

## Done (2026-11-02)

Cause: the keep-out, not the land. At 8223 (pitch 0.25, yaw 6.02) the line ran along the edge of a plateau 10 over
the body and clipped its corner for less than 0.4 along the line. OrbitRig.kept() read the ground only on the line;
between two of the always-read points (3.3 apart) the points were skipped as far under the line, and the points that
were read, 1.1 apart, fell either side of the corner. The test (0.5 apart) hit it.
Fix, in the one path (OrbitRig.kept(), the new OrbitRig.beside()): each ground reading is the higher of the line's
point and the ground KEEP_SIDE (1.0) to either side of it, so a corner or a thin wall beside the line asks for the
lift (or the pull in) as the land under it does. No land is reshaped; the 0.25 over-allowance is unchanged. The
camera reads three times as many grounds per reading (a reading measured 10 ms and 35 ms under load; the timing
check only warns).
camera_keep_out_smoke is unchanged: it asserts the rule on the store map and 8223 is 0 of 144 through the land.
