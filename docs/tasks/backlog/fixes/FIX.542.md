---
id: "FIX.542"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.542 — 2718 west: the dwarven tunnel portal sits 3.0 high on the Scary hilltop as a stone box
## Goal and scope

Found while placing the hidden Scary valley (MAPEDIT.850, 2026-11-16): on the hill just north of Hills of Scary 2616, the
front of the tunnel instance `space:a-tunnel-in-the-hills` (found.json front `2718 west`, Grassy Field 2718 at (189,-67)
into the hill cell (188,-67), A Side Tunnel 2732) is drawn as a grey stone box sitting on top of the hill, not as an opening
in a rock or hill face. The bake (`bake/mouth_land.py`, mouth_seats.json) frames it `urgent_dwarven_tunnel_portal`, scale
[1.41, 1.225, 0.908], leaf `opening_door_leaf_stone_slab`, seat [3.0, 0.0]: raised 3.0, so it stands on the crest.

The tunnel's words (2725, 2782, ...): "a tunnel which seems to have been formed naturally, but has probably been worked by
hand", "Carvings and writings in a foreign script"; the trail 17719: "the trail leads into and under the hills". So: a
natural cave mouth (perhaps carved) set into the hill's side, per the entrance ladder (the neighbour's hill or cliff first).
Not MAPEDIT.850's own mouth (2783 west, a natural `way_cave_mouth_narrow`).

## Acceptance

- From 2718 and from the air, the way west reads as an opening in the hillside, rock or carved, not a box on the crest.
- Judged on the whole of 2718 and the hill round it.

## Validation

Off-screen captures of 2718 (play, eyes looking west) after a preview bake; the entrances checks.

## Decisions and evidence

Pictures (preview of mapedit/scary-850, 2026-11-16, the box north-west of the huge tree): arch
storage/tickets/FIX.542/ (2736-play.png, 2783-wide.png, 2715-wide.png). For entrances-fix (coordinator, 2026-11-16).

## Handoff / resume

Updated: 2026-11-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: entrances-fix: find why 2718:west takes the dwarven portal model and a 3.0 seat
Blockers / unverified: none

## Acceptance 2026-11-17: done

The user's words (tools/accept.py, 2026-11-17-1543.json):

> It is low enough now, but as other ticket states, sits not close enough to the mountain
