---
id: "FEAT.755"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
closed: "2026-12-31"
superseded_by: "FEAT.889"
---

# FEAT.755 — Moria: huge dwarven stairs and ramps that carry exits and rooms (study first)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## The user's idea, 2026-12-24 (a note only, nothing started)

The user, in the House kit session, with a picture of the stairs of Khazad-dum (narrow broken flights on tall free piers over a chasm): > Idea for moria: I liked the ramp by bugfix session. We need those a lot in moria, but dwarven. And we likely need quite some stairs going up and down. Possibly connecting up/down or even just plain NWES exits. So we may connect some of this connections using such stair. Or even plce rooms all over such huge constructions - on the platforms, on the stair itself, etc etc. This will require a long and careful study, just note it down What it holds: - The side ramp of the bridge at room 5110 (Weathertop, FIX.1325, fix/1325-ramp-of-the-bridge-1224 @ 35e54070dd) is the liked example; Moria needs many, in a dwarven style. - Many stairs up and down, for up/down exits and possibly for plain north, east, south and west exits. - Rooms may stand on the construction itself: on its platforms, on the flight. - A long and careful study comes first. No build, no worker and no map edit before the user has seen its result. Pictures (arch, keep/): reference/moria-stairs/user-idea-1224.png and the three r5110 pictures beside it. Belongs to stage 3 of the FEAT.633 roadmap (Blue Mountains, dwarven kit, dwarf places, Moria).

## Belongs together with FEAT.760, 2026-12-24

FEAT.760 lists the bridges with a side way that should look like the one at 5110. Moria's bridges use flat decks while the ramp is carved from the arched model; worst are 37417 (parapets across the arms) and 37565 (causeway buried in a cave shell). Do them with the dwarven stair study, not one by one.

## The broken stair, 24 December 2026

The user, with a picture of a painted model of the broken stair of Khazad-dum (keep/reference/moria-stairs/user-broken-stair-1224.webp, private, for the idea only, nothing copied): "This moria stair - do we know where it might be? Can we also have it?" Where, by the room texts: the great central stair round the pillar in Durin's Chimney. Best match 37489 Precarious Stair, down from the bridge 37452: "This small remnant of the great central stair quickly comes to an end. The dizzying abyss below is no longer accessible by this route" (a dead end, only way up). Second 37813 Remnant of Central Stair, a real way between the bridges 37771 (up) and 37521 (down; "truncated remains of a mighty stone bridge", a makeshift plank bridge): "desperately clinging to the masonry and refusing to break free". 37217 sees the rest: "only shattered ruins remain". 37567 has a stair that is now "an uneven pile of broken rock". Durin's Bridge itself is 34275. The user's rule on archways holds until they say otherwise for Moria: supports as piers, no open arches.

## Sample at 37489

The user, 2026-12-24, asked whether to build the Precarious Stair (37489) as a single sample: "If you can, lets try". Started on feat/moria-broken-stair-1224: own design in dwarven stone, broken edges, solid piers, no arch; nothing placed in the world before the user has seen it. The long study of Moria's big stairs stays as noted.

## Sample 2026-12-24

Precarious Stair 37489: sample model on feat/moria-broken-stair-1224 @ 1b7f9a319e, nothing placed. Notes storage/topics/feat-633/review-43/claude-1221/moria-stair-1224.md, sheet moria-stair-1224/sheet-today-sample.png. Trial branch tmp/moria-stair-shots-1224 never lands. Waits for the user's look.

## The user's answer, 24 December: build the broken stair

Asked whether to build the broken stair 37489 into the game: > yes, thought very curious, how it will work in the game with fights and patrols of mobs :)

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked. Branch feat/moria-broken-stair-1224 @ 923f625ec2 holds the model script (tools/blender/dwarven_broken_stair.py; near 10,438, middle 3,182, far 1,070 triangles); trial branch tmp/moria-stair-shots-1224 (never to land). Models and sheet are in the knowledge repo (readings/moria-hall-or-cavern-2026-12-24/plan/). User approved building 37489: "yes, thought very curious, how it will work in the game with fights and patrols of mobs :)". The user saw the sample and found it very good. Nothing is placed in the world. What placing it needs: (1) the three .glb into assets/house_parts/dwarven/ with a piece entry (way block, kind stairs, hand_only), levels, provenance, stand-in row; (2) hand rows for 37489: way_models up = the piece, way record follows the longer curved run (7.0, not 4.15), boundaries none on open sides, no pots and crates; (3) code: a ChimneyLevels row for storey 3 with extra void cells so shaft, tower and dark are drawn, and the room's own floor plate not drawn (the landing is the floor; find a rule, no special case); (4) spots only on the landing (about 2.9 x 2.2), none on broken treads; (5) bake: layout, side pieces, room props, ground of space:moria, with a landing package; (6) tests: chimney_shaft_smoke (storey 3 list changes), room_ways smokes, arrival spots, scripts_compile, asset/provenance checks. Weak: from the bridge room 37452 the piece is not seen (a dark box covers it); room light reaches only the landing, upper flight dim; the upper flight is tidy, chain and cramps hardly seen; the top of the stair ends in the air on 37489's storey; the tower and cliff plates beside it look cheap; at eye height the landing hides the drop; frame time, Compatibility renderer and many bodies on the landing not measured; the viewer crashes on quit (cause unproven). The big-stairs study and the Great Stairway sample (34355-34357) come after, stage 5. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Parked, final state 2026-12-24

Newer than the note above: feat/moria-broken-stair-1224 @ a19f243606 (pushed). The stair is no longer a sample only: placed in 37489 with hand rows, a general rule for a room that stands on its own piece (floor, places, walks), the shaft drawn on storey 3, three soft lights, tests/piece_floor_smoke.gd for crowds, fights, patrols and fleeing. NEVER RUN in the game: the one run stopped on a compile fault, cured since. When Moria's turn comes: new worktree from the branch, merge main, moria-stair-run4.sh 4 (in the knowledge repository beside the plan), mend, look at the pictures, gate, review; the bake must cover steps 6e, 7s, 7k. The user on it: 'yes, thought very curious, how it will work in the game with fights and patrols of mobs :)'.

## Design proposal, 28 December 2026

[Moria: layout, chasms, stairs, light and air](../../../plan/moria-design.md) collects the proposals: stairs in its section "Stairs", missing pieces in "Pieces". Not accepted yet; it waits for the user.

## Superseded 2026-12-31 by FEAT.889

Closed, not finished: the user, 2026-12-31, "CLose moria tickets, moria worker is on moria now". Moria's work is with session Moria (FEAT.889). The open points and readings above stay valid as input.
