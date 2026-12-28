---
id: "FEAT.633"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "presentation/towns"
renamed_from: []
owner: "01a2b484-7cd8-7d62-942e-dcd483625d8a"
verification: {"visual": "Complete and modular houses share convincing detail at street and roof level across different widths", "scenario": "Instance, miniature and placeholder respect their access and visibility. The five-room inn stays at town scale."}
topic_plan: "docs/plan/bree-art.md"
fast_check: "Compare a compact house and extended frontage for aligned openings, posts, eaves and roof joins"
deep_check: "Check one house in three roles, then walk the full-size inn, compare hill and street views and measure frame cost"
landed: "b3c804d0ecc0 2026-12-26"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "01a2b484-7cd8-7d62-942e-dcd483625d8a", "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
stage: "handed-over"
branch: "fix/nb3-smuggler-tents-1227@da7efe44d8"
worktree: "mume3d-nb3-smuggler-tents-1227"
stage_note: "Release blocker only. 14/14 tests passed on b04d56861e, both reviews cleared. Bree follow-up dc46085844 remains separately queued. Do not close shared topic."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "machine": "archalpha", "worktree": "mume3d-nb3-smuggler-tents-1227", "branch": "fix/nb3-smuggler-tents-1227@da7efe44d8", "started": "2026-12-27T15:01:58Z"}
---

# FEAT.633 — Bree house kit — build one continuous Prancing Pony from its five rooms and prove reuse across Bree
## Start here

[Implementation spec, stages 0–12 and handoff](../../../plan/city-house-implementation.md) · [ADR 0386, blocks first](../../../adr/0386-prove-city-houses-in-blocks-before-the-bree-art-and-regional-rollout.md)

Start with baseline evidence and the isolated procedural block lab. Show a street of block houses before the Bree pilot. Production art follows the pilot and place study. The linked regional and cultural trials are follow-up scopes.

## Topic handover, 2026-12-18 (House kit session, for the next owner)

Read this section first. It replaces reading the slice log below; the log is history and lookup only.

Track: [House kit track](../../../plan/house-kit-track.md), goal 9 (the user, 2026-12-18). It lists the studies and the belonging tickets.

**The goal.** The user, 2026-12-18: "Keep working, you final great goal is to have a prototype of bree streets in the POC". Also: "continue work on getting the kit ready, get the bree look first." The POC is the house lab, not the game. The Pony block bake in the game comes after.

**Where things stand.** The house lab (`tools/house_lab/`; open it with `./run.sh --path . tools/house_lab/town_lab.tscn`; keys: C looks, M detail, R roofs, X section) builds a town of procedural houses from fixtures. Every choice is offered only where it fits, drawn once, and guarded by a check that cannot be reached. The user has rejected generate-and-filter three times; keep it out. What exists:
- families with their own measures: timber, narrow (Bree split plots), stone base, dwarven, castle;
- houses wall to wall, with the touched stretches derived (`town.touch`) and the flush side closed;
- split plots of 2 to 3 houses a cell, 5 to 8 m each;
- window columns aligned across storeys;
- storey jetties of 0.3 or 0.6 m over street-facing sides only;
- jettied gables with a soffit;
- ridge across or along the street;
- gable, half-hip, hip and mono ends, with the families' allowed roofs in `parts.ROOF_LOOKS` (Bree: thatch or shingle);
- a far model built from the same roof solids;
- stairs, split levels, interiors, murals and colonnades.

Each fact has a row in `docs/contracts/facts.json` (`lab.*`).

**Branches.**

| Branch | State |
|---|---|
| joints, party, plots, labfollowups | landed |
| `feat/lab-bree-roofs-1218` @ 4fa51f67e9 | PLEASE LAND sent; contains `feat/lab-bree-body-1218`; review LAND (`<storage>/reviews/claude/feat-lab-bree-roofs-1218-4fa51f67e9.md`) |
| `feat/lab-materials-1217` @ b94a1f9506 (slice 19: looks a/b/c, `house_plain` and `house_relief` shaders, marks as decals) | needs captures of looks a, b and c (commands in its own FEAT.633 Slice 19 block), a review, then the store pack `house_materials` before hand-over |
| `feat/lab-mural-pictures-1217` @ 7ec52dd693 (FIX.1231, 172 mural pictures in the game) | reviewed; waits for its store push and a package with a bake. The pictures are in `keep/image-batches/murals-2026-12-17/` |

**The studies (read before designing anything Bree).** Both are in the knowledge repository:
- `readings/towns-houses-2026-12-17/house-design.md`: the design reference and the kit gap list.
- `readings/looksmax-2026-12-18-summary.md`: the three-town summary. It links the Bree, Fornost and Tharbad readings (streets, houses with a D/A/F design brief, layout with 32 Bree fixes, insides) and 18 pictures.

These were on branch `readings/looksmax-1218` at hand-over; they are not yet on the knowledge main.

**Next, in order (each one problem for one fresh Opus worker; review each by a fresh reviewer before PLEASE LAND):**
1. **The Bree face.** Framing patterns per bay (posts, braces, the White Timber House's double crosses), infill and paint per bay (plank, clay, mud brick, red brick), and window sets (shuttered small, rich multi-pane). Every house a bit different: the user, "Every house should be a bit individual?". Also fix the blank upper street fronts of h5-up and h9-up: `_front_faults` checks only split plots.
2. **Roof details.** Dormers 0 to 2 seated on the roof plane, and a cross gable over a bay. Then the ridge sag on old houses, whose design is in the part 2e note: an `old` word, and two field halves per side under a tilted split ridge.
3. **The Bree streets fixture.** Build the lab town from Bree's real rooms around the Prancing Pony: map cells, exits, room words, street widths from `streets.md`, house types from `houses.md`. Decide the study's open single-room questions yourself and record why (the user: do not ask about obscure rooms).
4. Then the materials trial captures (slice 19) and a look by the user.

**Follow-ups already recorded.**
- `roof.py:146`: the eave is cut along a whole side on a partial touch.
- Review F7: a vary failure on a moved window.
- FIX.1234: the four-way joint needs a column.
- FIX.1235: wall depth and projection are kept in two places.
- `column_slack` ignores a door's clear approach. Today the guard covers it.
- `reach` recomputes the room layout per candidate. This is speed only.
- The far roof drops the near verge.
- FIX.1231 game follow-ups: the frame, split-floor bays, Tharbad and evil fillers, and one test-case table shared by lab and game.

**Decided, do not reopen.**
- 2 to 3 houses a split cell.
- Each house keeps its own walls ("Houses may be of different material").
- Jetties over street-facing sides only, 0.3 or 0.6 m.
- Bree roofs are thatch or shingle, never flat, slab or slate.
- Dunland huts and hobbit smials: the kit builds only their insides, later.

All of these are in "User direction" and "Decisions" below.

**Practice.** Tools only and no bake by workers. Captures only when no package runs (ask the coordinator). Draw elevations (`<storage>/tmp/*.png`) and look at them before any hand-over. Keep test files under the 300 s limit: `test_lab_town` is about 135 s, and `test_lab_plots` was split out.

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

## User direction, 2026-12-17 (lab review)

The user, on the first lab pictures:

> Have you testet scaling, miniatures, squeezed in houses, storey working for walking, up/down connections (trapdoors stairs, ladders etc)
> I also do not see the stone basement of different height - like 1/3 storey, full storey stone walls.
>
> Roofs look a bit too modern, shall the angle be more medieval?
>
> Dwarven halls - ceilings, high halls, big wide halls
> Halls with different types of columns, holding the ceiling.
> Colimns looking like stone trees, in moria.

Lab slices that answer it, in order (mume-b3): (1) ups and downs: straight and turning stairs, ladders, trapdoors and cellar
stairs with their floor openings, and a walking check that every room is reached through doors and stairs with headroom;
(2) stone bases of none, plinth, a third of a storey and a full storey under timber or plaster, and half-sunk stone cellars;
(3) the kit's own roof pitch at 50 degrees (was 27.7, from the game's storey rise), checked against upper-storey headroom;
(4) dwarven halls one to three storeys high, a 4x3-cell wide hall, column kinds (square pier, round, fluted, stone tree with
root flare and branching capital that carries the vault ribs), each checked for clear ways between columns. (5) a castle family, added by the user the same day:

> Also castle kit? Basements, towers, higher walls of the buildings
> Partially as models, i guess?

thick ashlar walls with battlements as the wall's top part, taller storeys, round or square towers as the corner part and along
a curtain wall, vaulted undercrofts reusing the dwarven vault parts, a keep with storeys of one and a half or two levels.
Generated: wall bays, crenels, courses, vault bays, stairs. Models on named sockets: gatehouse portal and portcullis, tower
caps, machicolation brackets, ornate doors, arrow-slit frames. Then one picture page of all of it, with the miniatures and
squeezed houses.

## User direction, 2026-12-17 (after the lab set: a looksmaxing study)

> Ok, after done with this set, do a full looksmaxing study of bree, using the skill, likely. But please use API budget.
>
> I.e. the prompts and study of the bree itself should be done using API.
>
> I can generate images in usual chatgpt for you, give me promots to paste, i will paste the images back.
>
> Otherwise to the study of bree, fornost, tharbad and the city near beorns home, south of it. Small one.
>
> Study the roads, houses, small details. Store the results, we will nit be able to get back to it very soon.
> Grt a few images of important houses.
>
> And then the main goal for you - study the actual required design of the houses.
> Archutecture, materials, looks, height, stairs - everything.

## User direction, 2026-12-17 (irregular houses)

> Also, consider adding each house some irregularities, make them look a bit different. Esp. on request.

Lab slice 6 (mume-b3): seeded per-house variation inside the rules (bay widths, window and door offsets, ridge sag and
gable lean, eave overhang, chimney place, timber tint, jetty overhang), settable per house on request as named variants
or a fixed seed; every check must pass at every setting.

## User direction, 2026-12-17 (facts into the lab)

> Add newly found facts to the mechanics - test the required roofs, basements.
> The narrow street testing does not work? OR we do need the small bake for it?
>
> Shall we move the POC to the actual game to fully test the mechanics?

Answer given: the lab's narrow-street checks work without a bake; Bree's real street widths need the game, which is the
Bree block pilot (stage 6), after its listed gaps. Recommended: yes, the Pony block plus a narrow lane, one branch, one bake.

## User direction, 2026-12-17 (models only after the multiview research)

- The user, relayed by the Unfinished topics session (board 553e2ba2d88b): "Research - how to use antigravity and nana banana to create 4 views on the same character. And then how to use tripoAI user interface to create models. And also, how to use meshy or updated meshy to with multiview models to create static models. This is very important before we start working with the House kits or this weekends models (notify house kit session to write it down as requirement)".
- Requirement: no house kit model is generated (Meshy, Tripo) before that research is done. It is done: indemma-knowledge `proposals/multiview-models/research-2026-12-17.md` (branch research/multiview-models-1217). For kit pieces it recommends a meshy-t2.5 shape from one high three-quarter view, then a Meshy retexture from all four views (our retexture needs multiview images added); the meshy-7.5 multi-image route needs the user's call on the no-remesh rule. Try both on one wall before ordering a set. Views: one checked master, every other view drawn from it.

## User direction, 2026-12-18 (houses per split)

- The user, relayed by the coordinator: "Is it a bad idea to have like 3-4 houses in one room may be? Shall we go with 2-3 max?"; then "Decision for the narrow houses - do as you say. My 4 or so in the room was exaggeration, i guess."; and "Meters are not important - look yourself."
- Decision: a split cell holds at least 2 and at most 3 houses where the frontage allows (`town.PLOT_COUNT`); narrow plots are 5 to 8 m wide (`parts.NARROW_HOUSE.plot`), varied, no two neighbours equal. A frontage two or three such plots cannot fill (under 10.25 m or over 23.75 m) is refused by design.

## Decisions

- 2026-12-18, the House kit session, on the jetty sides and sizes. The Bree reading (knowledge repository `readings/bree-2026-12-18/houses.md`, rule 2): "Framed storeys jut 0.3-0.6 m over the street front only, never the sides". The user, 2026-12-18: "upper storeys do not sit straight on top of the lower storeys". Decision: a storey jetty juts only over sides that face a street. That is the front; a back or an end juts only on a through or corner plot, where it faces a street too, and never on a touching side (`town.reach`). Sizes: small 0.3 m, large up to 0.6 m (`parts.TIMBER_HOUSE.jetty`, inherited by the narrow house). Facts row `lab.house_jetty`.
- 2026-12-18, the House kit session, on the Bree split-plot roofs (review F7 of slice 20): a narrow (Bree timber) house wears a steep gable of thatch, the main cover, with gable, half-hip or hip ends, or a gable of shingle; never flat, slab, slate or mono (`parts.ROOF_LOOKS`, `parts.wears`, refused as `roof_not_of_family`). A flat roof takes no ridge word (`ridge_on_flat_roof`). Facts row `lab.frontage_split`.
- 2026-12-18, the user: "Btw, dunlending? huts will stay huts, right?" and "May be we should only do the inner of the dunlendings and hobbit homes". Meaning, as a later step: for Dunland huts and hobbit smials the kit builds only the insides, with a fit rule against the outer model or the hill. Not in slice 20.

## Handoff

### Slice 1 — stage 0 baseline (2026-12-16, branch feat/633-block-lab)

- Manifest: [city-house-baseline.md](../../../plan/city-house-baseline.md): revision, renderer, light, camera convention, targets with role,
  footprint, scale path, known conflicts and pictures; ways among the five rooms; inventory; one reference pass with links and rights notes.
