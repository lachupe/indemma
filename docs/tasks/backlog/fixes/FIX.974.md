---
id: "FIX.974"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e7da7a711f 2026-12-17"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_cave_owner_census.py", "test_frame_land.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "e7da7a711f 2026-12-17", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.974 --session=NAME)"
implementers: ["session of commit 037fc7cf56, name not recorded"]
---

# FIX.974 — The cave shell's plane of who owns the rock is storey-blind: kept rooms of other storeys claim a shell room's edge (37221, 34322, 41092)
## Goal and scope

sloping_runs_smoke (map tier), rock-at-edge: "the rock at a room's edge stands at that edge's floor". After
fix/shell-joined-floor (FIX.970) exactly three points remain, each 0.1 past a shell room's closed side at the side's middle:

| room | storey | side | the surround's ground | the shell's floor | claimed in the plane by (kept rooms, their storey) |
|---|---|---|---|---|---|
| 37221 | 14 | west | 66.70 | 67.62 | 37599 (-5), 37800 and 37801 (8) |
| 34322 | 0 | north | 0.00 | 1.06 | 36309 (4), 36314 and 36315 (14), 37443 (-3), 37886 (-6), 38024 (-5) |
| 41092 | -6 | south | -25.30 | -24.53 | 41093 (-7) |

