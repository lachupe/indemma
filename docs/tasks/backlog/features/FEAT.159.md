---
id: "FEAT.159"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/height-field"
legacy_id: "FEAT.159"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.159 — One-way slides and drops carried by the land: a directed step in the bake, the slope or face drawn, the labels off

## Goal and scope

Type: task. Depends on: FEAT.158 (the one-way kind), and the user's Q1 and Q2 below. Part of FEAT.141 (package 5's
one-way profile, CONCEPT.md R7 and T11); reuses FEAT.74's cut face.

The user, 2026-10-29: "Most stupid is when there is a oneway in the next room and it looks like a plain exit with
some 'no return' written on it ... So may be it would be possible to re-draw such rooms? Like one way slide slope?"

The one-ways study (`indemma-knowledge/proposals/oneways-2026-10-29/README.md` §3.1, §3.2, §4, §5 step 3) proposes this as the first build step of the drawing.

- **Bake**: a one-way side exit A>B whose kind is slide-or-slope, drop-or-ledge or climb-one-side becomes a
  **directed step**: an inequality of the story solve, A at least d over B (slide 3-5, scree 5-8, drop from
  FEAT.74's neighbour table: cliffs 8, ledges and rocks 6, hills 5, slopes 3), with no walk cap the other way.
  `relief_read.limit()` gives such an edge the climb or ledge limit in its direction only, and the walked-face check
  exempts it. A climb up that you can't come down is the mirror case, B over A.
- **Land**: a slide is a slope steeper than a walk, spread over both cells, off the cell line, with scree and slide
  marks. A drop is FEAT.74's `lay_step()` cut face on the shared side, wandering, with a lip on A, a talus foot in
  B, and holds only on the side that climbs.
- **Labels** (after Q2): where an edge's kind is drawn, the floor labels "ONE WAY" and "NO RETURN" and the NO RETURN
  bar go. The minimap stroke, the room panel's "oneway" flag and the exit line's arrowhead stay.
- Never storeys, never a room moved, exit directions unchanged ("exit directions are hard in layouts"; outdoor
  heights by land or hand elevation).

Scope: the 163 side exits whose words or flags say a slide, a drop or a climb on one side (study §5). Of them, 65 are
already drawn more than 2.4 down from A, and 18 are drawn the wrong way up.

## Acceptance

- On a synthetic map, a one-way slide edge bakes A over B by more than the walk limit, and the two-way twin of the
  same edge does not.
- A face over a one-way drop edge is not reported as a walked face in the bake's checks.
- The census of the 163, before and after: drawn dh, faces, and the wrong-way-up count goes to 0.
- The user's look at about 10 (Slippery Passage 2092, Pasture in the Plains 105760, Top of an Escarpment 16527, An
  Ancient Graveyard 11015 among them).

## Validation

Bake rule tests on synthetic inputs; one trial bake; the map tier once on the trial bake (land-changing round).

## Decisions and evidence

Questions for the user (study §5):

- **Q1**: may the land carry a one-way drop or slide that the words or flags name, steeper than a walk (A 3-8 over
  B), where MMapper stores no height? Recommended: yes, for these 163, marked "synthesized" in the bake's report.
  This answers FEAT.141 D3 for one-way edges only.
- **Q2**: where a one-way is drawn as land, water or a chute, may the floor labels "ONE WAY" and "NO RETURN" and the
  bar go? Recommended: yes; keep the minimap stroke, the panel flag and the exit line's arrowhead, and keep the
  violet sign only while Discovery's "Exit signs before learning" is on.

## The user's answers (2026-10-29)

- **Q1 (synthesized one-way drop or slide where the words name one): yes.** "Somewhere this is the intended terrain
  design. In other places though it's some dense bushes that close behind you and you cannot go back or something. But
  most often thats fall indeed." So the kind follows the words: a fall or slide is a land step; closing bushes are
  growth that closes behind (a barrier on the way back), not a step.
- **Q2 (drop the floor labels and the bar): replace them with one small, consistent mark.** "It should be consistent
  ... This is a very important map understanding information. And some of our slopes are already very, very steep. So
  fall needs to be drawn in a very distinct and understandable way. And this is not really possible. The game just
  tells you - this path looked fully normal, but alas, something happened and now there is no way back. ... May be we
  just need a small cyan or pink arrow similar to the arrow down drawn instead of two messages and lines. Something
  smaller and like -|-> And the way back should be more or less clearly not approachable, with may be -x-> But not
  very big." So: the "ONE WAY"/"NO RETURN" floor labels and the bar go everywhere; the leaving side gets a small
  cyan/pink "-|->" arrow mark in the style of the existing down arrow, the blocked way back a small "-x->"; both
  small, the same for every one-way kind, and kept even where the land also draws a step.
- **Addition (the user, 2026-10-29):** "May be drawing some sort of 'path' going down the bank, but the bank visually
  understandably not climbable back? This also could help." So where the land carries a one-way drop or bank (FEAT.159,
  and FEAT.161's low banks), draw a worn path or scree trail leading down it from the leaving side, and make the face
  on the way back read as unclimbable: steeper than the path, a lip or overhang, loose scree or a cut edge. The small
  -|-> / -x-> marks stay.
- **Q3 (silent one-ways: low bank outdoors, rubble step under rock, labels indoors): yes**, "all of this adds to the
  immersion" (indoors now the -|-> / -x-> mark instead of labels, per Q2).
- **Q4 (one-sided door: the back of the leaf, flush, no handle): yes.**
- **Q5 (mazes and random ways unmarked): keep them unmarked** (2026-10-29: "keep unmarked, we have fog for that").

## Handoff / resume

Updated: 2026-10-29 CET
Commit: docs/oneways-study (this record)
Implemented: nothing
Validation: none
Next action: the user answers Q1 and Q2
Blockers / unverified: Q1, Q2; the kinds are regex, not a reading (study §6)
Proposed TODO / changelog text: none

## The user's verdict (2026-12-12)

> "This one may be looked at! This is an actual improvement the map may take. Prepare a study of all one-way exits and their surrounding room. Layout, distance, height, other factors which may suggest and explain the oneway nature of the passaghe. Main questions: can this oneway be represented on the map naturally? Height drop plus slope. cliff and short rope hanging down. Stuff like that; how many?; how many are distant from each other and require the arrow"

Stays open. This ticket also covers FEAT.161's 274 silent one-ways (FEAT.161 closed as superseded by this one, 2026-12-12).

Next action: the study above, one-way exits and their surrounding rooms (owner: Coordinator worker).

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