- Pictures: `<storage>/topics/feat-633/baseline/` (`pony-1172/`: the 13 views from today's main reused; `shots/`: one extra batch, see Slice 1b).
- Fact, not a gap: after FIX.1172 the Pony is no miniature, so the "outside, inside, outside before conversion" sweep has no subject.
  FIX.1174 stays with its own branch and retained miniature; not reproduced here.
- Unmet: the two Historic England pages refused automated reading (HTTP 403); the reference rows are general practice marked unverified.

### Slice 2 — stage 1 block library (2026-12-16)

- Code: `tools/house_lab/` (parts, wall_fit, plan, checks, CLI). Isolated: reads `data/folk_sizes.json` (storey 4.15, rise 4.2) and
  `bake/shared/grid.py` (cell 16, step 4.6); owns no fact the map draws, so no facts.json row (`side.stretch_owner` and `roof.numbers` keep
  their owners; the lab must become a reader of them, not a second owner, when stage 6 wires it to real rooms).
- One command recreates a layout: `python3 -m tools.house_lab dump --fixture=cottage --heading=0` (also `list`, `check`,
  `--variant=RUN/START-END=VARIANT`, `--no-detail`). The dump lists every piece with key, part, variant, shape, role
  (exterior, interior, frame, solid, cutaway, detail, clear, reserve, anchor), layer, source (rule, run, interval, free interval) and its local
  and turned transform, plus sockets (chimney, sign) and markers (joints, corner axes, pivot, footprint, ridge and eave lines).
- Placed: corner posts (each run owns the corner at its start), door and window intervals, floor, wall top at the storey, gable roof with
  ridge, gables, eaves and verge, chimney on its socket, porch (deck, posts, lean-to) on the door's true centre, threshold, clear approach,
  shutter swing, porch envelope, street lamp position (reserves), and one removable detail (sign on its socket).
- Passed (tests/test_house_lab.py, 19 tests): same input, same dump; aperture order does not change it; unique keys and a source for every
  piece; the square closes at 0, 90, 180 and 270 (joint error under 0.001, one corner post per corner, no overlapping solids); every piece
  turns about the pivot; a replacement variant (`beam`) keeps its anchor and leaves every neighbour unchanged; the detail comes off alone.
- Dumps: `<storage>/topics/feat-633/dumps/` (cottage at four headings, the beam swap, the stage 2 walls, `check.txt`).
- Not done in stage 1: valleys (no footprint needs one yet), stairs, dormer (stage 3).

### Slice 3 — stage 2, one adjustable wall (2026-12-16)

- `tools/house_lab/wall_fit.py`: apertures reserved first, then 4 and 2 bays from the corner, the residual to one adjustable `plain_end`
  next to the aperture; never a stretched window or door. Exact interval coverage in fractions.
- Numeric tests: centred 4 surround gives 4 | 2 | door 4 | 2 | 4; the 4.4 reserved span gives 4 | 1.8 | gate 4.4 | 1.8 | 4 (5.8 each side);
  the displaced entrance at 11 gives 4 | 4 | 1 | door | 1 | 2; two windows give 2 | 4 | 4 | 4 | 2 (touching surrounds are refused, slice 18); every door centre from 3.3 to 12.7 in steps
  of 0.1 between corner posts covers 16 exactly once with fixed pieces at their length.
- Clear aperture: each opening's clear volume runs through the full wall depth (both faces) and no solid stands in it, at four headings.
- Named diagnostics, no geometry on failure: `aperture_in_corner_post`, `aperture_outside_run`, `apertures_overlap`,
  `surrounds_too_close`, `no_part_for_aperture`, `door_outside_folk`; intentional failing fixtures `fail-corner`, `fail-overlap`, `fail-span`.
- Unmet in stage 2 (next builder starts here): the narrow return and T-junction, two rooms with open passage, closed partition and a real
  hinged door, door states from both sides, a secret way, a wall with a height change.

### Slice 1b — pictures (2026-12-16, mume-b3)

- Stage 0 extra batch: 8 of 8 in `<storage>/topics/feat-633/baseline/shots/` (Old East Road, Hill Road west and corner, Cobble Street with the stable, Bree-hill roofs, Pony overhead, Tharbad control).
- Lab views, debug and clean, four cameras each: `<storage>/topics/feat-633/lab/cottage-h0*/` and `lab/wall16-gate*/`. The cottage closes under its roof, and the gate's aperture is clear through the wall.
- Fault seen, open for the next slice: the cottage's chimney draws a second slanted box lying along the roof slope beside its upright stack. Only the upright stack belongs there.
- Decided by mume-b3: the roof planes stay thin pitched slabs, and the gables stay prisms. The lab stays in `tools/house_lab/` until stage 6, where it reads `side.stretch_owner` and `roof.numbers` from their owners rather than deciding them.

### Slice 4 — chimney, reviewer notes, the rest of stage 2, stage 3, the outer-world scale proof (2026-12-16, branch feat/633-lab-walls-roofs)

- Chimney: one upright stack, no second piece. The sloped box was the stack's own shadow on the roof. Roof and stack had the same flat colour, so the shadow matched the stack's unlit face. Every piece now carries a material, and the view colours clean pieces and debug roof pieces by material, so the stone stack differs from the shingle. A test asserts one upright chimney per roof whose material differs from its parent field.
- Reviewer notes: the lab's eave 0.8, verge 0.5 and roof thickness 0.3 are one named stand-in, `ROOF_STAND_IN` (owner `roof.numbers`, MapRoof's settled eave 1.3). Each dump records it under `inputs.stand_ins`. Stage 6 reads the owner instead. A test sweeps short walls from 5.4 to 10 units: every accepted door keeps both 1.0 jambs and its 2.0 clear opening, and every residual is a plain end of at most 2. Below 6.6 the fit refuses with `aperture_in_corner_post`.
- Stage 2 passed. Rooms derive exterior loops with outside and inside corners. Each shared side has one owner, the taller room or else the room on its left: an open passage (header and clear volume), a partition teeing into the through walls (margins and keep-out intervals on the fronts), a hinged doorway or a secret way. Door closed, opening, open and return are leaf poses inside one swing envelope, and the open leaf stands clear of the passage. Approaches on both faces stay clear of solids, and the return ends on the closed pose. The secret way's closed faces sample identically to a plain partition's, with plaster only and no frame, clear volume or reserve until opened. Narrow 4-unit returns close at an inside and an outside corner. A two-storey room beside a one-storey room steps the wall top, and the party wall sits under the upper wall. Named failures, all drawing nothing: `swing_blocked` (`fail-swing`), `aperture_on_tee` (`fail-tee`), `valley_without_outlet` (`fail-valley`), plus the earlier three.
- Stage 3 passed on `cottage`, `hall3`, `block2x2` (valley pair), `block2x2-broad` (one roof, ridge 4.2 higher), `pony` (5 cells, inside corner, valley over the rear wing, empty northwest cell open), `courtyard` (4 valleys draining into the court), `leanto` (12.6-degree lean-to under the core's eave), `slope` (stepped footing in whole courses, level threshold, steps), `upper-real` and `upper-deco`. The checks at four headings: every room cell under exactly one field of its tier, holes clear, no field edge or gable on an internal room boundary, every field's drawn underside on its wall top, gables on wall tops, valleys with an outlet, no tier clash, nothing interior at a storey without a room, and the lid with its children (chimney, cap, ceiling of a decorative storey) hiding and returning together over ten entries.
- Scaling: the user decided, "Bree and instances don't shrink really. I only talk about the outer world, where we have distance and huge zoom and actual scale problems." The proof is for the outer-world role on DistanceDial's structure path. `tools/house_lab/scale.py` reads `data/render/distance_dial.json` (structure follows tree, far 0.35). It sizes the whole house as one unit from its stored near transform about the door foot, as BuildingFront.sized() does. Over ten near-far-near cycles at four headings, the door foot holds within 0.001, joints stay closed and the last transform equals the first, for the cottage and for the Pony with its off-centre door.
- Stage 6 entry condition, the user, 2026-12-16: "If the whole thing is not yet solved / changed. I wrote enough additional requirements for the house kit. We have to solve them before we get to actual application: * scaling * combining (multiroom places, like khuzur, also scaling) * miniatures or rather squeezed in rooms - roof height, walls height, double walls issues. palisades etc. We had a bunch of issues and errors with this city or wall kit. We need to make this solid." Combining and squeezed rooms get their own slices after an inventory of the known bug tickets.
- Vision: the user's Fachwerk words and pictures are recorded in [Bree, Vision](../../../plan/bree-art.md#vision-the-user-2026-12-16): a stone or framed base, jettied framed storeys, varied infill and roofs. The scope went back to this slice on the user's word ("It possibly is ok for now, to just replace a few things").
- Commands: `python3 -m tools.house_lab list|check|dump --fixture=K [--door-state=closed|opening|open|return]`; `python3 -m unittest tests.test_house_lab`.
- Kit families (FEAT.652, the user's "May we build mechanics with this kit and only replace the models?"): measurements sit in a family table (`parts.MEASURES`, `parts.FAMILY_PARTS`, today only `timber_house`), and each fixture names its family in the dump. The code still reads the default family's module names; the report lists where straight runs, thin walls and pitched roofs are assumed.
- Next combining fixture: Khuzur's Huge Wooden Building at the Redhorn Pass orc camp, rooms 15120 (door north to 15104 Camp on the Hills) and 15121 ("all the walls have been torn down to create one huge hall"), in the outer world with the surrounding outdoor rooms (15127 "The East Wall of the Strange Building") describing its outside. The user: "Yes this is the 2 rooms house where khuzur the olog-hai lives" and "Everything around the two rooms (with the door) states this is a building." It is one building with one roof and the door on the camp side, and it scales as one unit. The bug classes the lab must reproduce before stage 6 are in `<storage>/topics/feat-633/kit-bug-inventory.md`.
- Pictures: `<storage>/topics/feat-633/lab2/<fixture>/` (debug and clean views: top, low, underside and section, each with the roof on and off), plus the scale row `lab2/scale/` at factors 1, 0.6 and 0.35. In that row only the house node scales; camera and ground stay put. Captures are paused: `headless_gpu_run.sh`'s cage starts an Xwayland that met the user's display (board, 2026-12-16), so no new pictures until that is fixed.
- State at hand-over: merged `feat/633-block-lab` (the wall fit is `fit_run`; the `house.front` guard reserves `def fit`). `python3 -m tools.house_lab check` passes every fixture, and the intentional failures fail by name. 45 lab tests pass. No further scope on this branch; the full lab of all conditions is the next job.

### Slice 5 — L1 lab town spec (2026-12-17, branch feat/633-lab-town-spec)

- `tools/house_lab/town.py`: one Python spec of the lab town (six streets: lane, alley, cross, wide street, square, slope; 17 houses and lots with
  storeys, base kind, windows, entrances, roofs, role; town ring, village palisade, castle wall; lamp, well, sign). Every house's fixture is built from it
  (`town.fixtures()`, merged into `python3 -m tools.house_lab list|check|dump`). The Pony is the existing `pony` layout, reused. No map seed, no bake
  (the user, 2026-12-17: "I am mostly interested in the mechanics of how we can put such houses togheter, not how we can bake them").
- Town checks (`town.town_faults`): houses never touch or share volume unless the spec declares a party wall; no roof touches a neighbour; nothing solid
  stands in a street beyond the house's allowance (eave, step, porch); nothing on a prop; every house passes `checks.run_all` at four headings.
- Findings: the roof builder overhangs 0.5 to 0.8 past its walls, so neighbours stand 2 apart and no pair is a party wall yet (needs the roof seat, L7).
  The 0.19 closet of H4 is spec data only (`House.thin`): the lab refuses a room thinner than a wall (Q4). The placeholder lots carry no fixture.
- Tests: `tests/test_lab_town.py` (14).

### Slice 6 — corner ownership by the room-corner vertex (2026-12-17, branch feat/633-corner-owner)

- Rule (research, Townscaper and Skyrim corners): a post belongs to the grid vertex where up to four rooms meet, one post per vertex per storey,
  never to a wall run. `footprint.vertices_of` reads the four cells round every room corner and names the kind: outside (one cell), inside (three),
  tee (a partition meets a wall, or three rooms), cross (four rooms, or two meeting at a point), along (straight wall, no post) and free (a lone
  run's open end). The old "a run owns the corner at its start" path (`_corner`, `post()`, `_corner_end`, `_tees`, `_through`, keep-out intervals,
  `aperture_on_tee`) is deleted.
- Post shapes: outside is the occupied cell's 1.3 square; inside the 1.3 square in the cell diagonal to the empty one; tee a 2.6 x 1.3 box centred on
  the stem; cross 2.6 x 2.6. Every wall run, exterior or shared, ends on a vertex and stops at that post's face, so the exterior runs meeting at a vertex
  stop at the same distance.
- Exterior runs now split at every tee and cross vertex (a 48-unit front is three runs, named `south-1..3`); `porch`, `lamp` and `detail` name a side and
  resolve to the run holding that position. A window that reaches into a tee post is `aperture_in_tee`; a cross gives `aperture_in_cross`.
- Parts (family-neutral, swappable per family in `parts.FAMILY_POSTS`): `post_outside`, `post_inside`, `post_tee`, `post_cross`, `post_free`, `post_along`
  replace `corner_post`.
- Check `checks.vertex_faults` (in `run_all`): vertices unique per point and storey, every run end on one vertex of its kind, exactly one post per
  postable vertex and none elsewhere, every post sourced from a vertex and on its box, legs stopping alike. Tests: `VertexPosts` in
  tests/test_house_lab.py (L, interior T, cross, courtyard, kind table, planted second post, orphan post, moved and missing post) and two in
  tests/test_lab_town.py.
- Found: three town openings (h5 front and back east windows, the guild design's front east window, h11's second entrance) were given world positions
  outside their own room and only matched because the old east wall was one merged run; fixed in town.py.
- Limit: two posts in a room thinner than 2.6 (a 2-unit closet beside a tee) overlap, and the solid-overlap check refuses it.
### Slice 7 — the lab town scene, no bake (2026-12-17, branch feat/633-lab-scene)

- The user: "We have to do a full lab then. I want to see it work in all conditions first." The scene draws the planner's town straight from `python3 -m tools.house_lab dump --town [--out FILE]` (`tools/house_lab/town_dump.py`: every house's solids, markers, sockets, door foot and frame, streets, lots, rings, props, camp; lots without a fixture carry their guild design). No bake, no map.
- One reader and drawer for the dump: `tools/lib/house_lab_draw.gd` (colours, `fill`, `build_ground`, `house_nodes`, `draw_role`, `silhouette`, `scaled`). The headless view and the scene both use it; there is no second parser.
- Open the scene: `./run.sh --path . tools/house_lab/town_lab.tscn` on a machine with a screen (or open `tools/house_lab/town_lab.tscn` in the editor and run it). It makes its own dump through python (`user://house_lab_town.json`); `-- --town-dump=FILE` uses a given one. Keys are on screen: LMB orbit, RMB/MMB pan, wheel zoom, Tab next house, F frame house, T frame town, R roofs off, X section, C look (debug, clean, textured a, b, c; slice 19), Z far/near scale, 1/2/3 role of the chosen house (instance entrance, miniature, placeholder); the list on the left jumps to a house.
- Scale mode (Z): only outer-world houses (street off the town streets: khuzur, far-entrance, far-lot) shrink, as one transform about the door foot, factor 0.35; near restores the stored transform exactly. Town houses in the lab's streets never shrink. Role switch keeps the silhouette box (the solid roles' box); placeholder draws exactly that box.
- View: `tools/house_lab_view.gd -- --town=auto|FILE --views=town-top,town-street,town-corner,h7-street,h11-overhead [--role=h10:instance_entrance] [--factor=0.35] [--roof=off] [--section] [--look=debug|clean|a|b|c] [--measure]` (any VIEWS name after `town-` or a house key; `inside` and `inside2` stand in the body with a lamp). Needs `tools/headless_gpu_run.sh`; not run here (captures paused).
- Tests: `tests/house_lab_town_smoke.gd` (every house a node, ten near-far-near cycles exact, role box), `tests/test_lab_town_dump.py` (5).
- Departures: houses are drawn flat; the planner gives the slope street and the slope fixtures a ground tilt only in the single-house view, so the slope street is a flat plate here. The town scene has no screen proof yet.

### Slice 8 — interiors and the dwarven family trial (2026-12-17, branch feat/633-lab-interiors)

- The user: "What about internals? Will such a kit support building internals of the room using the same walls? Asking also for the dearven cities". Answer: one structural wall, an outer and an inner finish; inside walls are the same parts (solid partition, open passage, doorway with a real leaf), and the vertex rule picks the T and cross posts where inside walls meet. A dwarven hall runs the same mechanics with a rock-backed wall, piers, free columns, one floor and one vaulted ceiling.
- Corner reviewer findings fixed: a lone run's vertex now comes from `_post_box` (`footprint.run_vertices` builds quads from the declared end kind, no geometry of its own; an "inside" lone end gets its post), and every run end, exterior or shared, stops by `footprint.trim_ends` at its vertex's blocks (the post box plus, on an inside vertex, the stubs of the two outer legs; the obstacle-band rule `_holds` is deleted). `checks.vertex_faults` now also refuses a run that runs into a post or stops short of one, for shared runs too. Negatives added: a run end on no vertex, away from its vertex, of the wrong kind, two vertices at one point, a shared run too short or in the post. `post_free`, `post_along` deleted. `wall_fit.end_of` takes a bool or a kind name, the old (kind, margin) tuple is gone.
- Interiors: town house `h15` (lane, after h9): six ground rooms (3 x 2 cells) and three upper rooms. Solid partitions, an open passage, hinged doorways on both storeys, T posts where a partition meets the outer wall, a cross where four rooms meet. `checks.wall_faults` (in `run_all`, every fixture): every pair of touching rooms has exactly one wall run covering its shared side (no double wall, no missing wall), every bay is two finishes whose thicknesses add to the wall depth and meet, a partition is lined on both sides, an opening is one hole of the wall's depth with no finish in it.
- Dwarven family: `parts.KITS` (fill bays, aperture surrounds, post names, backing, end piece) per family, threaded as `family` through `fit_run`, `surround_for`, `vertices_of`, `run_vertices`, `derive`. `dwarven`: `ashlar`, `ashlar_half`, `ashlar_end`, `portal` (0.5 deep, head 2.8, its lintel the part `lintel_heavy`), `pier_corner|pier_inner|pier_wall|column` as the four post kinds, `rock_backing`, `vault_rib`, `vault_block`, `slab_ceiling`; the open passage is shared. `Fixture.setting = "rock"` makes every outer run a rock shell (backing on the outside, interior lining, no exterior finish) and builds ceilings instead of a roof. `Room.hall` joins rooms into one hall: one floor box and, in rock, one vault of ribs on the bay lines and stepped blocks between (the chamber gets a slab).
- Fixture `dwarf-hall` (town house, street `rock`, role `underground_hall`, off the town streets so it is an outer lot): a 3 x 2 cell hall (six cells joined by open sides), two free columns at the cross vertices, piers at the tee vertices on both long walls, a deep portal at the south, a lesser chamber through a stone doorway with a hinged leaf. Checks (`run_all` for rock fixtures): `rock_faults` (no roof, no exterior finish, every outer run rock-backed, columns free in one hall), `ceiling_faults` (exactly one ceiling and one floor over every walkable sample, clearance at least the tallest door, 3.3), `column_path_faults` (no column within a door width of the straight way between two doors of one hall).
- Lab scene: `house_lab_draw.gd` colours for the rock material and the new lot role. The cutaway (roofs off) lifts the vault, the section opens the inside walls; `tests/house_lab_town_smoke.gd` checks both for `h15` and `dwarf-hall`.
- Departures: the dwarven family's `Measures` are the timber table's (same wall depth, corner and storey); only part names, apertures, posts and the rock rules differ. The vault is blocks (ribs and a stepped crown), not a curved shell. The column-path check uses straight lines between doors, not a route search. The dwarven hall has no windows, no secret way and no stairs.