On the room's own storey nothing stands across those sides. The shell's floor rises to meet its wall there (mesh.floor_field(),
FOOT_WIDTH 2.4, FOOT_RISE 0.55 with the roll), and its wall stands past the side. But the bake's plane of who owns the rock
(bake/frame_land.py shell_rock() and nearer(), the frame's ShellPlane, FIX.652 option C) is one 2D bit plane over every storey: a
point past the side lies inside a kept room's rectangle on another storey, so nearer() gives it to the land, and the runtime
surround (SurroundField.shell_at(), s_shell false) draws its rock there, at the room's floor. Probe on main 0793218f5a's world:
has_shell_plane true, s_inside false, s_shell false at all three points.

This is FIX.682's root (one plane per frame over every storey) seen from a shell room's closed side.

Owned paths: bake/frame_land.py (shell_rock, nearer, shell_plane, ShellPlane in the frame land file), the runtime reader
(FrameLandFile.shell_plane(), src/runtime/world/surround_field.gd shell_at()), tests/sloping_runs_smoke.gd.

Fact and owner: the FIX.652 option C row (who owns the rock in a shell frame), owner bake/frame_land.py shell_rock(); this ticket
makes it per storey.

## Acceptance

- The plane knows storeys: a point belongs to the shell's rock or the surround by the rooms of the storey the surround draws,
  never by a kept room of another storey.
- rock-at-edge in sloping_runs_smoke holds no point at 37221 west, 34322 north, 41092 south; no exclusion in the check.
- The file's cost per storey is stated before building (which storeys need a plane at all), and the runtime reads one plane
  per drawn storey.

## Validation

Size first (file bytes per storey, frames with more than one shell storey). Then a Python rule test on a made-up frame of two
storeys (a kept room under a shell room's closed side does not take the band), the package bake, sloping_runs_smoke on the
baked world.

## Decisions and evidence

- 2026-12-07, the bake reshaping coordinator: option (B), a plane per storey, as its own ticket and branch, sized first; not a
  per-storey band inside the storey-blind plane (that would take the ground from the kept room on the other storey). 37221,
  34322 and 41092 stay old reds on rock-at-edge until it lands.
- Evidence: the smoke with the surround's state printed at each point (storage tmp sr-sjf5.log), and nearer()'s rectangles read
  from edges.json.gz of the same world.

## Diagnosis (2026-12-09, the after-bake worker)

- 13 of the reds were the test fixes of hunt/integ that never reached main (merged on fix/after-bake-faults). For the rest, not proven: the surround of a tilted room may leave out a neighbour's relief (InstanceSurround.gather_some, the `apart` gate). Nothing was run for it. Left: the rest.

## Re-check 2026-12-17 (old bugs batch 22): still real, sized

On origin/main c2edf61d5d, `shell_plane()` and `nearer()` in bake/side_pieces/frame_land.py are still one 2D plane per frame, and src/runtime/world/surround_field.gd `shell_at()` reads it without a storey. FIX.1065 (136bb805dc, inside_rock) did not change that.

Size, measured on data/world:
- 591 shell frames, of which 163 have more than one storey.
- The planes' raw bits are 2,267,472 bytes today; one plane per storey would be about 8.4 MB raw.
- frame_land.bin is 139,031 bytes in all, since the planes are packed (packbits, then the file's codec), so the file grows by far less than the raw figure.

The change needs three parts and a coordinator bake:
- the format: a plane per storey in encode() and decode();
- the reader: FrameLandFile.shell_plane() and SurroundField.shell_at() take the storey the surround draws;
- tests/sloping_runs_smoke.gd.

## Handoff / resume

Updated: 2026-12-17
Commit: none
Implemented: nothing
Validation: none
Next action: a plane per storey in frame_land encode/decode and the runtime reader; coordinator bake; sloping_runs_smoke
Blockers / unverified: needs a bake

2026-12-17, fix/974-shell-plane-storeys-1217: one shell plane per storey (frame_land.bin schema 5), by that storey's rooms alone;
the bake writes and the game reads the storey drawn; an older file is refused. rooms.surround_gives_way() and closing_sides() per
storey too. Rule tests on a made-up two-storey frame (tests/test_frame_land.py ShellPlaneStoreys). Dry run on today's world: 134 of
591 shell frames change rock (129 on a shell storey), the three points become the shell's; frame_land.bin 139,031 -> 162,467 bytes.
Left: the package bake, sloping_runs_smoke on it (back in the map tier), pictures of a Moria two-storey cave (room and eye view).
Follow-up: frame_land.make()'s land SHELL kind is still storey-blind (one land plane a frame).

## 2026-12-09: still red on the first bake after the edges port, and 38115 is new

sloping_runs_smoke is parked on hunt/integ for the huntbake landing (the user: "Disable, land"; `# tier: parked`, run by name).
Solo run on the new bake, the map opened as the game opens it; failing checks verbatim:

- `Round 41110/37211/37206 the rock at a room's edge stands at that edge's floor: 1 of 475 do not, 37221 side 0 at 0: the rock's ground 66.70, the floor 67.62`
- `Round 34356 ...: 5 of 712 (38115 sides 1 and 2: rock 0.00, floor 0.46-0.52)`
- `Round 37880 ...: 41092 side 3: rock -25.30, floor -24.53`

Real fault or stale test: a real fault on the new bake. 37221 and 41092 are this record's points with the same numbers; 38115
(sides 1 and 2, 5 points) is new and 34322 is not in the list any more. The stale part is done: 13 of the 18 reds were the test
laying the map out with the bake's LayoutPipeline and drawing with the game's baked readers, fixed in the test (BakedMapLoad).
Suspected cause (the triage's reading, not proven): cave floors or the cave shell's edge heights, 0.5-0.9 under or over the floor.
Acceptance added: sloping_runs_smoke green on the current bake and back in the map tier.
Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md`.

Capture rooms: 37221, 38115, 41092

Review round (F1, F2): make()'s land kind SHELL now takes the shell's rock on the storey of the room each point's land comes from
(frame_land.storey_rock(), the one rule of the shell plane and of SHELL), so a footing room's land is never taken by a cave a storey
over or under. Dry run on today's world: 54 of 591 shell frames change land kinds (157,062 points leave SHELL). Tests added: a footing
room over a cave a storey down keeps its land (test_frame_land); a kept room on another storey never keeps the rock, for
surround_gives_way and closing_sides (test_cave_owner_census). Facts rows frame.land_rock and frame.shell_rock updated, owner
frame_land.py:storey_rock. Still needs a bake and pictures.

## Audit 2026-12-20

Moved from stale `gate` to `needs-verification` / `shots`: `e7da7a711f` (merge `90e29f44c7`) is on `origin/main`.

## Carried over from FIX.682 (2026-12-21)

Pictures wanted after the bake: 120784 from inside toward west, 119035 toward north and south, 60832 toward east and south. Acceptance: census ruined_gaps_void = 0 (5 sides, 3 rooms when filed); no ruined kit side faces no rock where the plane gives way.

## Refresh 2026-12-22

`sloping_runs_smoke`, this ticket's acceptance, is still marked "parked" in tests/tiers.txt, so no gate runs it. Before closing: run it by name on the current bake and put it back in the map tier. The handoff ("Implemented: nothing") is older than the landing e7da7a711f.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: e7da7a711f. That is the landed commit. Verdict: LAND, after one round with verdict FIX. Original: <storage>/ticket-analysis-1216/review-974.md.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_cave_owner_census.py, test_frame_land.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
