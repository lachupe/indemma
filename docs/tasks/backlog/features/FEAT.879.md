---
id: "FEAT.879"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Three road profiles read from the west and all returns", "scenario": "Walk all routes continuously and check the return arrow"}
topic_plan: "docs/plan/moria-junctions.md"
fast_check: "Compare bidirectional way records and swept clearance at Copper Road and Switchbacks"
deep_check: "Traverse each gate both ways with crowd, camera and stops on a reviewed build"
track: "House kit"
---

# FEAT.879 — Moria western fork — three monumental gates for the descending, level and rising roads at 34347
## Goal and scope

The user, Moria session on 28 December 2026, following the three junction comparison

> Use instances where it makes sense and simplifies reading areas or may be connecting very complex pieces, but please - start with the proposed monumental plan of the junctions as you proposed.
>
> Write it down as a plan.
> Very detailed, though open for further research for claude.
> With steps and expectations.
>
> Look into this as architector.
> Define it and the let claude implement it.

Begin with [the western fork](../../../plan/moria-junctions.md#first-delivery--western-fork-j2). One continuous vaulted hall in 34347. Make all three choices visible from 34348. No instance required. Keep every exit and discovery rule. The Hwain avenue, Long Stair and full east shift are separate work. See ADRs 0583, 0500, 0479, 0567.

Fact room.hand_position belongs to tools/place_by_hand.py:apply. Trace the way and floor owners before implementing the client.

## Acceptance

- Facing east from 34348, recognise left down to 37873, level east to 34346 and right up to 37399 by the floors and openings. Preserve the guardroom 34375 to the north.
- The approach and each return have continuous footing, headroom and the same safe crossing. Match the entire 18.4 descent and the rise via 37399. The current return arrow from 37399 needs a physical connection.
- No new arrow, exposed hidden way, collision or change of MUME topology. Recheck the Copper Road crossing, the uphill bend and the west and north returns.

## Validation

Capture rooms: 34348 34347 37873 34346 37399

Compare way records in both directions. Sweep the full width including structure and camera, then run one reviewed in-game trial covering all approaches, crowd stops and return paths. A standalone walk study cannot close the ticket.

## Decisions and evidence

[Architectural brief](../../../plan/moria-junctions.md) and reviewed measurements in `<storage>/moria-atlas-1228/junctions/`. The J2 paper move alone repairs zero estimated jumps. Test the connector itself.

## Handoff / resume

Updated: 2026-12-28 UTC
Commit: ledger 404760d254a3, client study base 98a5503365
Implemented: architectural plan. Standalone trial in progress in `<storage>/moria-atlas-1228/fork/`.
Validation: paper review only. No game trial.
Next action: review the west approach and all returns before a client worktree.
Blockers / unverified: real clearance, stopping positions and arrows.

## Note 2026-12-28

Claude built and independently reviewed the western fork as an offline WebGL study in <storage>/moria-atlas-1228/fork/ (index.html, README.md, Moria-fork.zip). Supersedes in-progress note. 23 checks pass including returns and guardroom. Next Claude client worker: read docs/plan/moria-junctions.md and fork/README.md. Sweep real shells at 95073 (0.1 spare) and 38025/38026 (0.2) before modelling. Compare 3.5 vault vs reroute. No client placement, Godot run or arrow repair yet. Keep open.