### Slice 9 — ups and downs, stone bases, roof pitch (2026-12-17, branch feat/lab-ups-downs)

- Climbs (`tools/house_lab/climb.py`): straight stair, quarter-turn stair with landing, ladder, trapdoor with an open hatch. Each cuts its well in the floor above; the floor over any room is joisted. `checks.climb_faults` (inside the room clear of its walls, well cut, arrival on the floor and free, even risers, headroom), `reach_faults` (every room reached through doors and climbs), `floor_cover_faults`.
- Stone bases: `town.STONE_BASES` none, plinth, a third of a storey, a full storey; outer faces and outer posts split at the stone line into `base_course` and `quoin`. `stone_faults`, `base_closed_faults`. A raised house (`h16`) climbs to its door and shows its cellar wall.
- Roofs at the kit's pitch of 50 degrees (`parts.ROOF_PITCH`); the eave is measured to the slab's outer edge.

### Slice 10 — dwarven halls (2026-12-17, branch feat/lab-dwarven-halls)

- `Room.levels` makes a room one to three storeys tall; walls, open passages, posts and the ceiling rise to `Builder.clear_top`. A room inside a tall room's height is refused (`room_inside_a_tall_room`); a tall room under a roof is refused (`tall_room_under_a_roof`), since the roof builder does not raise.
- `Room.columns` picks the column kind for a hall's free columns: `square` (the pier), `round` (shaft, base, capital), `fluted` (shaft with eight flutes), `tree` (a stone trunk with a flared root and four branches reaching into the vault). Drawn as boxes, cylinders and frustums (`house_lab_draw.gd`).
- A ceiling stops at the face of any wall or post that rises through it: a lower chamber beside a tall hall is cut around the hall's wall (`plan._lid`).
- Town fixtures: `dwarf-hall` (square, one storey), `dwarf-high` (3x2, two storeys, round), `dwarf-fluted` (4x2, one storey, fluted), `dwarf-great` (4x3, three storeys, stone trees, a one-storey chamber beside it).
- `checks.column_faults` (every column's main piece stands on its floor and reaches the ceiling it holds) was matching no column at all; it now keys on the vertex's own post. Tests `DwarvenHalls`: every kind at one to three storeys, a short column refused, the chamber ceiling, a room inside a tall hall refused, the way between neighbouring columns.
- Review (HOLD, e1ec310448) fixed: `rock_faults` and `column_path_faults` now see every column kind, not only the square one (the great hall's stone tree stood on the way from the portal to the chamber; the chamber moved to the portal's row). Lids are cut around any wall or post whose height passes through them, whatever its storey; a room with a room above gets no rock ceiling. New refusals in `plan.hall_wrong`: `hall_of_mixed_heights`, `hall_of_mixed_columns`, `room_levels_out_of_range` (1 to 3), `unknown_column_kind`, `open_side_between_heights`, `room_over_part_of_a_hall`, `room_beside_a_tall_room` (a room beside a tall room's upper height would give their wall two owners).
- Departures: the vault stays ribs and stepped blocks; tree branches are straight pitched boxes, not curved. A room beside a tall room's upper storeys is refused, not built: the storey tables do not yet know a tall room fills the storeys above its base.

### Slice 11 — castle family (2026-12-17, branch feat/lab-castle)

- The user: "Also castle kit? Basements, towers, higher walls of the buildings / Partially as models, i guess?"
- Kit `castle` (`parts.KITS`): ashlar bays, `arrow_slit` windows (0.4 clear), `portal` and `gate_arch` doors, piers at the vertices, square columns at the cross vertices, flagstone floors and stone steps.
- Roof kind `battlements` (`plan.BATTLEMENTS`): every top room gets a lead roof walk (`roof_walk`) at its clear top, cut round whatever rises through it; every top edge gets a `parapet` with `merlon`s spaced along it, and a corner merlon over each outer post. A top edge is an exterior run of a top room, or a shared run where a taller top room rises over a lower one; two rooms of one height get none between them.
- Higher walls and towers use the room heights of slice 10: the keep's great hall is two storeys high on round columns, its towers three; a curtain wall two storeys high with a passage inside runs between two towers three storeys high.
- Basements: the keep's undercroft is a 3x2-cell hall on square columns under the great hall, reached by a turning stair; the columns hold the floor above (`checks.column_faults` now takes the floor or ceiling directly above a column, and runs for every fixture).
- Models on named sockets: `tower/<room>/cap` (tower cap) for each room in `Fixture.towers`, `tower/round-x,z` (round corner tower) for each point in `Fixture.round_towers`, `gate/<door>/portcullis` and `gate/<door>/machicolation` for every gate arch. Door rows now carry their part.
- Check `checks.battlement_faults` (run for battlement fixtures): a walk at the top of every top room, a parapet on every top exterior edge, merlons standing on their parapet, a portcullis socket on every gate. Town lots `keep` and `curtain` (street `castle`, off the town streets, no stone base: a stone castle has no stone line). Tests `Castle`.
- Review (HOLD, cd49dbec47) fixed: a parapet is the top edge's wall carried up, from the wall's top to breast height over the walk, so it never floats where the wall stands on the lower room's side (the west towers' shared walls had a 0.45 slot). `battlement_faults` owns the whole top-edge rule: every exterior run of a top room and every shared run where a taller top room rises over a lower one has a parapet on its wall, breast high over the walk, with merlons on its own footprint; every outer corner of a top room has its corner merlon; the walk covers each top room on a 1-unit grid except where a wall stands through it. Which rooms are top is decided once (`plan.top_rooms`) and written into the room rows. A tower that is not a top room, a round tower off an outer corner, or towers on a building without battlements are refused.
- Departures: the castle uses the timber measures (wall depth 1.0, corner 1.3); thick castle walls need each family's own measures threaded through the footprint and the wall fit, a later slice. Round towers, caps, portcullis and machicolations are sockets only; no model is drawn on them yet.

### Slice 12 — irregular houses (2026-12-17, branch feat/lab-irregular)

- The user: "Also, consider adding each house some irregularities, make them look a bit different. Esp. on request."
- `plan.Look` (pitch, eave, tint) on every fixture; the roof builder takes the house's pitch and eave from it instead of the kit's constant, and the document carries them (`inputs.roof_pitch`, `inputs.tint`, the roof stand-in's eave).
- `tools/house_lab/vary.py`: `Variation(seed, amount, pitch, eave, tint, shifts, chimney)` and `vary(fixture, variation)`. A seed and an amount from 0 to 1 give a house its own pitch (the kit's 50 degrees, within 5), eave (0.8, within 0.3), tint (within 0.15), window and door places along their sides (within 1.5, which re-lays the bays around them) and chimney place (within 2). A move that would not build is left out. On request any of them is given exactly: a stated pitch, eave, tint, a shift for a named opening or a chimney shift; one that cannot build, names no window or door, or moves a chimney the house lacks is refused with an error. The castle lots moved clear of the dwarven halls so their pictures are not blocked. Castle review (LAND, cca97e61ba) follow-up: the walk check is exact (each top room minus its walk pieces and the walls standing through the walk leaves nothing), and the cut boxes round to the plan's grid, which removed zero-width walk slivers left by float noise.
- Town: every house carries a `variation` (default seed 0, amount `town.IRREGULAR` = 0.5) and keeps its `plain` fixture; `town.plain(key)` gives it back. The dump and `house_lab_draw.gd` draw each house's tint on plaster, timber, boards, plank, oak and shingle.
- Tests `Irregular`: every town house passes its checks at three seeds and amounts up to 1 at two headings; amount 0 keeps the kit's look; seeds differ and repeat; asked values are given exactly; an impossible shift is refused. The roof test now checks each house's own pitch and eave.
- Departures: no ridge sag, gable lean or jetty yet (each needs roof or upper-storey geometry of its own); bay widths vary only through the moved openings.

### Slice 13 — roof forms, coverings and stone feet from the towns study (2026-12-17, branch feat/lab-facts-1217)

- The user: "Add newly found facts to the mechanics - test the required roofs, basements."
- Roofs: a fixture names `roof_form` (gable, low, mono, flat) and, for mono, `roof_high` (the compass side of the high wall); `plan.Look` names its `covering` (thatch, shingle, slate, slab). `parts.COVERINGS` and `parts.ROOF_FORMS` hold each one's pitch range, thickness and eave range from the study; `plan.roof_look` resolves the house's pitch and eave (the covering's own default where the form allows it, else the form's, else the middle of the range, unless asked) and refuses a covering that cannot lie at the form, a pitch or eave outside it, and a mono roof without a high side (or a high side on any other roof). Thatch draws 0.45 thick and in its own colour. A one-sided roof stands a high wall on the open stretches of its high edge, topped by a wedge so it meets the roof's underside with nothing through it; a flat roof (one slab per block, falling 0 to 3 degrees, toward a taller block where there is one) has no eave or verge and a level parapet a quarter storey over its highest point on every open stretch of its edges; low roofs mark their fields walkable. The study's ranges hold (shingle 45 to 50 degrees, eaves 0.5 to 0.8). Each covering owns its default pitch and eave: shingle 50 degrees (the user's slice 3 decision) and 0.8 (the game's), thatch 52 degrees as the study draws it; a form whose range excludes the covering's default takes its own (`parts.FORM_PITCH`, low 20, mono 40) or the middle of the range, so the earlier houses keep their look; the covering table owns eave and thickness, and the roof stand-in keeps only the verge as the game's number. `vary` swings pitch and eave from that default toward either end of the range (truncated, never past it). Every one-sided prism (gable end, high-wall wedge, lean-to gable) peaks over its high edge; the roof check measures each prism's peak, which also corrected the lean-to gables that were mirrored before this slice. Gables and high walls of an all-stone house are stone.
- Checks: `checks.roof_faults` (cover, seams, valleys, seats, clashes and the new `roof_form_faults`) and `footing_faults` now run for every house in `run_all`. `roof_form_faults` reads the drawn pieces against the rooms, not the builder's records: along each high edge where the outside is not taller it wants one wall and one wedge reaching the underside, and along every open edge of a flat roof a parapet from the wall top to a quarter storey over the slab. `footing_faults` measures the ground in the house's own frame, so it holds at every heading. A slope that would bare more than a storey of footing is refused (`footing_deeper_than_a_storey`).
- Stone bases gain half a storey (the five-foot foot of 117694) and all stone (to the top of the house's rooms).
- Review HOLD (bcfdb2f3a0, `<storage>/reviews/claude/feat-lab-facts-1217-bcfdb2f3a0.md`) answered: the high wall no longer pokes through the roof, a partly open flat-roof edge gets its parapet, a flat roof beside a taller block builds, the study's shingle numbers, one owner for eave and thickness, rule tests before the main block, footing check at every heading with the kit's numbers, one footing-depth formula, an unsplit roof named as such.
- Town: a narrow street five feet wide (half a storey, Mason Road 117629) with a Fornost house (three storeys, flat, all stone), Harry's Manor (one-sided, high wall to the street, half-storey foot), a Tharbad house (low slate, all stone) on the north side, and two thatched Bree houses (half-storey foot, plinth) facing them.
- Tests `RoofFormsAndFoundations` (18).
- Third review LAND (aa0e7c360d, `<storage>/reviews/claude/feat-lab-facts-1217-aa0e7c360d.md`); its low findings answered: a gable listed but not drawn is reported, thatch takes the study's 52 degrees.
- Second review HOLD (88753a4060, `<storage>/reviews/claude/feat-lab-facts-1217-88753a4060.md`) answered: the mirrored prisms, owned defaults, prism peaks checked, one slab per flat block (a courtyard no longer splits it).
- Departures: lean-tos under a taller wall keep their own pitch rule and are not held to the covering's range (a thatched house's lean-to would need another covering); no hobbit holes, log walls or spiral stairs yet (the study's other gaps).


### Slice 14 — the far model of each house (2026-12-17, branch feat/lab-far-1217)

- The user: "Do you have the scaling implemented for this? I.e. from certain distance the house becomes one simplier model and is scaled as such?" Shrinking was in (outer houses only, about the door); the simpler model was not. The research note names it: one merged far model per building, keeping the roof, chimney, entrance and large braces.
- `far.far_of(fixture, doc)` builds it from the house's own plan: one wall block per roof range (stone up to the stone base, then the wall), one roof prism per roof side at the covering's top surface with a block under it from the wall top where the eave starts higher, a flat roof as one block of its covering to its parapet, rooms as blocks where there is no roof, and the chimney and each visible outside door leaf as they are. A house drops to a tenth of its pieces or fewer (cottage 107 to 5, the keep 669 to 9).
- `far.far_faults` checks it against the full house: every room cell has a wall block from the ground to that column's top, no wall block stands outside the house, each roof range's own far pieces are closed from the ground to their top (no slit under the roof), the far roof lies within 0.001 of the highest real roof surface at every sample (for a flat roof, its parapet top) and no far roof reaches where the real roof does not, every entrance and the chimney are kept. The far roof is the real roof's own planes, so it matches to rounding; the allowance is no simplification budget. It runs in `checks.run_all` for every house at every heading.
- Review HOLD (48237f652b, `<storage>/reviews/claude/feat-lab-far-1217-48237f652b.md`) answered: the slit between walls and roof closed and checked, flat roofs and roofs reaching past the house checked, the dump builds each plan once, the entrance dot and roofs-off work on the far model, an 8 m margin before a far house turns near again.
- The town dump carries each house's `far` pieces and `far_from` (the distance dial's far end). The town lab draws a house's far model once the camera is that far from it (`M` cycles auto, near and far), and back to full once 8 m nearer, so a house at the edge does not flicker; placeholders stay one block.
- Tests `tests/test_lab_far.py` (every house at four headings, the tenth, and each fault caught) and the town lab smoke (far and near counts, the far model inside the house, auto swap by distance).

### Slice 15 — colonnades and murals (2026-12-17, branch feat/lab-murals-1217; brief)

- The user, verbatim: "Which forms of the hall do dwarven halls support? Columns in the middle of large hall, columns, at the sides, like on the Blue mountains images we generated? Murals? Actually better murals, with proper placement? Right now we often place like 20 dame mural images next to each other. Or just one small one." Answer to the proposal: "Yes, please. We need murals in many different settings - houses, dwsrnen halls, caves."
- Today the lab puts columns only on the 16-unit cell grid: free columns where four cells meet, piers at tees and corners. The lab has no wall art.
- Colonnades: a hall names a column row spacing and an inset from its side walls, independent of the cell grid (rows of free columns forming a nave and aisles), and wall pilasters (half-columns) at the same spacing along its walls. Column kinds as today. Checks: doorways, ways and their clear volumes stay free; rows line up with the pilasters opposite; no column on a cell seam's wall or in a way.
- Bays: every inside wall face of a room is split into bays by its openings, posts, pilasters and piers. One function owns bays and every setting uses it: a timber or plaster house (bays between posts), a dwarven hall (bays between pilasters), a rock room (setting rock, bays from its openings and a set width).
- Murals: one picture per bay, never repeated side by side; size from the bay and the picture's own proportions (no tiling); a large centrepiece on the wall facing the main entrance; the same picture never in neighbouring bays; nothing over a door, window, way, column or pilaster. The numbers (margins, foot, least bay, centrepiece share) in one owned data place that FIX.1231 (the game's wall art) will read too.
- Result: `plan.Colonnade(hall, spacing, inset)` on a fixture lays two rows of the hall's column kind at stations `spacing` apart, centred along the hall's long axis and `inset` in from its side walls, a pilaster on each long wall at every station and one at each end of each row. A station whose column or pilaster would meet a wall, a doorway, a clear or kept volume is dropped and recorded. The four-cell vertices inside a colonnaded hall hold no post (`footprint.vertices_of` decides it), and the vault ribs stand at the stations. A colonnade is refused outside a rock hall of a kit with columns, closer than the least spacing, with no aisle or nave, or in a hall too short. `checks.colonnade_faults` holds columns at every station of both rows, pilasters opposite each station and at each row's ends, and nothing meeting a wall, a clear or a reserve volume; `column_path_faults` keeps the ways free.
- Result: `murals.bays(doc)` is the one function that splits every inside wall face (a real room on a closed run, at its storey) by its openings and by every placed solid, frame, clear or kept piece at the face in the picture band, so posts, pilasters, piers and furnishing all cut it. Bays narrower than `least_bay` are dropped, wider than `most_bay` split evenly, which gives a rock room its set width. `murals.lay` gives each bay one picture from the fixture's `art` set, sized to the bay by the picture's aspect (no tiling), never the same picture within `neighbour_reach` in one space; each space (a room, or a whole hall) gets one centrepiece on the farthest bay facing its main entrance (an outside door first, then the widest), taller (`centre_head_share`).
- Result: the numbers live in `data/props/mural_layout.json`, registered as `wall_art.layout` for FIX.1231 to read. `checks.mural_faults` (in `run_all` for every fixture with art) holds one picture a bay and every bay filled, the picture's proportion and its fit to the bay, nothing over an opening or a placed piece, no picture twice side by side, and the centrepiece on the facing bay. Rule and mutation tests in `tests/test_lab_town.py` (classes Colonnades and Murals); the town dump keeps each panel's colour and the lab draws frames in the set's frame material and panels in the picture's colour, checked by the town lab smoke.
- Fixtures (row G7): `colonnade-hall` (a 64 by 48 hall, fluted columns 12.8 apart, 10 in, a portal west and a chamber), `mural-house` (two timber rooms, a door between, windows) and `mural-cave` (a dwarven rock room, dwarven paintings).
- Review HOLD answered (2026-12-17, same branch): F1 a picture's aspect is read from its file's header (`murals.image_size`, PNG or JPEG) under `assets/murals`, none invented; every picture there today is square. F2 a culture's set is `data/props/rules.json` kinds.mural.appearances (its `any` list, else its `piece`), with only the frame material per culture in the layout file. F3 a station whose column or pilaster meets a door swing, an approach or a clear volume is dropped and recorded in the colonnade's `dropped`, never a diagnostic. F4 the four-cell vertices inside a colonnaded hall are through vertices (`footprint`), so pilasters replace the cell piers along the long walls and the bays between pilasters are even (spacing less pilaster width); a cell seam's clear piece no longer cuts a bay. F5 `least_picture` is 1.5 m: narrower, a picture seen from across a lab room (8 to 16 m) reads as a stain rather than a scene, which is the user's "just one small one"; a bay that cannot hold it with its margin and frame stays plain wall. F6 `checks.mural_faults` recomputes the bays from the placed pieces and the layout file with its own helpers, not the laying code; the mutation tests (no blocking pieces, no least bay, no split, no neighbour reach, no facing, no centrepiece, house posts) fail. F7 one kept-role tuple (`checks.KEPT_ROLES`, `checks.standing`), one local box, `face_of` without its unused run, the dead hall check gone. Note: `ceiling_faults` now asks for at least one ceiling over each walkable point and none strictly inside two, where it asked for exactly one; the off-grid ribs meet the vault boxes on shared edges, so a point on an edge would count twice. It is a looser check: an overlap only along an edge goes unseen.
- Second review HOLD answered (2026-12-17, same branch): N1 the planner drops a station or a row-end pilaster on one shared predicate, `checks.meets` (the kept volumes, door swings, approaches and clears, and every way between doors of the same hall, `checks.ways`/`on_way`, the same geometry `column_path_faults` uses), and records each drop with the pieces it tried and what they met; `colonnade_faults` rebuilds every drop and refuses one that names what its pieces do not meet, stands elsewhere or claims no wall where a wall stands. With a door added at south 38 three stations drop (the swing and the two ways) and the hall passes every check at four headings. N2 "stops short of a vertex with no post" holds again for every vertex but a through one, and a vertex row now says `through`, which the check holds to a postless tee or cross inside a colonnaded hall. N3 tests now hold the centrepiece to the farthest facing bay (both `murals.facing` and `checks._wall_centres`), the readable filter on both sides (a set of 6:1 pictures leaves the narrow bays plain), and a dropped row end. N4 each bay takes the picture of its set whose proportion best fits the bay's room (least `|log(aspect * band / width)|`, then fewest uses), never one hanging within `neighbour_reach`; the picture fills the band (`foot_share` to `head_share` of the wall, `centre_head_share` for a centrepiece) or the bay's width, centred; `mural_faults` refuses a picture where a free one fits better. With every picture square today a wide bay still holds a square picture of full band height (1.83 m on a 4.15 m wall); wider pictures in the sets are what fill wide bays (boundary for the user's look). N5 a set with too few pictures leaves the extra bays plain, recorded in the doc's `plain_bays` with the bays beside them, and never refuses the build (`mural_set_too_small` is gone); `mural_faults` refuses a plain bay that a free picture could fill. FIX.1231 should do the same in the game.
- Third review HOLD answered (2026-12-17, same branch): M2 the spread of a culture's set is a stated rule, guarded twice. `murals.lay` settles the bays until none changes: each bay holds, of the readable pictures not hanging within `neighbour_reach`, the best fit, then the one hung least in the other bays of the build, then the first in the set. So no picture hangs where a free one that fits as well hangs two or more times fewer. `checks.mural_faults` counts the hung pictures itself and refuses that case ("fits as well and hangs fewer"). The rule test: where every picture fits every bay alike (all square today), each picture of the set hangs floor(bays / set size) or ceil(bays / set size) times in every mural fixture (colonnade-hall 23 bays over 5 pictures: 5/5/5/4/4; mural-house 12 over 4: 3/3/3/3, was 4/3/3/2; mural-cave 8 over 5: 2/2/2/1/1). The reviewer's mutant (`uses` ignored) now fails both the rule test and the check (23 murals refused in colonnade-hall). M3 tests refuse a through tee in a hall with no colonnade and a through vertex that holds a post. M4 a test pins `on_way` to `checks.WAY_WIDTH` (2 m): a column 0.05 m inside half that width from the way stands on it, 0.05 m outside does not, both on a bare way and on the hall's own way through `column_path_faults`. M1 known limit for a later slice: a way is a straight line between door centres, so a second door's ways can cut both rows diagonally and strip a colonnade to one station (doors at south 40/46, north 40/52/58 or east 22 leave 1 of 4), with no refusal or diagnostic; the fix is ways that run along the nave, or a least-kept-stations refusal.
- Pictures and the game's rule (2026-12-18, branch feat/lab-mural-pictures-1217): 172 rendered murals imported (169 batch plus 3 trial) in sets per culture and setting (houses, dwarven halls, caves; Bree and Tharbad by area through facets.areas), each set with a frame. FIX.1231 makes the game's wall art (src/runtime/rooms/prop_wall_art.gd) read `wall_art.layout`: equal bays, one picture a bay at its own aspect, no tiling, panel top 3.05. The lab's set-spread tests now build their own small one-shape set, since the real sets outgrew the bays. Store push of the pictures, data/store.json and data/release/murals.txt still open; trial notes I8 (repeat spread), I10 (split-floor bays) and I11 (brightness, a look decision) still open.

### Slice 16 — split levels, dwarven stairs and hall forms (2026-12-17, branch feat/lab-stairs-1217; brief)


User, verbatim (2026-12-17): "Another complaint about the existing system - currently as soon as the ground shifts a bit, or the neighbour room has a drop. The whole wall setting breaks. This is mainly about the dwarven halls - they appear to have elevation changes. At least in some places. This will be checked and readings will either prove or disprove it, but this breaking of the kit is a problem we need to solve. Options are - fixing the terrain, so that here is no tilt, but this is not quite realistic. Or but fixing the kit to support such tilts."
Then, quoting the proposal ("Dwarven halls can be split-level. A hall over cells at different heights gets a terrace and a stair between the levels. Each column stands on its own floor and reaches the same ceiling, so columns on the lower side are taller. The ceiling stays level, or steps where the drop is large."): "We need nice dwarwen stairs flowing down to connect the levels!"

Rule: level floors, stepped seams, walls own the gap (kit absorbs tilt; terrain keeps it).
- Room floor level, offset from measured ground snapped to risers; footing/plinth below (exists).
- Seam by drop: threshold (cm) / steps or ramp in the opening (to ~half storey) / stair flight or terrace edge with railing (larger).
- Wall stretch from the lower floor on either side to its top.
- Split-level halls: terrace + grand dwarven stair: wide, flowing (broad flight, landings, possibly flared or curved/cascading, balustrades in stone, piers at landings), placed on the hall's axis or along the terrace edge; columns per floor up to one ceiling; ceiling level or stepped.
- Checks: no gap under walls, nothing sunk, every way walkable over its drop, headroom over stairs, stair clear volumes.
- Thresholds from the dwarven-hall readings.

#### The user's reference pictures (2026-12-17), keep/image-batches/dwarven-halls-2026-12-17-refs/
User, verbatim: "Okay. Bays are colonadden like on the first 3 screens right? Can we in general reproduce this type of halls? Can we also have this dwarven stairs? Like on the fourth screenshot?"
- moria-doors-stair-1/2 (Moria doors painting): long nave, paired massive square piers, corbelled stepped arches over the nave, a grand central stair the full nave width rising along the axis, repeated portals into depth, bays/niches between piers.
- hypostyle-hall: grid of huge round columns with ringed capitals and banded shafts, cross (domical) vaults between columns, ribs.
- wall-stairs-ruin: stairs built against a wall, climbing on a solid stone base and on an arch, turning at landings; ruined wall edge.
Slice 16 scope adds: stair forms axial grand stair (nave width, landings) and wall stair (against a wall, solid base or arch underneath, turning landing); ceilings corbelled stepped vault and cross vault per column bay; column profile rings (base, bands, ringed capital); hypostyle (colonnade rows across the whole hall).

#### Slice 16 result, part 1 (2026-12-17, commit 186cb4fa0a; WIP, parts 2-4 open)
Done: split levels in the house lab (tools only).
- A room has a `drop` below its storey's level, a whole number of risers. `plan.terrace(rooms, slope)` steps a storey's rooms down the ground: each room's floor is the highest ground under the house, snapped down to risers. The kit absorbs the tilt and the terrain keeps it.
- On a seam between two drops the lower room owns the wall (`footprint._owner`). The wall runs from the lower floor to the ceiling, and the run rows carry `base` and `top`.
- The opening sole sits at the higher floor. Whole-riser steps fill the low side (part `step`), each under a `stair clear` reserve of HEADROOM.
- Floors sit at each room's floor and are cut by the walls of their own storey only. Footings reach under posts that go lower, and every footing is a whole number of courses high.
- Named thresholds (parts.py):
  - `THRESHOLD_DROP = 0`: a seam at one floor is a plain threshold, because a drop below a riser cannot be walked.
  - `STEPS_DROP` = half a storey snapped down to risers (2.0): the most an opening can climb in steps within the wall's depth and the low room's reach without blocking the room. A deeper seam needs a stair or a terrace edge (`drop_without_a_stair`).
- Faults named by `plan.drop_wrong`:
  - `drop_off_the_risers`: a negative drop, a drop of a storey or more, or one not a multiple of a riser;
  - `drop_over_a_room`: a dropped room stands over a room of the storey below;
  - `drop_without_a_stair`.
- Checks in `checks.level_faults` (run_all "level"): the wall base is the lowest floor of its rooms; steps are whole risers; the stair clear is at least HEADROOM; a built room is not sunk under its ground. Also changed: `column_faults` (a column stands on the floor under it), `floor_cover_faults`, `footing_faults` (whole courses) and `base_closed_faults` (probes up to the run base).
- Each check has a mutation test in tests/test_house_lab.py SplitLevels. The fixture h14 is a two-level stone house up the slope (h14-low drops 1.75).

State for the next worker (parts 2-4 not started):
- Part 2, the dwarven stairs: an axial grand stair (nave-wide, landings, piers, balustrades) and a wall stair (solid or arched base, turning at a landing), in the hall's stone and column kind. Seams deeper than STEPS_DROP are where the stairs go. Their place is `drop_without_a_stair`: turn that fault into "builds a stair or a terrace edge". The materials `terrace_edge`, `balustrade` and `baluster` are already in parts.py.
- Part 3, the hall forms: a split-level hall with a terrace (each column on its own floor, up to one ceiling); a hypostyle grid; column rings; a corbelled stepped vault; a cross vault per bay.
- Part 4, the fixtures: a Moria nave, a hypostyle hall and a wall stair. The part-storey house on uneven ground is done (h14). `far_faults` and murals still pass.
- The thresholds still need confirming against the dwarven-hall readings.

#### Slice 16 result, parts 2-4 (2026-12-17, branch feat/lab-stairs-1217; tools only)
- Part 2, the dwarven stairs (commit da215de5b7). A deep open seam in a hall takes a `plan.Stair(upper, lower, form, width, base, toward)`. `axial` is a grand stair down the nave; `wall` runs against the side wall. Both stand on `solid` stone or on `arch`es, with a landing every FLIGHT risers, piers on long drops and stone balustrades. Every other run of a deep seam is a terrace edge with a rail at breast height. The plan names `stair_off_a_terrace` and `stair_too_long`. `checks.stair_faults` checks the kit riser, tread and landing depth, flight length, the chain from sole to foot, the foot on the lower floor, headroom, blockers and rails. Each check has a mutation test (tests/test_house_lab.py DwarvenStairs).
- Part 3, the hall forms:
  - A room has `vault` (`barrel`, `corbel` or `cross`; one kind a hall). The plan names `unknown_vault_kind` and `hall_of_mixed_vaults`.
  - `corbel`: flat aisle stones, then corbel courses stepping in from both colonnade rows to one crown.
  - `cross`: ribs on every row and bay line, and a web rising from them to the middle of each bay.
  - `Colonnade.rows` (two or more, spread evenly between the insets) gives the hypostyle. The plan names `colonnade_of_one_row`.
  - The column kind `ringed` is a base, BANDS bands on the shaft and RINGS rings widening to a capital.
  - A split-level hall: each column stands on its own floor and reaches the one ceiling.
  - Root fix: a post-less hall vertex (a colonnaded hall) now lets a seam between two floors trim the seams that cross it (`footprint._through_legs`). Before, a terrace rail stood in the clear of the crossing opening.
- Part 4, the town fixtures (tests/test_lab_town.py HallShapes):
  - `moria-nave`: 5x3 cells on two floors, square piers in two rows, a corbel vault and a grand stair down the nave.
  - `hypostyle-hall`: 4x4 cells, four rows of ringed columns and cross vaults.
  - `wall-stair-hall`: 3x2 cells on two floors, ringed columns, a cross vault and a wall stair on arches.
  - `far_faults` holds for all three, and murals find bays in each.
- Facts rows `lab.hall_stair` (plan.py:stair_plan) and `lab.hall_vault` (plan.py:_ceilings).
- Not yet seen by eye: the shapes are checked by rules only, and no capture has been taken. The STEPS_DROP and LANDING numbers still need confirming against the dwarven-hall readings.

### Slice 17 — flush dwarven piers, aligned window columns (2026-12-17, branch feat/lab-joints-1217; tools only)

User, verbatim (2026-12-17): "In dwarven halls the grey joint elements are quite bulky - bigger then the walls" and "Also upper and lower floors in case of fornost playable have windows, which do not align on the Y axis, i.e. vertically".
- Joints: each kit family has its own `Measures` (`parts.MEASURES`: timber house, dwarven, castle), read from the fixture's family by the post box, the run end margins, the table inset, the vault rib and the colonnade width. Dwarven and castle piers are as deep as the wall (1.0) and flush; free columns and colonnades keep 1.3 (`column`); timber posts keep their 0.3 `proud` projection. `checks.joint_faults` (run_all "joint") refuses an outside, inside or tee post wider than its walls plus its kit's projection, with a mutation test (a widened pier). Fact row `lab.joint_size`.
- Windows: `vary.columns` groups the plain fixture's openings by front line and position; variation draws one shift per column and moves all of it or none. An asked shift moves its opening's column. The rule test holds for every lab town house at five seeds.
- Not seen by eye: no capture taken. The shared measures (wall depth, skin, riser and so on) are still module aliases equal across kits.

### Slice 18 — houses wall to wall (2026-12-17, branch feat/lab-party-1217; tools only)

User, verbatim (2026-12-17): "But the buildings have to stand wall to the wall, lter, in the city, right?" and, on a shared wall owned by the taller house: "This is not really necessary, is it? Houses may be of different material, different material inside."
- Part A, wall to wall: `House.party` and the town gap are gone. The town lays each row through `_lay` as a `Frontage` whose members are houses and named `Gap`s (`alley`, which must hold its street, or `ruin`); `_abut` reads which sides touch from the laid plots (`touching`) and writes them to the plain fixture's new `abut` field before variation. Each house keeps its own complete walls and materials; touching houses stand flush, no gap and no shared volume.
- Rows: the lane runs h1 to h4, the alley, then h5, h15, h16, h9 to the cross street; the wide street h8, short, h6, a ruin gap, h7; the square h10, h12, a ruin gap, h11; the slope h13, h14; the narrow street fornost, harry, tharbad on its north side and mages, thatched on its south side. A window that falls on a touching stretch is moved by `_abut` to a free front of its room (see the re-review entry below); the fixtures keep their windows where they were drawn.
- Roofs: on an abutting side the roof has no eave and no verge; the plate's outer top corner stands on the plot line, and a wall-material wedge (`roof.close_flush`) closes the wall up to the roof edge. The far model closes a roof flush on every side with one block above the walls (`far._under_top`), so it stays a tenth of the near pieces.
- Checks (town_faults "neighbours"): a gap in a wall-to-wall row, shared volume between two houses, and any piece over the neighbour's plot are refused, each with a mutation test; an alley gap must hold its street. Fact row `lab.house_adjacency`.
- Draw cost, not culled: 12 touching pairs among 35 houses hide about 2600 m2 of wall faces (both houses' faces, up to the lower wall top). They are drawn and z-hidden; culling them is left for later.
- Not seen by eye: no capture taken.
- Review HOLD on 8c937eebf3, answered (2026-12-17): the flush rule is now one town check over every abutting side of every house, not a sampled test. `town.flush_faults` (town_faults "flush") samples just inside the plot line, in the placement frame (floor lift included), at each cell along the touching stretch, and needs the union of the house's pieces to cover the floor lift up to the lowest roof plane over that point (a higher verge over a lower roof is free); it names "no wall face on the plot line" (the outer wall face is not on the plot line, F3), "the wall stops below the flush roof edge" and any other opening in the face. `town.opening_faults` (town_faults "openings") refuses any opening on an abutting side; the hand moves on h5 and h16 are undone (superseded by the re-review entry below). `_near` pairs houses by the overlap of their hulls (plot plus every piece), with no fixed reach. The check found the flush closure wrong: the wedge left a sliver open at each gable end, so `close_flush` now lays a wall box up to the plate's inner bottom edge and a capping prism up to the roof edge. Tests force every door-free side of every row house to abut and hold the rule (a side the rooms do not fill, h7's L, is refused), with mutations for a short room, a missing closure piece, a door on an abutting side and a piece reaching far over another plot.
- Re-review HOLD on 1c00ec09c2, answered (2026-12-17; the coordinator's decision on R4): windows no longer vanish. `_abut` moves a window on a touching stretch to a free front of the same room and storey, the opposite front first, then the nearer free side, at the same place along the wall, a place in line with another storey's opening on that front, or the middle or a quarter of the room's wall, the first that builds; so h5's windows go to its west front (24 and 4), h16's to its north front and h10's to its west front. Each move is recorded in the fixture (`moved`) and in the built doc (`moved`: source, room, from, to, rule). A window with no free front left is dropped and recorded; if its room is real and that was its last window, the build is refused with `window_without_front` (plan.stranded_wrong), never built windowless. Doors on a touching stretch stay refused. The opening rule and the move use the touching stretch (`walled`, over `stretches()`), not the whole side, so an opening on the free part of a partly touching side (h15, h3, h10) is allowed. Tests: every move recorded in plain and doc, no real room loses its last window, a room boxed in on every side is refused, a door on every touching stretch of every house is refused, an opening on every free part of a partly touching side is allowed.
- Third review HOLD on cefb77f825, answered (2026-12-17; the coordinator's decisions on R2 and R3): surrounds may not touch. `wall_fit._reserve` refuses two opening surrounds on one wall run closer than the family's `surround_gap` (`parts.Measures`, one post width: 1.3 timber, 1.0 dwarven and castle) with `surrounds_too_close`, for every opening, not only moved ones; the move skips spots that break it, so h5's back window now goes to its north front (8) instead of butting the alley door on the west. No other town house changes; the lab fixture `wall16-windows` moves its two windows to 4 and 12. On each front the move tries the places where another storey's opening stands before the window's old place, so a moved window joins that column. The recorded rule names the front that took the window (the opposite front, the nearer side front, the farther side front), and a window no spot takes records the codes that refused it. A `Variation.shifts` entry naming a dropped window leaves the house unvaried and is a town fault (town_faults "openings"), not a crash. Tests over every house: walled on each side in turn, a moved window shares a column with another storey's opening whenever one such spot builds; stacked spots come first on every front; the recorded rule matches the front; surrounds closer than the gap are refused for every family; a shift naming a dropped window is reported.
- Part B, narrow plots (not started, state note): user, verbatim (2026-12-17): "May it be possible to place like fake, fake, real house, fake?" A cell is 16 m, so four plots in one cell are 4 m each. The timber kit cannot put a door in a 4 m front: the corner posts take 1.3 m at each end (clear span 1.4 m), and the only timber door surround (`parts` "door") is 4 m long around a 2.0 m opening, so a door needs a front of at least 6.6 m. The folk door is 1.2 to 2.4 m wide. Before the split can be built, one of these needs choosing: a narrow door surround (about 1.4 m around a 1.2 m opening) with smaller corner posts where a front meets a touching neighbour; plots wider than a quarter cell (three plots of 5.33 m, "fake, real, fake", with a door surround of at most 2.7 m); or a frontage longer than one cell. What is planned once that is settled: `_split(key, street, "fake fake real fake", exit="north")` lays the plots as a frontage (each plot 4 to 6 m, the plots tiling whole cells); the real plot is one long room with the exit door; decorative plots have only decorative rooms and windows, and draw storeys, roof form, covering and stone base from a table so that no two in a row are alike; the town checks hold exactly one real plot with the exit door, sealed decorative plots and no gaps, each with a mutation test.
- Fourth review HOLD on fdb124abae, answered (2026-12-17): the surround gap is no stored number; `Measures.surround_gap` is the family's post width (`corner`), so the two cannot drift. Follow-up (review F7, not a regression, no town house hits it): `vary` can still raise on a house whose moved window joins a column with a different named shift, an unmovable partner or a shift that no longer builds; treat such a vary failure like a dropped shift (keep the house plain, report a town fault) with a forcing test.
- Part B decision, the user (2026-12-17): "Decision for the narrow houses - do as you say. My 4 or so in the room was exaggeration, i guess." So: narrow town houses get their own family sizes (flush posts where they touch a neighbour, a narrower door surround), plots of about 4-6 m with varied widths per cell; a row longer than one cell is allowed later for long streets.

### Slice 18 part B — narrow plots, "fake, real, fake" (2026-12-18, branch feat/lab-plots-1217; tools only)

- Family: `parts.NARROW_FAMILY` ("narrow_house") is the timber house with slim posts as deep as the wall and flush with it (`Measures.corner` 1.0, no `proud` projection), a narrow door surround (`door_narrow`, 1.4 around a 1.2 by 3.0 opening, inside the folk door sizes) and a narrow window (`window_narrow`, 1.2). Each number has one source; `parts.least_plot(family)` is two posts plus the kit's door (3.4), and `plan.furnished_width(family)` is two posts plus the table's short side and its margins (4.2). The furnishing table now turns to lie along its room's long side (`plan.table_along`), so a narrow room holds it.
- Plot range (the coordinator, 2026-12-18: the 4-6 m range is the user's accepted target, so the plot count follows from it, not a fixed four): `parts.Measures.plot` holds the family's target plot widths, (4, 6) for the narrow house, beside the kit's hard narrowest (`least_plot` 3.4, and 4.2 for the real plot with its table). The checks enforce the narrowest; the range is the split's target.
- Split: `town.split_frontage(key, street, exit, span)` derives the plot count from the range: `plot_layouts` finds the most plots that fill the frontage with every plot in the range (the real one also over its narrowest) and no two neighbours equal, on the 0.25 grid; the variation picks where the real plot stands among the layouts that fill, and `plot_widths` draws the widths per seed, each step kept only if the rest can still fill. A 16 m cell takes three plots; 14 m three, 18-20 m four, 22-24 m five, 26-28 m six, 30-32 m seven; exactly 12 m has no split (three 4 m plots are equal, two plots would pass 6) and is refused. The real plot has one real ground room, the exit door and a back window; decorative plots are sealed (every room decorative, windows only, on the street front) and draw storeys, roof form with covering and stone base from tables so that no two neighbours share any of them.
- Lab fixture: the narrow street's south row now ends in the split cell, exit north to the street: `cell-0` 5.0, `cell-1` 5.25, `cell-2` 5.75 (fake, fake, real). The far model holds for every plot (`tests/test_lab_far.py`).
- Checks: `town.split_faults` (town_faults "splits") refuses other than one real plot, a real plot with no door on the exit side or no table, a decorative plot with a real room, door, climb, furnishing or a window on a touching stretch, a plot under the kit's narrowest, a plot count other than the most the frontage takes, equal neighbours, and a gap or overlap in the frontage; each has a mutation test in `tests/test_lab_plots.py` (NarrowPlots), with rule tests over every frontage from 12 to 32 m and several seeds (the count is the most: one more plot never fills; widths in range, unequal, summing to the frontage), the least plot holding the door and no less, and the real plot at its least holding its table. Fact row `lab.frontage_split`; `lab.joint_size` names the flush slim post.
- Look fixes (the coordinator, 2026-12-18, judged on the narrow row's elevation, "judge by look, not numbers"):
  - Frame under plaster: each timber family's measures now set the frame width round an opening (`Measures.trim`, 0.3 timber, 0.15 narrow), the half-width of an outer post's timber face (`Measures.face`, 0.4 timber, 0.25 narrow) and the most frame a front may show (`Measures.frame_share`, half). `plan._trimmed` lays trim-wide jambs, lintel and sill with plaster field pieces round them; an outer post shows only its face and plaster fills the rest of its box. `checks.front_faults` (run_all "front") sums the frame and plaster each exterior front shows and refuses frame over the share; every town front is now 5 to 25 percent frame.
  - One post line at a touching side: of two houses wall to wall the one standing west or north keeps its outer posts on the shared side; the other's yield (`plan.post_face` returns none, the post is plaster). `checks.vertex_faults` refuses a yielding corner that shows a post. All 16 touching pairs of the town show one line.
  - Narrow window sets: the narrow kit has a slit (0.6), the standard (1.2) and a wide (1.8) window. `town.window_sets` draws per plot one to three columns on the 0.25 grid that fit between the posts with the surround gap (checked with `wall_fit.fit_run`, the door too where it stands), then the storeys each column opens on; on a house of more than one storey each column opens on at least two storeys, and every storey opens at least once. The real plot's door takes one column, so it may stand off the middle.
  - No twins: no two plots of a row share a face (storeys, roof form and covering, and the front's openings storey by storey, by kind and size); `split_frontage` draws again until the face is new.
  - Checks: `split_faults` refuses a storey front with other than one to three openings, an opening in no column, and two plots sharing a face, each with a mutation test, and a rule test over every frontage from 12 to 32 m and three seeds. Fact rows `lab.timber_front` (new) and `lab.frontage_split`.
- Timber frame back (the coordinator, 2026-12-18, on elevation 2: "it overcorrected: the timber houses no longer read as timber-framed"; the complaint was only posts and surrounds taking about half the width as solid dark blocks):
  - The narrow measures are now trim 0.3 and face 0.3, so jambs, lintels and posts show a readable beam, not a hairline. Every storey's plaster front carries a trim-high timber sill beam at its foot (part `sill_beam`, `plan.Builder.wall_bands`, above the stone base where there is one), on the plaster pieces and the outer posts' plaster fill.
  - The frame share stays the upper bound and gets a lower bound: `checks.frame_gaps` (in run_all "front") refuses a timber front whose end posts do not show a trim-wide timber face from the storey foot to its top, or a storey with no timber band of trim height across its whole front (timber and openings). Rule test over the fixtures and every timber town house, and a mutation test for each bound (rails turned plaster, post faces dropped). Frame share now at most about a third.
  - Slits as extras: `parts.Kit.extras` names the narrow kit's slit; `town.window_sets` keeps a storey's front windows to at least one room window (standard or wide), and `town._front_faults` refuses a storey whose only front windows are slits, with a mutation test.
  - Elevation 3 drawn with floors and roof profiles (storage tmp, scratch only).
- Not seen by eye: no capture taken; the town smoke draws the plots headless.
- Review fixes (review of ea7f5e6796, HOLD):
  - Partial touches: `plan.Fixture.touch` holds each touching side's stretch in the house's own coordinates (`town.touch`, recorded by `town._abut`; `Fixture.abut` is now the sides read from it). `plan.yields` gives up an outer post only where the neighbour's stretch reaches it, so h3's north-west corner, beyond its touch with h2, keeps its post. `checks.frame_gaps` refuses any outer corner off every touching stretch that shows no post face; rule test over every timber town house with a partial touch and a mutation test on h3's corner.
  - Frame rules on every split: the stone bases a plot draws are those that keep the sill rail clear of the windows (`town.plot_bases`: none, plinth or a full storey for the narrow kit), and `split_frontage` keeps only plots whose built front passes `checks.front_faults` (frame share and rails), so the bound holds by construction for every split, not only today's seed. The over-seeds test lays every frontage from 12 to 32 m for three seeds wall to wall and runs `split_faults` (real door, table, sealed plots, columns, twins) and `checks.run_all` on every plot.
  - A frontage no split within the range fills (exactly 12 m: three 4 m plots are equal, two plots would pass 6) is refused by design, as the reviewer agrees; ticket 8 frontages must avoid it.
  - Notes: `Split.street` and `Split.x0` are gone; the frontage check reads the plots themselves (each starts where the one before ends, the last ends one span past the first). The openings per storey (`town.FRONT_OPENINGS`, 1 to 3) and the least storeys a column opens on (`town.COLUMN_STOREYS`) have one place. The `lab.timber_front` drawn check names `frame_gaps`.
- Re-review fixes (review of 77d1bb4990, two HOLDs):
  - Built to pass, no generate-and-filter: `town.front_share` works the front's frame and plaster out from the measures (posts, sill rails, each opening's surround), matching `checks.front_shares` exactly. `plot_bases(width, real, family)` offers only bases whose real back window and some front layout fit the share, `column_sets` and `front_layouts`/`window_sets` offer only parts that fit, and `split_frontage` picks once per plot; `checks.front_faults` stays a guard whose raise cannot be reached. The least plot width is the larger of the family's plot range and its narrowest (door between slim posts, table for the real plot). Survey: every span from 9 to 25 m over six seeds lays with no fault; 2 and 3 plots both occur, 13 widths from 5 to 8 m.
  - Posts yield only to a shown post: `plan.Fixture.shown` holds the (storey, x, z) corners where a neighbour shows its own post (`town.shown`, read from the neighbour's fixture and lift); `plan.yields` gives up a post only there. A taller house beside a lower one keeps its posts on the upper storeys, and a house beside a placeholder keeps them all. `town.exposed_corner_faults` (town faults "corners") reads the neighbours' built docs and refuses a yielding corner no neighbour shows a post at; mutation tests for a placeholder neighbour and a lower neighbour. The old `checks.frame_gaps` touch clause, which read the same input that drove `yields`, is gone.
  - Follow-up (review note 3c, not done here): `roof.py:146` still reads `fixture.abut` by side, so on a partial touch (h3 west) the eave is cut to the plot line along the whole side, the exposed stretch too. It should cut only along the touched stretch.
- Re-review 2 (review of 432365733b, HOLD on the lift skip):
  - Posts across lifts: two houses touching on different lifts (h15|h16, h16|h9 on the slope) each keep their own posts, side by side, because the neighbour's post stands at another height and yielding would leave an exposed corner. Only on the same lift does one house show the shared post line. The fact `lab.timber_front` says so, and `test_a_touching_side_shows_one_line_of_posts_at_one_lift_and_two_across_lifts` asserts both cases instead of skipping the sloped pairs (pairs with a placeholder are still skipped: it draws no posts). One post line on a slope would be a user call on the look.
  - Slits built in: `town.window_sets` no longer redraws a set whose storey shows only slits. `town.storey_layouts` offers only layouts whose columns can open on enough storeys, a slit opens on the ground only where a room window can share it, and a row that would show only slits gets a room window of the layout; `_rooms_read` stays as a guard that raises.

### Slice 20 — the Bree body, part 1: jetties (2026-12-18, branch feat/lab-bree-body-1218 on feat/lab-plots-1217; tools only)

- The user, 2026-12-18: "For bree I noticed - upper storeys do not sit straight on top of the lower storeys. Roofs are not two sides. Lots of little detail - how can we make our houses standout? Look different? Every house should be a bit individual?" and "continue work on getting the kit ready, get the bree look first."
- Reach: `town.reach` gives each house per side how far it may stand out. The street front gets the street's allowance. A free back gets the least of the allowance, half the gap to the next house and the gap to another street (rounded down to the 0.25 grid). A touching side gets nothing. `town._abut` sets `abut` and `reach` together.
- Jetty: `Fixture.jetty` holds one word per upper storey (none, small, large). The sizes come from `parts.Measures.jetty` (timber 0.25 and 0.5; none for dwarven). `plan.jettied` grows, by the summed steps, only room edges on the plot line of a side with reach. Floors, walls, posts, stairs and roof follow the jettied storey. `vary` draws a word per storey and keeps the largest set that builds; the room's words fix it (a fixed jetty that does not build is refused). The overhang rests on joist ends and brackets (`plan.overhangs`, the doc's `jetty.overhangs`).
- Roof: `roof.derive_ranges` now anchors its span lines on the ground plot, not on the outermost room edge. Before, a one-sided jetty moved the anchor and split the roof into a range plus a sliver whose flush end overreached the plot line. An overhang now widens its edge band.
- Checks: `plan_faults` past_reach refuses drawn pieces, eaves included, past a side's allowance. `checks.jetty_faults` (run_all "jetty") refuses a joist end or bracket over a door swing or approach, an overhang with no joists, a joist gap wider than the family's spacing allows, and an overhang on no bracket. Plan diagnostics: jetty_unknown, jetty_storeys, jetty_without_reach, reach_side, jetty_family. Mutation and rule tests are in `tests/test_lab_town.py` (Jetties). Fact row `lab.house_jetty`.
- Elevations (storage tmp, scratch only; front of h1 to h5, side of h2 and h5): h2 shows a large jetty under its top storey, with joist ends and brackets, and h5 a small one. Compared with the Bree row reference: there, every storey and the gable steps out, and all gables face the street. Here most houses draw no jetty, because the eave (0.75 to 0.8) plus even a small step is more than the 1 m street allowance on a side where the eave faces the street.
- Left for part 2 (roofs, in the one RoofBuilder): front gable or along the street drawn per house (a front gable puts the verge, not the eave, over the street, so jetties fit), a cross gable over a bay, 0 to 2 dormers, half-hipped ends, a slight ridge sag, and the jettied gable. The far model, its checks and the slice-18 flush sides must still hold.
- Not seen by eye: no capture taken.

### Slice 20 — the Bree body, part 2a: ridge direction and street reach (2026-12-18, branch feat/lab-bree-roofs-1218 on feat/lab-bree-body-1218; tools only; WIP)

- Ridge: `Fixture.ridge` holds the room's word, across or along the street. `Fixture.street` is the house's street front, which `town._abut` sets. `plan.ridge_axis` turns the words into the roof's axis: across puts the gable ends, and so the verge, over the street. `vary._ridge` draws across for most houses (`ACROSS_SHARE` 0.7) and keeps the other word when the drawn one does not build. A named word that does not build is refused. Harry's words keep the ridge along the street. Checks: the plan diagnostic ridge_word_unknown, and `checks.ridge_faults`, which refuses a built roof whose street side contradicts the words. Fact row `lab.house_ridge`.
- Reach, the root cause of "most houses draw no jetty": `STREET_EDGE_ALLOWANCE` (1 m) was the narrow street's number, applied to every street. `town.allowance` now gives a front half its own street's width, floored to 0.25 m, so two fronts facing across a street can never meet. `House.allow` may only lower it. No check was loosened. Now h2, h5, h15, h16, h9, h6, h11, h14, cell-0 and cell-2 jut. Harry, Tharbad and the mages stay unjettied: they face the narrow street (1 m each) with an eave.
- Fixed on the way: `plan.jetty_steps` was a list indexed by storey, so a cellar (storey -1) took the top storey's step. h16's cellar floor overlapped the footing. It is now keyed by storey 1..n, and a cellar takes no step. Test: CellarJetty.
- Tests in `tests/test_lab_town.py`: RidgeWords, StreetAllowance and CellarJetty. Mutation checks: making ridge_axis return the fixture axis fails three ridge tests, and a cellar taking a step fails CellarJetty. The Roofs and Jetties tests now state their rule per roof field, and per side against the same house without a jetty, rather than today's axis.
- Left for part 2b, in the one RoofBuilder: a cross gable, 0 to 2 dormers, half-hipped, hipped and mono-pitch ends, a ridge sag on old houses, and a gable that juts with the top storey.
- Not seen by eye: no capture taken. Elevations exist only as scratch drawings in storage tmp.

### Slice 20 — the Bree body, part 2b: the jettied gable (2026-12-18, branch feat/lab-bree-roofs-1218; tools only; WIP)

- Jettied gable: `Fixture.gable_jetty` holds one word (none, small, large; plan.JETTY_WORDS). `RoofBuilder.stepped` steps a gable end out by the family's jetty size only when the range is a gable, the end is free, it is on the plot line and that side has reach. `extent` adds the step to the verge, so the fields, ridge and far model follow it, and the gable prism moves out with it. The step rests on joist ends and brackets placed by `plan._jetty` (the storey jetty's code, now shared), and its overhang rows go into the doc's `jetty.overhangs`, so `jetty_faults` covers them. `past_reach` refuses a step past the street allowance.
- Words and variation: plan diagnostics gable_jetty_unknown, gable_jetty_without_jetty (no stepped storey) and gable_jetty_no_end (no free gable end on a reach side, e.g. ridge along). `vary._gable` draws a word for a house with a stepped jetty and keeps the largest that builds; a named word that does not build is refused. Today h5, h6 and h14 draw large and h11 small.
- Check: `checks.gable_step_faults` (in roof_faults) refuses a gable face or verge not at the step its words and reach call for, a wanted step missing from the roof's steps, and a listed step on no reach side. Tests: JettiedGables in `tests/test_lab_town.py` (moved gable, short verge, popped reach side, cleared steps, removed joists, wrong words, vary). Fact row `lab.house_gable_jetty`.
- Empty upper fronts (bree-roofs-lane-front.png): that drawing looks from the north, at the backs of the lane houses, and blind backs are right. The real gap is fixture data: h5 (h5-up) and h9 (h9-up) give their upper storeys no openings on the street, and `_front_faults` checks only split plots. Not a roof or jetty cause; left for a fixture pass.
- Left, and why: hipped and half-hipped ends and a ridge sag cannot be built from the box and prism unions that the far model and far_faults use; they need a new far shape first. Then cross gables, 0 to 2 dormers and mono-pitch drawn by vary.
- Not seen by eye: no capture taken. Scratch elevations (bree-roofs2-*.png in storage tmp) show the h5 and h6 gables stepping out on joists and brackets. No soffit or floor closes the underside of the gable step, so one can see up between the joists.

### Slice 20 — the Bree body, part 2c: hipped and half-hipped ends (2026-12-18, branch feat/lab-bree-roofs-1218; tools only; WIP)

- Done (item 2 of 4): roof surfaces are convex solids, not boxes and prisms. `tools/house_lab/hull.py` cuts a column under a set of roof planes (`column`, `section`, `plan`). Each roof field, hip plate and gable band is one `hull` placement with `points` and `faces`, laid out through the same `Frame` as before. The dump keeps the points, `town.py` measures a hull by its section, and `house_lab_draw.gd` meshes it.
- Words: `Fixture.roof_ends` is gable (the default), half or hip (`parts.ROOF_ENDS`; the half-hip knee is `parts.HALF_HIP_KNEE` = 0.6). `RoofBuilder.choose_ends` hips only free ends. An end that is flush on the plot line, stepped, joined, or too short stays a gable. The diagnostics are `roof_ends_word_unknown` and `roof_ends_no_end`; h5 and h6 refuse both words because their ends are stepped. The doc carries `roof_ends` (word and abut sides), and each range row carries `cover_ends`.
- Check: `checks.roof_end_faults` (in roof_faults) refuses:
  - a gable end with a hip field reaching past it;
  - a hip or half end on a flush abut side;
  - a hip end with no hip field, or with a gable;
  - a half end without its gable.
- Tests: RoofEnds in `tests/test_lab_town.py` (4 headings, flush sides, five mutations, a removed or lifted hip plate). The thickness, eave, apex and flush tests now measure the hull. Facts row `lab.house_roof_ends`.
- Sweep: 172 roofed builds (every plan and town fixture, as gable, hip and half, at headings 0 and 90) give no roof_faults, with 168 hip or half ends drawn.
- Open, in order:
  1. Far model: `far.py` still builds its roof from the old box and prism fields. It needs one hull per field, with `_field_top`, `_near_roof_top`, `_spans` and `_footprint` reading the hull. The far checks hold today only because no town house draws a hip yet.
  2. `vary` drawing the ends and mono-pitch, from its own rng stream (`f"{key}:{seed}:roof"`), keeping what builds; thatch does not build as mono.
  3. Ridge sag of at most 1° on old houses: the hull is the lower envelope of planes, so a sag needs a ridge split into two planes per side.
  4. A soffit under the part 2b gable step, placed at its cause in `RoofBuilder.stepped`, with a check.
- Not seen by eye: no capture taken. Scratch elevations (bree-roofs3-a.png and bree-roofs3-b.png in storage tmp, drawn from the build doc) show h1, h13, thatched and h4 as gable, hip and half. The hips close to a point, half-hips show their gable below the knee, and h4 keeps a gable on its flush side.

### Slice 20 — the Bree body, part 2d: far roofs, drawn ends, soffit (2026-12-18, branch feat/lab-bree-roofs-1218; tools only; WIP)

- Far model: `far.py` stands one `far_roof` hull per roof field, built by `roof.field_solid` under the field's own `top_plane`. Each field row now carries its `plane`, and `_near_roof_top`, `_spans` and `_footprint` read the hulls. `far_faults` refuses a field with no far roof over it. Tests are in `tests/test_lab_far.py`.
- Drawn ends and mono: `vary` uses its own stream (`f"{key}:{seed}:roof"`). `_form` turns a plain gable house mono with share `MONO_SHARE` (0.15), with the high side from `plan.HIGH_SIDES` for the ridge axis. `_ends` draws gable, half or hip by `END_WEIGHTS` (2, 1, 1). Each draw is kept only if it builds.
- The room's words win: a stated form, high side or end is never redrawn. A stated end that does not build is refused (ValueError).
- Thatch: its pitch (50 to 55°) does not overlap the mono range (35 to 45°), so a thatched house never builds as mono and keeps its gable form. Coverings themselves are not drawn.
- Today's town draws hip on h1, mono (west) on h4 and half on h9. h14 now draws mono and so loses its jettied gable. Tests in RoofEnds: draws build over 16 seeds, words win, thatch never mono.
- Soffit: each gable step gets a `soffit` plank board (`parts.SOFFIT_BOARD` = 0.05) under its top, across the whole step. `checks.gable_step_faults` refuses a step whose underside no soffit closes, by sampling the step. The test covers removed, halved and dropped soffits.
- Pale triangles in bree-roofs3-a.png: an artefact of the scratch drawer's painter's sort by centroid depth, not a gap in the model. The z-buffer drawings (bree-roofs4-*.png) show none. Likewise, part 2b's "see up between the joists": the gable band's plaster bottom (1 deep) already closed the step (0.5 or less); the soffit now states it.
- Facts rows: `lab.house_gable_jetty` and `lab.house_roof_ends` updated.
- Left: the ridge sag (up to 1° on old houses). A sag dips mid-ridge, so each roof side is the upper envelope of two planes, which is not one convex column under a lower envelope. It needs per-half field hulls, each under only its own plane, plus a split, tilted ridge, ridge_faults and the seat and form checks taught the two halves, and an "old" word on the fixture to gate it.
- Not seen by eye: no capture taken. The scratch z-buffer drawings in storage tmp are bree-roofs4-row-front/side, h1, h4, h5 (plus h5-under) and h9 (plus h9-side-back). The h4 mono high wall is a blank plaster face with no framing or openings, left for a fixture or wall pass.

### Slice 20 — the Bree body, part 2e: offers, not retries (2026-12-18, branch feat/lab-bree-roofs-1218; tools only; WIP)

- Done (item 1 of 2): `vary` no longer keeps a draw only if it builds. Each word is drawn once from the offers that fit, and `plan.build` diagnostics remain as one guard (ValueError). The offer filter is `plan.roof_fit`, which runs the word checks, a scratch `roof_layout` build and `reach_out` (an upper bound on `checks.reach_past`, through the new `checks.reach_of` and `parts.proud_of`). Wall fit is `plan.wall_wrong`.
- Loops replaced (8):
  - `_ends`, `_form` (mono), `_gable`, `_jetty` and `_ridge` became `end_offers`, `mono_offers`, `gable_offers`, `jetty_offers` and `ridge_offers`.
  - The look eave, `_shifts` and `_chimney` became `eave_room`, `shift_room` and `chimney_room`.
  - The ridge is drawn before the form. A stated gable jetty forces a jettied storey.
  - Named shifts and chimney moves are checked directly and refused when wrong.
- Cause found on the way: gable-step joists ignored the doors below (shut=[]), so a drawn step over a door reached over its clear approach (h2, jetty_faults). `plan._shut(b, side, storey)` now gives storey jetties and gable steps one rule.
- Tests: VaryOffers in `tests/test_lab_town.py` checks:
  - offers equal what builds;
  - each draw is an offer;
  - mutations: no roof rules, no reach rule, no wall rules, `_shut` removed.
  JettiedGables, Climbs, flat and hypostyle now choose fixtures by rule, not by today's draws. Facts rows updated: `lab.house_jetty`, `lab.house_gable_jetty`, `lab.house_ridge` and `lab.house_roof_ends`.
- Open (item 2): ridge sag of up to 1° on old houses, not started. The design is:
  - an `old` word on the fixture, drawn by vary on its own stream and fixed by the words;
  - each roof side split at mid-ridge into two field halves, each a hull under only its own plane;
  - a split, tilted ridge;
  - `ridge_faults` and the seat and form checks taught the halves;
  - `far.py` reading the same half fields, so the far model follows from one source.
- Not seen by eye: no capture taken. Scratch elevations in storage tmp: bree-roofs5-lane-row, narrow-row, h2-front and h2-side. There is no old-house close-up yet because sag is not built.

### Slice 20 — the Bree body, part 2f: offers from the house's own facts (2026-12-18, branch feat/lab-bree-roofs-1218; tools only; review HOLD F1, F2)

- F1: no offer builds anything. Before, the offers were the scratch builds `plan.roof_fit` and `plan.wall_wrong`; both are deleted.
  - `RoofBuilder` now lays its fields, plates, valleys and wrongs at init, and `build(b)` only plates them.
  - The word offers read `plan.roof_wrong`: the word checks, then the laid-out roof's wrongs, then the reach.
  - `vary.column_slack` gives a column's exact shift from the line margins and the family's surround gap to the other apertures.
  - `vary.chimney_fits` reads the roof's covering at the moved chimney, plus the reach.
  - The final build guard in `vary.vary` stays.
- F2: `plan.reach` is the one writer of how far a house reaches past its plot. It counts:
  - jettied walls;
  - roof fields;
  - the chimney cap;
  - porch and detail pieces (`plan.porch_pieces`, `plan.detail_pieces`).

  The offers (`roof_wrong`, `chimney_fits`) and the guard (`doc["jetty"]["reached"]`, `past_reach`) both read it. For stepped houses, `plan_faults` raises `reach_unruled` when `checks.reach_past` disagrees with it. `plan.reach_out` is deleted.
- Sweep: seeds 0-149 over 131 clean town and fixture houses gave 19650 draws, 0 guard hits and 0 other errors, in 279 s. The review's sweep took 780 s for 5586 draws.
- Tests (VaryOffers):
  - the words offered equal the words the guard accepts;
  - a window column builds at the edge of its wall slack and not past it;
  - a chimney's room is what builds, out to the house's size;
  - an eave varies only as far as its roof accepts;
  - a gable step at an edge off the binary grid (16.3) is kept.
- Mutations, each red once and restored:

  | Mutation | Red in |
  |---|---|
  | F1a: no surround gap | the window-slack test |
  | F1b: roof wrongs ignored | the vary guard (h3 `roof_ends_no_end`) |
  | F1c: no covering check | the chimney test |
  | F2: reach without roof fields | the vary guard |
  | F3: reach over the free back | StreetAllowance |
  | F6: unclipped far field | test_lab_far, 125 failures |
  | F7: every family wears every roof | the family roofs test |
  | stepped comparing a float | the 16.3 test |
- Timings, before and after:

  | Module | Before | After |
  |---|---|---|
  | test_lab_plots | 63 s | 29 s |
  | test_lab_town | 161 s | 135 s |
- Open: `column_slack` does not model a door's clear approach. Only a door moved 4.7 m (h2, h6) blocks it, well past `SHIFT_SWING` 1.5. Today the swing and the guard cover it; a door near furniture inside the swing would reach the guard.

### Slice 19 — material trial: tiling, relief, marks by rule (2026-12-17, branch feat/lab-materials-1217; tools only)

User, verbatim (2026-12-17): "How do you plan to fill the houses with actual textures etc - do we need a bit of texturing and blender work? Or generate the models?" and "If we just use tiling - will they look real? Surface? Some small special marks? bumps etc?"
- The lab's C key and `house_lab_view --look=` cycle `debug`, `clean`, `a`, `b`, `c` on the same houses, so each layer can be judged on its own:
  - `a`: plain tiling. Each kit material (`tools/house_lab/materials.json`) names a CC0 ambientCG layer, its size in metres, a tint and roughness; the shader `house_plain` samples it in the mesh's UV.
  - `b`: `a` plus the layer's normal and roughness maps, world triplanar mapping (no seams at wall joints, the same scale on every piece), a slow macro variation and a per-house tint and age (instance uniforms `house_shade`, `house_age`, from the house key and seed). Shader `house_relief`.
  - `c`: `b` plus marks placed by rule from the house plan (`house_lab_looks.gd:marks`): streaks under sills and eaves, a damp band at the foot, moss on north faces and footings, soot over a chimney, wear on corner posts and door jambs, shade in inside corners and under eaves, a crack over a lintel on an old house, one damp patch. Each mark is a Decal (Forward+, Mobile) with a procedural mask; on Compatibility it is an alpha quad on the wall (shader `house_mark`), a change from the brief's vertex colours because the lab walls are shared kit meshes.
- The texture pack: `assets/house_materials/house_albedo_height.webp` (albedo with height in alpha) and `house_normal_rough.webp` (normal and roughness), 12 layers of 1024 px as texture arrays, made by `assets/house_materials/pack_house_materials.py` from the ambientCG downloads (sources, licence and fetch dates in `materials.json`). The pack is not in git; it is the store pack `house_materials`. Without it the looks fall back to the clean colours with one warning.
- Fact row `lab.house_surface` (owner `house_lab_looks.gd:marks`). Rule tests: `tests/test_lab_materials.py` (every kit material has a look, every layer a CC0 source and date, every mark a known kind and strength) and `tests/house_lab_looks_smoke.gd` (every lab town house in look `c`: every mesh has a material, every mark names its rule and has a size, every rule is used somewhere).
- Not done: no parallax; Compatibility not run; the marks' colours and strengths are first guesses.
- Not seen by eye: package bake1217zk held the machine for the whole session, so no capture and no measurement was taken. The next worker runs, one at a time with no package running, for each look in `a b c` (and `clean` for reference), into the storage scratch folder `material-trial`:
  - `tools/godot_slot.sh tools/headless_gpu_run.sh --out=<storage>/material-trial --method=forward_plus --gpu=auto --done='^done house_lab_view' -- --script res://tools/house_lab_view.gd -- --town=auto --views=h7-street,h7-corner,h7-back --look=LOOK --measure`
  - the same with `--views=colonnade-hall-inside,colonnade-hall-inside2,colonnade-hall-overhead --roof=off`.
  - `--measure` prints `MEASURE look= draw_calls= cpu_ms= gpu_ms=` for the first view.
- 2026-12-18 state: main merged in (24a7a581f8); the store pack `house_materials` pushed (store 63e22550) and recorded in `data/store.json`. The captures move to the edit machine (the user, 2026-12-18): `tools/store.sh pull`, `tools/worktree_setup.sh`, then the eight runs above one at a time, the user's look, a fresh review, PLEASE LAND.

## House Kit landed

3695962465 includes the combined House Kit through 12e1e5c7a3, stable on its piers, and user-approved Tharbad east landing. House checks 26 Godot, 44 Python, Forward+ street probe 50/50. Separate lab-material and mural handovers remain on the waiting board. Verification images under <storage>/kit-win2200-{narrow,joint,return}.

## Bree hillside homes, 2026-12-21

Local ac65f17ae2 gives Tidy 117659, Secluded 117696 and Cosy 117697 chimney placement and varied turf while keeping the playable door. See storage/kit-smial-gate-shots/tidy.png, secluded.png and cosy.png on Arch. The mound and entrance still need better integration. Prototype only.

## Bree-hill correction, 2026-12-21

User: “It's not much of a hill for the hobbit house. Actually, I bet the idea was that they live in the bree-hill, not some small bump.” Room 117672 describes a northern hillside with the entrance exposed. Rooms 117696 and 117697 explicitly place both homes inside Bree-hill. Connect matching plots geometrically and keep independent door and cutaway ownership. Tidy is a separate portal in a different location.

## Study and coverage checkpoint, 2026-12-21

The user directed that study results connect facts across rooms and scales. ADR 0449 governs all settlements. Read the three-town comparison at readings/settlement-dependencies-2026-12-21.md in indemma-knowledge (3c1fd4e). ADR 0448 requires a track check after each verdict. Documentation branch docs/settlement-track-check-1221 at d1c390b720 is separate from the gameplay prototype, pending clearance.

## Note 2026-12-22

The user, 2026-12-22, on the Pony's new framing (goal-4/round-2/bree-pony.png): "Fucking loving it. May be the colour though? And the PPI had this famous prancing pony sign hanging at the door." Frame accepted. Colour by the words of 117079 (planks in a pale blue shade); a hanging sign with the rearing pony at the south door, and on the street-lamp of 117078 as its words say.

## Note 2026-12-22

The user, 2026-12-22, on the Pony's colour: "I mean, wasnt PPI white too?" Outside white between dark timbers; the pale blue planks of 117079's words are its inside walls. Supersedes the colour in the note before.

## Note 2026-12-22

22 Dec, the user: Tharbad north gate 'Yes, tower'; broken roofs 'YES, looked great'; after Fornost finish both Grey Havens (terrain and layout too). Claude's on his say: park house one room wide (smaller if needed), Havens carving waves; court green from Tripo pictures.

## Note 2026-12-22

22 Dec late, the user on Rivendell's court green: 'i prefer mid green' (storage rivendell-pics/court-green/B-medium.png).

## Note 2026-12-23

Broken roofs, decided by the user. 22 December, on the sketch of holed and torn roofs: "YES, looked great". 23 December, asked whether broken roofs should also leave fallen timber on the floor inside, told that it is an exception to placing objects from the room readings only: "Yes, add timber". The exception holds for the timber heap under a broken roof (`roof_timbers`) alone. Branch `feat/broken-roofs-1222`, in review; not baked.

## Old lab branch feat/lab-materials-1217 (280094c2c9), checked 2026-12-23

Obsolete except one item: main already holds the material table (data/house_kit/materials.json), shaders (src/runtime/houses/shaders), the house_materials pack entry in packs.json and newer lab code; its static-var removal is superseded by main's caches. The one missing piece, eave marks under hull roof fields (f73a4d32b1), is ported as fix/lab-hull-eaves-1223 @ becb2a66c2. The old branch needs no landing.

## Note 2026-12-23

2026-12-23: the track check and settlement study text (ADR 0448, 0449) is handed to the coordinator as docs/settlement-track-check-1221 @ 0cc01f482b, text only. Main merged in, two conflicts resolved, brought in line with ADR 0521. Review: HOLD at 6c8fc89686, LAND at 0cc01f482b, by a fresh indemma-reviewer agent (ae284a9e267a9feaa). This ticket stays open: the branch is not its kit work.

## Package B on the bake package, 2026-12-23

merge/house-b-on-bake2-1223 @ 19d19a7c0c8ad348d2d047be2c1c3af8f65ee298: pkg/house-b-1222 @ 98ed670111 merged onto prep/bake2-1222 @ 0c5c8ab2d8. 210 Python modules run; the merge's own two reds are mended. Still red: test_bree_crowns (waits for the found refresh) and test_kit_folders_forbid (main's own, PERF.205). Fresh review of the resolutions: LAND. Godot smokes and the found dry run: job houseb-smokes on the test machine, logs <storage>/mapedit-batch/1221/houseb/smokes; result not in at this note. Paused by the user's word; nothing else started.

## Package B on the bake package, 2026-12-23

Smokes ended 00:40: 11 of 12 green; room_windows_smoke red on the same 646 sides as House kit's own run, waits for the bake. Found dry run exit 0, 12 of 12 explained. PLEASE LAND sent for 19d19a7c0c. No landing gate run on this tip.

## Note 2026-12-23

23 Dec, the user on Fornost: garrison's south rooms are the city wall with battlements, north rooms a building; city wall pretty much straight; palisade gate look C, old stone footings ('Ok, C'). Words and plan: storage fornost-user-1223.md, fornost-wall-plan.png.

## City walls straight: Havens now, Bree's look as drafts

The user, 2026-12-23: "Have you actually straightened city walls? Fornost, bree? GH also fits well"; "Bree city walls may be improved in visuals btw". Fornost is straight on its branch. Harlond gets one south and one east line with one step at 1642, Forlond one north line at y -74.5 with the gate in front (1751, 1750, 1757 name the wall on their north side). Bree: hedge and dike still bend with the rooms; three drafts of the look first, then the line.

## Bree's hedge stays irregular

The user, 2026-12-23: "Ok, bree does NOT have to be fully straight - keep it more irregular." The line of hedge and dike stays; only the look is improved (three drafts ordered).

## Bree's outer line: hedge look A; what the rooms say

The user, 2026-12-23: "Start with A on the hedge, i guess" (A = living hedge, dense clipped thorn on a turf bank). Rooms: hedge and dike all round (117067, 117068, 117096, 117630, 117986), a tall thick stone wall at the east gate (120214, 120219, 117087, 117648), a timber wall at the west gate that runs into the hedge (117094, 117095).

## Bree: hedge A and walls at the gates

The user, 2026-12-23: "2 yes!" (hedge A, about 5 m high, open gap at the bridge 117068) and "3 Yes" (stone wall at the east gate, timber wall at the west gate, hedge everywhere else). Line stays irregular.

## Rivendell: legend homes follow their lane (the user, 24 Dec)

The user: "I would fully ignore OWN tests of legendhomes. At leads not for the stage of main planing. They are written by players in a free way. We should align ourselfs what each lane is and follow our style". In planning the public rooms decide what a lane is; all its homes take that one style.

## Moria stairs noted, 2026-12-24

The user's idea of huge dwarven stairs and ramps in Moria, with rooms on them, is FEAT.755. Stage 3; study first, nothing started.

## Moria stairs noted, 2026-12-24

The user's idea of huge dwarven stairs and ramps in Moria, with rooms on them, is FEAT.755. Stage 3; study first, nothing started.

## Outer homes: three samples judged, 2026-12-24

Three outer homes were built from the house kit and photographed beside the bought models: a barn (11404), a hut and a cottage (1152). Judged by the House kit session, not yet by the user: the bought models look better (thatch, detail, size); our hut shows a blind wall and stands too large, our cottage is a plain thatch slab, only the barn is fair. The bought models stay for now; the three sample rows are not handed over. Branch feat/outer-homes-1224 @ 5399b94e18 is kept, not for landing: the rule that builds a kit house from the way's own door works, 30 tests pass. To come back to this: smaller bodies, better thatch, windows on the front, a door sized per house in the bake (today every way gets 2.95 x 3.5 m). Census of 473 outer homes by type: storage/topics/feat-633/review-43/claude-1221/outer-homes-1224.md, pictures beside it.

## Rivendell plan: go, 2026-12-24

The user on the second plan (one river, short vineyard lane, pictures rivendell-plan-0 to 9), asked whether the small house 123230/123231 may be half as deep: > Override if needed. I only placed stuff as 3d exits suggested. Your imges suggest a much better view. though, i do not quite understand it yet. Please, go on So: the house may be half as deep, placements in Rivendell that only followed the exits may be changed, building starts by the sets of moves in rivendell-plan-1224.md. The user does not fully understand the plan yet: a simple 3D view is made, and pictures from the game are shown before landing.

## Outer homes: go on, 2026-12-24

The user, after hearing that our three samples look worse than the bought models and that the track was parked: > Houses outside - go on1 So the track runs again. Goal: homes in the land that look better than the models standing there now; the bought models stay until ours win side by side.

## All houses, forts and villages outside: go, 2026-12-24

The user: > If you have everything ready, go on and reshape all houses, forts, villages out there. Just watch out, if you find something new, new culture or old numenorean forts etc. Note them down, may be still replace with new stuff just to get rid of the old, buggy wall kit. But return to them later Read as: (1) every house, fort and village outside the towns is to be reshaped, batch by batch, without asking for each; (2) whatever still stands on the old wall kit goes over to new parts even when its own style is missing, as a stand-in; (3) each place with a culture or form we have no style for (old Numenorean forts and the like) goes on a list to come back to; (4) good bought models are only replaced where ours is better. This also settles the open question where the uncovered towns and villages belong: they are part of this work.

## Rivendell's green (the user, 24 Dec)

The user: "Rivendell uses more green in its palette, isnt it?" Checked: buildings white stone, pale wood, white tile (ADR 0174); the green of the room texts is planting (105227 walls climbed by clematis, roses and white-blooming ivy; 105225, 18143, 105229, 104152). The user chose the middle green on 22 Dec (rivendell-pics/court-green/B-medium.png). The twelve parts of assets/house_parts/rivendell_green (climbers for piers, walls and through openings, hanging green, beds) are made but NOTHING places them. Next step after the elven look branch and the town plan are reviewed: a rule that places them (piers, arcades, balconies, garden walls, hedges on the bridge 105229), more where the texts say so, pictures against B-medium.

## Rivendell's palette: the user's two reference pictures (24 Dec)

After "Rivendell uses more green in its palette, isnt it?" the user sent two film pictures (keep/reference/rivendell-look/, inspiration only: no model, measured outline or texture is copied, nothing of them goes into the repo). They show: steep roofs of grey-green weathered shingle, not white; carved railings, newels, ridge crests and finials in dark green patina; cream stone and pale wood under them; open gables with arcades and fine tracery; a domed open pavilion of tracery; houses on rock ledges with much planting and a waterfall; at night warm light from inside and small lamps in blue-green haze. This would revise ADR 0174 (white tile roofs in Rivendell): sample first (white tile / grey-green / stronger green), then the user decides.

## Elven paving on 93 streets (FIX.1569, 24 Dec)

Told Bugfixing yes: 85 elven rooms (59 Grey Havens, 15 Rivendell) take elven paving, 7 in the Blue Mountains dwarven, 1 Valinor; look at a Havens street after the bake that carries FIX.1569.

## Decided: Rivendell in the style of the user's pictures (24 Dec)

The user, 24 Dec, on the two pictures of keep/reference/rivendell-look/: "Go for the style on the pictures, sewrch for some more yourself. Get some lore, tolkien writings etc". It replaces the white tile roofs of ADR 0174 for Rivendell: grey-green weathered shingle, dark green patina on rails, crests and finials. An ADR goes with the branch that switches it on. Lore and pictures: mume3d-knowledge/readings/rivendell-look-2026-12-24/.

## Farms and barns approved, 2026-12-24

The user, on the side-by-sides of barn 2389 and farmhouse 11009 (feat/outer-homes-1224 @ f7e54ad6c2): "Great barnhouses and farm houses, they look amazing." The look stays as it is and is the standard for the other farms and barns of Men in the open land.

## Looks chosen by the user, 25 Dec

Beorn's hall: look A, board roof (asked which look, the user: "A"). The Stoor village: the user, shown three looks of Men's houses: "Stoor village is hobbit"; those looks are void, its built rooms are hobbit by the hand's word.

## Graphics, house detail slice only, 2026-12-26

The user asked for Low, Medium and High on both kits and said 'Keep the house colours as they are.' On feat/house-detail-tiers-1225 the first review of a6716ac6ea held the getter guard, null-tolerant test and changed coat. Replaced with startup and live renderer writes, tests of delivered levels and the original paint mix. Eave moss localized. Two independent fresh reviews of e272c03585 by housecheck (GPT-6.3 Astra medium) and housefinal (GPT-6.3 Astra high) returned LAND, naming graphics_settings_smoke. These checks cover only this slice, not the wider House Kit assignment.

## Graphics detail and thatch awaiting bake, 26 Dec

Graphics slice fixed on feat/house-detail-tiers-1225 @ e87673580b, containing feat/thatch-roofs-767-1224. Reviewed against current small ashlar. Landing gate passed all 7 engine checks and 19 Python modules. Handed over by board request 6848af7932a9, package bake pending. This does not close the wider House Kit work.

## House kit integration, 26 Dec

Open. Portal validation on fix/housekit-portals-1226 @ 391a1bf42a passed the landing gate and was accepted for the next package. Farmhouse windows @ a43ddff3ec, Beorn yard and interior @ fd51129679, villages @ 82d28c4b59 and six fort exteriors @ 30eec6afa2 are together on integration/housekit-1226 @ 5a38c63016. Joint fixes and detail tiers merged locally and reviewed through b5ca5d5159. Fort imports, combined gate and bake pending. Last Bridge exterior already on main, scale still needs a useful street view. Rohan earth forts outside this batch.

## Fort and temple coverage, 26 Dec

User asked 'Are all forts done? Last bridge fort? Rohirrim forts? Is evil priest undergone additional review?' No. See storage/topics/feat-633/rohan-1226.md and temple-coverage-1226.md. Last Bridge 22-room exterior is on main, scale unverified. Rohan lacks both island fort exteriors and parapets, brick watchtower has generic plan. Temple code check found model-owned exterior iron door at 103154 east but generic timber on the 103155 west interior face. Trace the shared material selection before fixing, verify both sides, approach slope and interior visually. Only south approach and roofs have recent views.

## 26 Dec, combined House kit gate held

Open. Pushed integration/housekit-1226 @ 1c1fb2d1d81f2f40c9e3a6345de74e65f7ebbb35, reviewed with five additional fort/camp placements. Gate FAILED in 838 s, 84 Python modules passed, 44/47 Godot passed. Logs storage/topics/feat-633/review-43/claude-1221/house-kit-1226/landing-checked.log. Investigate existing baked models for Mathom-house, Cupboard and Mayor’s Office against new hand plans, Rivendell entrances 105226 north and 8020 north (14 m offset), and two extra warm kinds against fresh world. No main baseline for entrances or warm kinds. Gatehouse 7574 mesh retained without placement because MAPEDIT.78 rejects a separate space. Bake maintenance was asked to take only the previously gated standalone portals @ 391a1bf42a and the shader detail setter @ 61ae6e8aa7 with 6/6 test_land_bind passed. No combined landing or bake by this session.

## 26 Dec, House kit fixes merged into the pending package

Package nb1226 f9201d2c38 includes integration/housekit-1226, warm catalogue 468469288e (+2), and fix/housekit-town-sides-1226 bb5e8c0a8d (lawn rule, Tharbad one-way wall, elven roofs and arch seating, measured door leaves and screen and gate openings, hewn stone roof preserving the walls and the FIX.1664 sky decision). 9/9 tests.test_house_drawers_ratchet and 50/50 test_leaf_seat plus test_door_fit.Table pass. Full door ratchet needs step 3 and downstream side output. Await package smoke and landing, no own bake. Details and 576-place coverage in storage/topics/feat-633/housekit-places-1226. Evil Priest interior iron revision 971e21aafb separate. Farmyard 104626 and Grey Havens road shacks under review. Preserve MAPEDIT.633 diagonal stair at 117966 and MAPEDIT.634 farm icon.

## House kit package and next eleven buildings

nb1226 resumed at 7560ef69b3 after both Havens miniature fingerprints were regenerated. Pending fresh package smokes for walls, entrances, ways and materials. Separate feat/housekit-next-places-1226 @ 7c7ed77230 includes two shacks, Basketmaker bedroom with recessed gable and trimmed northwest eave, and eight proposals in three hand specs to apply in a later package. Inventory in storage/topics/feat-633/housekit-places-1226/places.html, 24/218 small buildings on main and 64/218 planned in package. Rohan watchtower and east bank island tracked separately.

## Old wall kit census and town split

User requested all places with old wall kits, split across Arch and laptop, including status of the seven town miniatures. Manifest e82d4f5be21b checked. See storage/topics/feat-633/housekit-places-1226/old-walls/index.html, pieces.csv and towns.csv. Wallkits alone 11,188 distinct keys across 5,281 rooms. With look 13,281 across 5,750. Laptop accepted Tharbad, Fornost, Bree (1530880a088c). Arch 92b22be1788b queued Lorien, Havens, Rivendell, local Sol completed initial reviews in elven-batches.md. Ingrove 44 of 49 touch plot rooms. 07b7b7806a public arch test lifecycle merged into nb1226, pending package verification.

## Seven towns and miniatures, integration under review

Player should see all seven towns at both scales, with doors and upper walls intact. integration/seven-towns-1226 @ 84d3eab809 pushed. All eight miniatures present, three new ones for the next bake. Hold for Ingrove upper visibility from the adjacent Fornost bedroom, model registration, remaining Bree and Fornost interiors, and matching baked checks. See storage/topics/feat-633/housekit-places-1226/old-walls/seven-town-status.md. nb1226 stays with Bake maintenance. Show five matched Rivendell views on landing.

## Seven settlements and both Havens, Dec 26

nb1226 landed b067bc51a2. Exact matched capture deferred until release publication per f68e2316bcc4. Follow-up integration/seven-towns-1226 includes Bree, Fornost, Tharbad, both Havens, Lórien, Rivendell and Ingrove full models and miniatures. 776/777 passed on e15294b6ea with the prior world still drawing four Stoor houses the old way. New plans checked but still need next bake. Bruinen stone mass and 12 carved statues, new civic interiors, Fornost gateway, Lórien tree and thrones, Tharbad dry landing, new Havens boats. Verification and review continue.

## Rivendell first · 27 December 2026

The user in chat on 27 December 2026

> I was not convinced with some moves and placement. I think my main concern was - it was not clear, what is the main house, what is above courtyard, which lanes lead where.
>
> Also not satisfied with south valley, lack of terrain north, lack of actually some better terrain around in general.
> This is a very green place, isn't it?
>
> So, continue, please. and focus on finishing the cities. Finishing properly, with proper terrain, proper research and layout. proper inner and outer walls design.
> Bree looks nice, rivendell looks like still semi-broken old kit
>
> Many, many people will use rivendell as their first glance.
> So really try to polish it

### Topic acceptance

Prioritise the walk through Rivendell over further card work. Keep the approved Bree standard for the other six towns and use their own materials, routes and landscape. No town is finished on a miniature or an asset count.

- From the moors and the full-size descent see a sheltered green bowl, the Bruinen crossing and one dominant house on the north bank. The outside worker owns FEAT.733. Compare inside on MAPEDIT.1566–1568. Preserve distant sightlines through oak and beech, pines and stepped vines.
- From the crossing see the fork and the painted arch with its silver plaque to the east. Take the other trails into woods. Check FIX.1995 on both banks.
- At 8037 take east into the covered court and open fountain square, then return and go up at the same entrance to 8050. Read the upper house as one connected gallery. Follow the portraits east to the guilds. Check views back down and over the river. Keep the fountain open. Verify the actual stacked plan against MAPEDIT.1571 before changing positions.
- Walk both ways through 114373, the northern path and the garden approach. Compare FIX.1990–1992 and MAPEDIT.1569–1570. Check the outside and inside of each opening for missing panels, old fallback surfaces, floating upper rooms, obscured doors and overlap. Preserve walkable lanes. Use the same camera and light before and after the bake. Record the build and each remaining gap.

## 27 December · first visit inside Rivendell

integration/rivendell-finish-1227 @ d00182e856 based on 6ac39195ab. FIX.1990 shared arrivals and crossing anchors, FIX.1995 pale Bruinen arch, MAPEDIT.1567 slopes and four wooded paths, FIX.1992 northern entrance regression for prior fix. Reviewed twice. Evidence and inside.views in storage/topics/feat-633/rivendell-finish-1227. Keep five-room descent trial 7008612469 separate until checked. FIX.1991 traced to the automatic study exterior above the pine path. Knowledge readings/seven-towns-2026-12-27/rivendell/house.html shows the levels. After new bake inspect river, both approaches and north doorway, walk courtyard, vineyard and Moria from both directions. No city signed off by component tests.

## Note 2026-12-27

The eight pictures extracted from the Beorn farm models were never committed, so a fresh checkout could not load the models and warm_kinds_smoke was red on main afe17b05de. fix/beorn-pictures-1227 @ c4cdcb76d362684a2a9eb9ce4171395d05ec547a adds them (review LAND, landing gate passed, handed over 2026-12-27). integration/seven-towns-1226 holds other barn, byre and shed pictures for its repainted models: on its merge take the GLB and its PNG from the same side.

## Note 2026-12-27

After nb3 lands assign Bree rework separately. 15925aff7b withdrew 117080,117641–117646,117657. Preserve T11 one wall per side at 117641/120219,117080/117615,117643/117657. No restoration of old spec. Rivendell first.

## Every building outside the towns, 27 Dec

The user, 27 Dec 2026, in the laptop House kit session: "Every building out there that uses standard city walls kit should be examined and adjusted. Leave elven, orcish, trolls etc places out. Probably leave out the rohirrim and may be dunlending places out (though, we have huts for them). And dwarven places probably too ... THis actually leaves us with just men, numenor, normal villages, and possibly hobbit places, right?" And on Codex's eleven open branches: "Let codex finish them later". Count on the r050e build: 248 places, 893 rooms outside the seven towns, without 22 places on Codex's branches. Batch 1 (101 places, 275 rooms) read; branch feat/small-places-walls-1228.

## Note 2026-12-28

User authorisation 2026-12-28 for the seven Tripo town paintings only: “Yes, I have the rights and approve all seven for the public game”. Keep the seven in the zones pack, mark these seven approved. Room views remain separate, unchanged rights.

## House walls outside the towns handed over, 28 Dec

feat/small-places-walls-1228 @ 210b1f979952021c0260ccc0a9d52684b2f68d3d, landing asked on the board (3f9841b50e90) for a later shared bake, not 28 Dec 13:00. 279 rooms with new walls and five earth cellars; gate passed on the rented machine; three reviews, must-fix points done. No layout laid and no picture taken yet: look at 116944, 116945, 5995, 9190, 115112, 117253, 12032 after the bake. Open after it: rooms wanting new wall parts (new-parts-3.json), castle rooms cut in rock (rock-rooms.json), Weathertop, the Fornost tower 113505-113520, old outsides and roofs. Lists in storage/topics/feat-633/small-rest-1227/.

## New outsides for small places, 28 Dec

feat/small-places-outsides-1228 @ e3dd3d952f560ab3993f18c96135cb4353cb6485, landing asked on the board for a later shared bake: eight lone places from the house kit and the full door height for house fronts in a fenced yard (29 ways, 27 places). Waiting for that bake: 11289, 11935, 9174, 113693, 110814 (rows ready in BUILD-OUTSIDES-REPORT.md part 3; 11289 is told as a red barn, the kit paints it brown). Still open: 117459/117467, a house front that stays low because both faces stand in a yard course; two doorways per outer home; missing pieces: windmill, watermill, burnt timber ruin, shed open on one side, hobbit surface house with a round door. Lists: storage/topics/feat-633/small-rest-1227/outsides-1.json, outsides-2.json, OUTSIDES-DECISIONS.md.

## Hobbit cottages parked, 28 Dec

feat/small-places-hobbit-1228 @ 70424c926d passed the gate but is not handed over: bake check standing_house_faults refuses hobbit plans fitted to a room, and the seven would be copies of one model. Details: storage/topics/feat-633/small-rest-1227/REVIEW-OUTSIDES-2.md. The walls branch waits (hold 4cca98e1ac4c) until ten stored outer homes are rebuilt for its smaller doorways.

## Walls branch needs its houses, 28 Dec

feat/small-places-walls-1228 must not land alone: its smaller doorways need 35 new plot designs, one plain design and ten rebuilt outer homes; without them the bake stops. All of it is being built on feat/small-places-walls-homes-1228, which replaces it. Report: storage/topics/feat-633/small-rest-1227/BUILD-OUTSIDES-REPORT.md parts 6 and 7.

## Note 2026-12-28

Place button, room/portal menu, seven user-approved Tripo paintings and lore handed to coordinator d7bffafdb3ed on integration/place-pack-1228 @ 3e7b7a22e5. Local landing gate passed, 7/7 plus 29 Python modules.

## Walls and outsides handed over, 28 Dec

PLEASE LAND feat/small-places-walls-homes-1228 @ a7b452a106 for the 13:00 bake; replaces small-places-walls-1228 and small-places-outsides-1228. 273 rooms with new walls, 15 more left to main's own timber or logs. Gate and fresh review passed. Later: 113693 has seven panes but its words name one window; 57 old plot designs unused after the bake (list in BUILD-OUTSIDES-REPORT.md part 7); rows for 11289, 11935, 9174, 110814.

## Handover, 28 Dec

House Kit (laptop) hands over: storage/topics/feat-633/HANDOVER-HOUSE-KIT-1228.md lists every open branch with SHA, gate, review and the steps left.

## Note 2026-12-28

28 Dec: feat/watchtowers3-1228 @ d6a4f6f5c4 handed to Bake for the next bake; gate passed, reviewed. Look at 112849, 18525, 7642 afterwards.

## Note 2026-12-28

28 Dec: feat/rohan-forts-inside-1228 @ d7144eed83 and feat/small-places-hobbit3-1228 @ 3311ef957a handed to Bake; entrance_models_smoke must be green on the baked world.
