---
id: "FIX.318"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.318"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.318 — ERROR "no meta 'opaque_material'" twice on every walk (chamber.gd:85 update_wall_visibility from wall_fade.gd:212 fade_room)
## Goal and scope

The laptop's L1 walks (Bree then Fornost, 3 runs) log ERROR "no meta 'opaque_material'" twice each walk, at
chamber.gd:85 update_wall_visibility, called from wall_fade.gd:212 fade_room. A wall fades without the opaque material
having been recorded on it.

## Acceptance

- No such error on a walk. The rule is that every wall WallFade can fade carries its opaque material, or the fade
  skips it.
- A fast test builds a chamber, fades a wall that was built without the meta, and expects no error.

## Validation

tools/quick_gate.sh with the new test and the wall-fade smoke if one exists.

## Decisions and evidence

Raw logs: storage/laptop-channel/results/L1/walk-1..3.

## Handoff / resume

Updated: 2026-10-31 CET
Source found and fixed on branch fix/fix318-opaque-meta (done once landed): the two pieces were the palisade gate's towers,
GateTower1/2 (RoomDoors.build_gate_towers(), room 3902 / the West Gate of Fornost's palisade), built without the
"opaque_material" meta; the earlier guard in Chamber.update_wall_visibility() (landed 74d0fd447) only recorded it at the
first fade. Now the builder records the meta. The guard stays and notes the names it had to repair in
Chamber.unrecorded_pieces; tests/town_sides_smoke.gd (map tier) fades the West Gate and expects none (fails on the
towers without the builder fix, passes with it). A laptop walk after landing needs no visual check; the ERROR lines were
the only symptom.
