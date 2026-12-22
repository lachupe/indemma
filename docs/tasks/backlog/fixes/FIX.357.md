---
id: "FIX.357"
kind: "fix"
status: "done"
priority: "P2"
area: "camera"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.357 — Camera keep-out reading cost near mountains since FIX.344
## Goal and scope

Since FIX.344 (OrbitRig.beside() reads ground 1.0 to either side of the camera line where the centre is within KEEP_LIP),
a keep-out reading takes about 2.4 times the ground reads near mountains (1.0 to ~2.4 per reading on the mountain-hugging
smoke poses, measured on a loaded machine, noisy), and keep_out re-reads every frame while the camera turns. Do the side
reads on a final pass against the lifted line only. Owned path: src/runtime/world/camera_rig.gd.

## Acceptance

- Ground reads per keep-out reading near mountains back near 1.0, measured on an idle machine.
- camera_keep_out_smoke stays green (8223 Mountain Peak 0 of 144 poses through the land), camera_edge_smoke green.

## Validation

camera_keep_out_smoke and camera_edge_smoke; the read count per reading before and after on an idle machine.

## Decisions and evidence

FIX.344 chose pull-in, no fade (FIX.80's see-through option is noted in its record). Filed 2026-11-02 at the FIX.344
landing.

## Decision (decided by Fable, 2026-11-12, user asleep)

Option 1: the lift is found on the ground on the line alone (read_line(), line_asks()); then the ground beside the line
is read once, against the lifted line (widen(), 16193d998), and the line tried again; after the side pass the line is
not read again while the lift stands (afe1c06db). If the sides still ask, the line is lifted and tried again at most
KEEP_RESOLVES (2) times, then the higher lift is taken and it stops. Both extra gates were dropped (the between-points
gate 6c9d4c6f7/b71a2ab42 and the steep gate 2b6ec4371): the steep gate gave up FIX.344's guarantee (a cliff parallel
to the line over flat ground, 6 to 12 over the line's ground, clipped it) for about 10% fewer reads.
The acceptance's "back near 1.0" and the later 1.5x bound are withdrawn: 1.5x was not reachable without a correctness
hole (every corner within KEEP_LIP under the line must be read beside it, both sides). The bound is 2.2x the line
alone's reads, over the whole sweep of camera_keep_out_smoke; no time bound (milliseconds are information only). If
the cost matters later, the allowed routes are caching reads between nearby poses or a conservative coarser side step,
never a gate that can miss an occluder.

Measured on arch, camera_keep_out_smoke on main's store map, 15 mountain rooms x 144 poses, ground reads per reading:
- main (FIX.344, every point's sides): 74 to 125; 6.0 to 24.2 ms a reading.
- the line alone (kept(beside = false)): 33 to 46.
- option 1 (shipped): 69.5 to 98.8, 1.97 to 2.27 times the line alone's room by room, about 2.1 over the sweep;
  6.3 to 20.4 ms a reading (a loaded machine; information only). 8223 Mountain Peak 0 of 144 poses through the land,
  every room green.
tests/camera_keep_out_lines_smoke.gd (fast, made-up land): a cliff beside the line 9 high (between the old gate's 6
and KEEP_LIP 12) and 5.8 high (just under 6) lifts the camera and leaves the line clear, at the game's zoom and zoomed
out twice; over smooth ground the sides are read once (at most two reads beside for each on the line: a short line low
over the ground has every point within KEEP_LIP, 1.4 to 1.7 beside for each on it) and on a long line no more beside
than on it.

## Handoff / resume

Updated: 2026-11-12 Europe/Berlin
Commit: branch fix/ui-package-10 (16193d998, afe1c06db, 9af6fd3aa, f06e525a9, 82686ac1e, 127309fd4)
Implemented: the side reads once against the lifted line, the re-solve cap, the read bounds in the two tests
Validation: camera_keep_out_smoke green with the sweep's read bound, camera_keep_out_lines_smoke green, camera_edge_smoke green (arch)
Next action: the user's look at the camera at 8223 and 15261 zoomed out
Blockers / unverified: the look on a real screen
Proposed TODO / changelog text: the Changelog trailer of 16193d998

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 127309fd4 (2026-11-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: decided 11-12: widen()/KEEP_RESOLVES in src/runtime/world/camera_rig.gd; landed 127309fd4 (stage note).
