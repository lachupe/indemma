---
id: "FEAT.633"
kind: "feature"
status: "open"
priority: "P1"
area: "presentation/towns"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Complete and modular houses share convincing detail at street and roof level across different widths", "scenario": "Instance, miniature and placeholder respect their access and visibility. The five-room inn stays at town scale."}
topic_plan: "docs/plan/bree-art.md"
fast_check: "Compare a compact house and extended frontage for aligned openings, posts, eaves and roof joins"
deep_check: "Check one house in three roles, then walk the full-size inn, compare hill and street views and measure frame cost"
---

# FEAT.633 — Bree house kit — build one continuous Prancing Pony from its five rooms and prove reuse across Bree
## Start here

[Implementation spec, stages 0–12 and handoff](../../../plan/city-house-implementation.md) · [ADR 0386, blocks first](../../../adr/0386-prove-city-houses-in-blocks-before-the-bree-art-and-regional-rollout.md)

Start with baseline evidence and the isolated procedural block lab. Show a street of block houses before the Bree pilot. Production art follows the pilot and place study. The linked regional and cultural trials are follow-up scopes.

## Goal and scope

The user, 2026-12-15, “Well, refine, what do we need to build a perfect bree and prancing pony inn. Like on one of your images. Like PPI model or alike.”

Follow [Bree](../../../plan/bree-art.md) and [the Pony](../../../plan/prancing-pony-art.md). ADR 0382 establishes the full-size inn as the first trial. Keep FIX.1174 miniature visibility separate. The first playable trial depends on FIX.1172 and MAPEDIT.1450 restoring the layout. Build on FEAT.612 and keep its existing props where they fit.

## Acceptance

- Prove simple walls, openings, roofs and a street of block houses before the Bree block trial. Complete the place study before production batches.
- Pass the spec’s scale matrix, including off-centre entrances, near-size restoration, shell transitions, continuous walkable walls and repeated reloads.
- Reserve stable attachments and per-building condition and culture choices. Prove a detail can change without altering a way, the roof layout or the underlying room scale.

- Prove a roofed set piece in three roles, an instance entrance, a miniature and a placeholder. Check access and visibility per the Bree brief.
- Extend the same design with reusable parts, preserving window and door scale and a continuous roof.
- Show one complete inn across the five rooms, a connected roof, aligned openings, a visible sign on the lamp and a usable porch from both street directions.
- Demonstrate a second building with different proportions and materials using the same kit. Keep all mapped exits, neighbouring buildings and genuine miniature behaviour intact.
- Check every Bree frontage before declaring town coverage. Preserve local exceptions and record any uncovered cases.

## Validation

Check one_building_smoke and plain_roof_smoke for grouping and roof regressions. Add a fixture with an off-centre door, a short return and adjacent buildings. Compare the same walk and frame costs in daylight and dusk. Include the cutaway and return, a nearby hillside home and an unaffected town.

Capture rooms: 117088 117078 117079 117610 117611 117612 117080 117081 117613 117620 117658 117705

## Ownership

[Construction plan, module inventory and roof trials](../../../plan/city-house-kit.md)

Keep side.stretch_owner in side_stretches.plan and roof.numbers in MapRoof. Check ADRs 0234, 0334 and 0374. Trace TownFacades and RoomWindows from MapRoomView and register any new shared placement decision before implementation.

## User direction, 2026-12-15

> I guess this requires looksmaxing study, tomorrow. For now, start with the model and just prepare to build a city kit capable on using set pieces models and build different houses, with roofs, that look like that or similar.
> Can we do that? Flexible. The houses have to be able to work as instance entrances, as miniatures or just as placeholders.
> High quality models, high quality pieces. Study the architecture, propose constructions

The kit can proceed from the model. The distribution of styles across Bree remains open for the later study.

The user added “But we will render the actual pieces tomorrow.” and “THis exact PPI building is apparently too small”. December 15 covers architecture and construction proposals only. See ADR 0384. The subsequent staged plan establishes the order of work.


## Implementation direction, 2026-12-15

> So, we build a few houses together, test.
>
> Then we do a few houses in bree, with blocks.
>
> Then we do a bree looksmaxing study and may render the models for the first batches.
> Then we do bree. And then we can apply this to other houses around bree.

The user asked for step-by-step acceptance, full near size, safe zoom, moss, clutter, wall detail, roof variants, chimney smoke, stable damage and abandoned, defiled and broken-down appearances. Plan for Elven, Númenórean and Dwarven reuse. The specification distinguishes the requested capabilities from implementation proposals. No prototype or gameplay check is claimed by this record.

## Review 2026-12-16 against the usual reports (Stabilization session)

The user asked: does the POC consider miniatures, ledges, stairs, up and down exits; will it solve the usual issues (double walls, Bree
houses' upper parts, miniatures with the city kit, exits down, doors). Full study: <storage>/ticket-analysis-1216/bree-poc.md.
- The 12-15 film (pony-to-bree-dec15) is the FEAT.624 graphics experiment over today's drawing, not this kit's POC; the kit is planned,
  not built. The Pony's own map fix is FIX.1172/MAPEDIT.1450 (layout only).
- Miniatures: kept as they are; none of FIX.380, FIX.1174, MAPEDIT.1456 is solved by the kit.
- Up/down exits and stairs: not modelled ("No new navigable storey"); the Pony pilot has none. MapRoof.fit()'s lift over the stair
  (FIX.1087, broken 12-16; FIX.1194) stays.
- Double walls: a new wall drawer beside TownFacades until migration, so it can add doubles (FIX.793; MAPEDIT.1453).
- Doors: the kit leaves the leaf to the way (FIX.794).

Gaps to close before the Bree block pilot (stage 6), in order: FIX.1172 landed; one owner per stretch with the kit as that owner and
TownFacades/RoomWindows placement deleted (FIX.793); the way record owns door and leaf (FIX.794); ways up and down in the kit contract,
the floor leaving room and the roof never lifted (FIX.1192, FIX.1194), Freebooters' Society 117683 in the pilot; a Bree miniature beside a
kit house in the pilot (FIX.380, FIX.1174); a rule for a decorative upper storey over a real room above; ledges out of scope.
The block lab (stages 0-3) touches no map and can start.
