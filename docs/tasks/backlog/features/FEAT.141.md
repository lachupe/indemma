---
id: "FEAT.141"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/exits"
legacy_id: "FEAT.141"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.141 — Exits and openings: one transition per edge, packages 0-11 and decisions D1-D8 (study 2026-10-28)

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: the exits umbrella of a P1 child (FEAT.142). (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

The user's ask, 2026-10-28: study every exit type, every door and secret door, how to draw them as part of the world
around them, and the ways into local spaces. The study is in `indemma-knowledge/proposals/exits-openings-2026-10-28/`:
read `CONCEPT.md` §1 and §6 first, then `ADVICE.md` §2-4; numbers are in `census/CENSUS.md`, per-class readings in
`readers/`.

The concept in one line: an exit is one transition, owned once per edge, built from both rooms at once, and drawn as
the land, wall or water of each room continuing into the other, with a gap, a way or a cover only where the words say
so (rules R1-R8, CONCEPT.md §1.3).

This is the umbrella. Packages (CONCEPT.md §6; each lands alone, sizes there):

| # | Package | Ticket |
|---|---|---|
| 0, 0b, 1 | Census as a tool; place-type classifier fix; EdgeWay owner, read-only | FEAT.142 |
| 0c | Exit-words reading run | deferred (D8) |
| 2 | Door look once, plain-door rule for openly named hidden doors | FEAT.144 T1, FEAT.114 |
| 3 | No closed side over a through-way; no border where none is named | FEAT.155; FEAT.67, FEAT.51 |
| 4 | One gap, both paths; gate-in-barrier generator | here; FEAT.67 |
| 5 | Bank/face profile and ramp-or-stair (the land carries the step) | here; needs D3 |
| 6 | Secrets as their closure (cover set per face) | here; needs D4 |
| 7 | Shaft piece and vertical ways | here; needs D3 |
| 8 | Fronts and mouths; Portal leaves sized and stated | here; FEAT.108; needs D5 |
| 9 | Water and bridges (cascade, decks, fords) | here; FEAT.146 I4/I5 |
| 10 | Archways of their own and the Meshy list | FEAT.143, FEAT.97 |
| 11 | Dressings by exit clause only; stub audit | here; FEAT.145 T7 |
| 12 | A door shows its state: broken, bashed, blocked, locked, on the leaf and in the exits line (the user, 2026-12-23) | FEAT.735 |

Each package still in "here" gets its own backlog record when it is next in line. Package 1 comes first: the
read-only owner's diff against today's builders is the bug list for 2-11.

## Acceptance

- Every package is landed, split into its own record, or closed with a reason.
- The contract tests of CONCEPT.md §4.6 exist as rule tests on synthetic maps, no map pins.
- D3 and D5 answered 2026-11-08; D4 still open, answered by the user before package 6 starts.

## Validation

Per package, as CONCEPT.md §6 says (named smokes, census before/after, the user's look per kind). Land-changing
packages run the map tier once on a trial bake.

## Decisions and evidence

- The user, 2026-11-08 (D4, secrets; via the coordinator): a found secret on a natural face opens as a natural door with a leaf
  of the surround's own material (branches, a rock or boulder, sometimes a stone door); before it is found the leaf is
  invisible and the surround looks whole. Never a built frame on a natural face. Verbatim: "It should still be natural, but a
  door with a leaf. Branches, rock, boulder, sometimes a stonedoor, which was invisible before."
The user's decisions, 2026-10-28 (verbatim in quotes):

- **D1** (package 2), openly named hidden doors: "well, not plain - according to exit nature, but it should be visible
  when it was found". So: a HIDDEN door whose text shows no concealment draws, once found, as the door its exit's
  nature calls for (material and family from the words and the closure, not a generic plain door); until found, the
  closure stays whole.
- **D2** (package 4/10), loose archways (53 rooms, no closure, Portal or special words): "i guess plain arch, i hope
  of special kind, given description - natural, grown or built etc". So: a plain arch, its kind (natural, grown,
  built) from the description; the kinds are FEAT.143's.
- **D3** (packages 5, 7), synthesized heights where the map has no z change: "depends, no idea what exactly might be
  happening". **Answered 2026-11-08** (the Discussions session, storage/laptop-channel/FROM-LAPTOP.md "D3 synthesized heights", 16:29):
  (a) ladders/stairs/hatches and (b) steep climbs are withdrawn as stale: the height work already solves them (raised rooms,
  rooms above, diagonal exits, readings, room names, estimated heights, hand overrides, terrain), so packages 5/7 take heights
  from the current solve and never invent storeys or banks; align them with the land-skins and natural-separators adviser
  (the landform field). (c) a cave mouth or mound hole the words "crawl down into" with no drop in the solve: a small ramp down
  (FEAT.144 T13's hole gets it in the next openings chain). Packages 5/7 go with the landform field (the canyons track), after
  the mains. The question as asked on 10-28, for the record:
  1. A ladder, stair or hatch `up`/`down` between two rooms that the map stores on the same storey (97 % of vertical
     exits, 99.8 % of underground ones have z change 0). Today both floors are drawn level and the ladder leads
     nowhere. Question: may the client draw the far floor one storey up or down, marked "synthesized", when only the
     exit and the words say so?
  2. A walk between hill or mountain rooms where the text says "you climb steeply" but both rooms stand at the same
     height (walk-hills 15 of 60 samples, walk-mountains 17 of 60, climb-across 54 of 60). Question: may the land
     invent a 3-9 unit step (a bank or face), by land or hand elevation, never by storeys (the rule for outdoor
     heights)?
  3. A cave mouth or a hole in a mound whose text says "you crawl down into" with no stored drop. Question: a small
     invented hump or ramp, or flat?
  The user can answer per case; until then the profile is read-only (FEAT.142 dumps it).
- **D4** (package 6), strict secrets (indistinguishable until found) also for growth (179 hidden doors) and the 21
  hidden boulders: "Possibly, dont know yet". **Open**; package 6 starts with the other surrounds.
- **D5** (package 8), plain ways into spaces: "No idea, possibly. DO mind legendhomes btw. What is gap? which marks?".
  **Answered 2026-11-08** by situation (`storage-notes/discussions/ENTRANCE-RULES-2026-11-08.md`): rules R1-R7 and the rows not asked (wall, fence, legend home, open ground
  into a place) as recommended; owners FEAT.144 T10-T14 and FEAT.67 (R1, R2-walls, R4b, R7). The text below is the question as
  asked on 10-28. Plainly:
  - A *plain way in* is an exit into a local space with no door, no Portal model and no word for an opening: 215
    spaces have at least one (`docs/tasks/archive/height-field/entrances.md`).
  - A *gap* is an opening drawn in whatever surrounds the space where that exit is: a break in a hedge, a track
    through a wood's edge, a hole in a wall, with no door or frame. "By rule" means the client draws that gap for all
    215 at once.
  - *Marks* are the user's own ticks in an HTML list, one row per way in, as `tools/entrance_census.py` makes today
    (`icon=`, `none`, `show`): the user looks at each before anything is drawn.
  - **Legend homes** (the user: "DO mind legendhomes"): player-written rented homes, mostly in Rivendell and Fornost
    (`tools/special_places.py` LEGEND_HOMES, the display `LayoutPlacement.LEGEND_HOME`, MAPEDIT.109). The census
    class `instance-legend-home` has 215 exits; in 10 of 60 samples the reverse side carries HIDDEN though the text
    hides nothing (`readers/instance-legend-home.md`). Package 8 covers them as a case of their own (front wall with
    one opening, the way in from the home's words). How many of the 215 plain ways in are legend homes is not
    counted yet.
- **D6** (package 10), which special archway looks now: "you find out, write down in spec ticket, when meshy credit is
  back, we wilkl model. But we can first procedurally generate something, which takes it's place": FEAT.143.
- **D7**, FEAT.91 package 11 (one barrier record per edge) before or as EdgeWay: "Not sure, you find out". Decided by
  the study, open to the user's veto: **the same record**, landed as EdgeWay (FEAT.142).
- **D8**, the exit-words reading run (package 0c): "why new reading run? decide after". Deferred until packages 0-1
  show what the client regex and the 6,000 hand samples miss.

Related: FEAT.97 (archways), FEAT.114 (outdoor doors), FEAT.108 (Portal leaves), FEAT.67 (borders, gaps), FEAT.51
(join pass), FEAT.126 and its fixtures tickets FEAT.144/FEAT.145, FEAT.91 (sides packages), FEAT.146 (instances).

- 2026-10-28, the door-names study (`mume3d-knowledge/proposals/door-names-2026-10-28/README.md`): only 2.4 % of
  doors plain on both sides carry a name (49 of 2,013) and Pandora adds just 16, so ordinary doors' names must come from
  recorded door messages or the room text. That is D8's purpose: the exit-words reading (package 0c) is the source for
  ordinary door names. D8 is still deferred until packages 0-1.

- 2026-10-29, the one-ways study (`mume3d-knowledge/proposals/oneways-2026-10-29/README.md`): 1,541 one-way exits
  in kinds, each with a drawn answer. It folds into package 5 (a one-sided bank/face profile, R7/T11), package 7 (the
  one-way chute variant, 41 rows), package 9 (41 currents), package 8 (portals) and packages 2/6 (86 one-sided doors:
  the back of the leaf, flush, no handle, Q4). It adds the one-way kind on EdgeWay (FEAT.158), the unmapped-reverse
  fix (FIX.321), a directed step in the bake with the slope or face and the labels off (FEAT.159, needs Q1/Q2;
  answering Q1 settles D3 for one-way edges only), walker moves (FEAT.160), the silent one-ways (FEAT.161, Q3) and a
  mapper's audit (FEAT.162). Mazes and random ways stay unmarked (Q5).

- 2026-11-03: the borders and edges design was decided (user: D1-D16 yes, D15's gap test made 3D); recorded in
  FEAT.67's Decisions (storage/borders-design-2026-11-03/DESIGN.md §12). Packages 3 and 4 follow it.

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
- **Q3 (silent one-ways: low bank outdoors, rubble step under rock, labels indoors): yes**, "all of this adds to the
  immersion" (indoors now the -|-> / -x-> mark instead of labels, per Q2).
- **Q4 (one-sided door: the back of the leaf, flush, no handle): yes.**
- **Q5 (mazes and random ways unmarked): not decided** ("Not sure"). Keep today's behaviour (unmarked) until asked.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: docs/tickets-studies-1028 (this record)
Implemented: nothing; umbrella only
Validation: none
Next action: FEAT.142 (packages 0, 0b, 1)
Blockers / unverified: D4 open (strict secrets for growth and boulders); D3 answered 2026-11-08 (heights come from the current solve; packages 5/7 go with the landform field) and D5 answered 2026-11-08 (rules R1-R7). Corrected 2026-11-29; the way parts (packages 5, 7) now sit under FEAT.272.
Proposed TODO / changelog text: none
Merged in 2026-10-29: FIX.66b (one gap at exits, package 4)

## Carried over from FEAT.51 (2026-12-21)

Plain compass exits whose rooms do not touch: closed by a reviewed tool run, read from EdgeWay (FEAT.142); a road, water, RANDOM or through-way exit is never closed.

## Package 2 moved (2026-12-25)

Package 2 (door look once) is the same work as FEAT.144 T1 and is tracked there only. The other packages stay here.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
