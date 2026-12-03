# 0240 — The land is baked once: the ledges' notch is cut into the finished land
Status: accepted
Date: 2026-12-03   Decided by: the user (via the coordinator)
Tags: bake, ways, architecture   Tickets: FEAT.207

## The user's words
> Why do we need the second pass? How can we drip it?

> Take the ledge design call: cut the notches into stage 1 and drop the second planes pass, about 3.5 minutes. The output changes only at the 54 ledges, checked by comparing the two builds.

The second is the coordinator's recommendation, which the user quoted back as the go.

## Context
A release baked the land twice. Stage 1 baked it without ledges; the client's planner (bake/steps/ledge_input.gd) planned the ledges on it;
stage 2 baked the same inputs again with a notch under each lane cut at the end of the surface, and ran the planes stage, the paint, the
side pieces and the cave shell on that land. The second surface, write and planes stage cost about 250 s of every release (FEAT.207, the
slices of 2026-12-03).

Measured on the kept release of 2026-12-03 (its stage snapshots): the surface's notch lowered 224 points for 54 ledges, and the planes
stage that followed solved those faces again: of the 433 points the 54 notches can reach, 15 differed between stage 1's and stage 2's
final land. The notch did not survive the second pass it was the reason for; the client already draws a ladder where a shipped course no
longer seats whole on the land ("notch lost", GroundWays.between()). The join, too, moves the land the planner reads (90 of those 433
points differ before and after it, by up to 11.8), so the planner needs the land as the join leaves it.

## Decision
The land is baked once. The bake runs through the planes stage (`world_bake.py --until planes`); the planner's steps (the ledges, the
way records) run on that land; the finish stage (`--from-stage finish`) cuts the notch into that land and then runs everything that
reads the land as shipped (paint, way records, cover, side pieces, cave shell).

1. The notch has one owner, `bake/ledge_notch.py` (`docs/contracts/facts.json` `ledge.notch`): it only lowers, under the lanes of the
   courses the planner found whole, and never a room's flat core or its plate's stand, a deck, a door's threshold where whole, a cave
   mouth's own land, or the water. It is the last change to the land.
2. No stage of the bake runs twice in a release, and no stage solves the land again after the notch.
3. The planner plans on the land the notch is cut into: the planes stage's result after its join, never an earlier state.

## Why
The user's words: the second pass bought nothing a cut into the first pass's land does not give. A cut made after the last solve is also
the only one that stays.

## Consequences
- `bake/release.sh` steps 5-7: the land bake (read..planes), the planner's Godot steps, the finish stage; `bake/recipe.py` tiers
  `release-land` and `release-finish` (`release-world` is gone). `world_bake.py`: stage `finish`, `--until`, `--land`; `--lean-land` is gone.
- `surface_bake.build()` cuts no notch and reads no ledges; `bake/touched.py`'s stage-2 areas, `--planes-tiles-of` and the keep folder's
  `planes2/` are gone. `--surface-resume` stays as a store of the stamp and the solved land (ADR 0239).
- `bake/stale.py`: the ledges, the way records and the code only the finish stage runs count from `finish`; a change of those alone
  leaves the land and runs the finish stage (a side-pieces or cave-shell edit no longer bakes the planes again).
- The shipped land changes at the ledges: the notches are now in it (before, nearly none was), so more shipped courses seat whole and
  are drawn as ledges where the game drew a ladder. The first release in this order gets a look at those faces.
- Open: nothing after the notch fills a hollow it might leave; `--verify` reads the pits, the doors and the floors on the shipped land.

## Alternatives considered
- The notch before the join (the planner on the tiles' land, the join after the cut): the planner would plan on land the join still
  moves, and the join's passes (the banks, the side land, the pits) would work the cut over as the second planes stage did.
- A window of the second planes stage about the notches (FEAT.207, slice b): needs a proof of every join pass's reach, and keeps the pass
  that removes the notch.

## Sources
FEAT.207 (the slices of 2026-12-03 and "Slice c"); docs/current/bake-pipeline.md, "The release bake"; the coordinator's notes, 2026-12-03.
