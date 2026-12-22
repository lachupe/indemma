---
id: "FIX.428"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/landing"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.428 — The landing's probe left out the edge step: a change of the edge step's code landed with no bake (FEAT.217 follow-up's door looks)
## Goal and scope

A change of Godot code the bake runs is judged by the probe (bake/release.sh --probe, BAKE.10 G2): it runs the Godot steps again and
holds their outputs against the bake's. It ran step 3 (settle input, census) and step 6 (ledges), never step 4 (the edges,
bake_edges.gd). So the FEAT.217 follow-up (P2.2's elven_open / portal.natural / portal.slab in EdgeWays) landed at 9964c95d0 with
"probe: unchanged" and no release bake. main's edges.json.gz holds no natural mouth and no slab, and the verifier went red on
cave_mouths_smoke ("cave fronts of both kinds") on 3892be7b1.

Fix: stale.PROBED holds every Godot step's output (edges added); release.sh --probe runs step 4 too (about 100 s); a rule test holds
PROBED equal to the steps whose code stage is Godot (stale.CODE_STAGE).

## Acceptance

- A landing that changes the edge step's code bakes.
- tests/test_bake_stale.py: the probe's outputs are every Godot step's (fails with the old list, checked by hand).

## Validation

test_bake_stale. The next landing that runs the probe bakes the edges (main's edges are stale now, so the probe says "stale").

## Decisions and evidence

Found from the verifier's red on 3892be7b1 (follow-up session, 2026-11-09). Unverified: whether two edge bakes of the same code write
the same gz bytes. If not, every probe says stale and the landing bakes: the safe direction, but slower.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: fix/verifier-1109b
Implemented: stale.PROBED + edges; release.sh --probe step 4; test_bake_stale rule
Validation: test_bake_stale passes; the new check fails without edges
Next action: land; the landing's probe then rebakes the edges
Blockers / unverified: gz byte-equality of two edge bakes
