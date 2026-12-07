---
id: "FIX.974"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-07 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: size the per-storey plane (bytes, frames, storeys)
Blockers / unverified: none
