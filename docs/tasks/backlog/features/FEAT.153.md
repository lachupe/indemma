---
id: "FEAT.153"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.153"
owner: "unassigned"
track: "House kit track"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.153 — Moria layout, two routes: adopt the derived layout (FEAT.140), or keep today's Pandora/hand layout and carry the study's findings into it

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: needs-decision now; the Moria route blocks round 3's use. (planner, indemma-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

The user, 2026-10-29: "Also try to write a ticket for both your layour or the case when we do not follow your
layour."

FEAT.140 derives Moria's layout from the room graph, texts and lore, with a preview on proto/moria-derived. The user
is "not yet so sure about" it. This ticket keeps both routes open and says what each takes. It also lists the
findings that apply whichever route is chosen, so that none of them waits on the decision.

## Common to both routes (do these whatever is chosen)

Each is a rule with a test, applied to whichever layout is live:
1. **Exit directions are hard** (the user's precedence, FEAT.140).
   - A check over the live layout: rooms that "fall out", meaning an exit not drawn in its direction where MMapper's
     plan is straight. Reported per region.
   - Today's Pandora/hand layout is measured too: the study found Pandora stacks rooms that the text says are walked
     along (the Sixth Deep, the Miners' Mine, the Durghash: 13-14 cells against the text).
2. **The stair rule.** A room that is a stair, ramp or slope between two neighbours spans from one floor to the other.
   It gets no storey of its own: the Broad Stair 34065 between the First Hall and A Great Hall.
3. **Up and down in one column.** A room above or below stands over or under its pair (the instance study: Moria's
   up/down pairs are drawn 18-36 cells apart).
4. **Heights from the text.**
   - The instance study's facts (facts.json: above, fall, void, rift), at 4.6 units a storey.
   - The stated slopes the hand storeys flatten: Hwain's Way, Azaghal's Way, and the "gentle" slope 37404 to 37405
     that drops 10 storeys.
   - The West-gate's "two hundred steps" (lore L2, if accepted).
5. **One Durin's Chimney.** Today it is drawn in seven places that contradict each other. Make it one shaft and one
   column, with its depth from the text.
6. **Void pockets and chasms** (FEAT.137 P4): Durin's Bridge, Roin's Scar, the Red Eye; the depth from the text.
7. **The lore anchors** the user accepts (FEAT.152 and FEAT.140: L2, L4, L6).

## Route A: adopt the derived layout (FEAT.140)

- Finish round 3: grid-first, structures rigid, falls-out near 0, the stair rule, hall sizes last.
- Accept it region by region. A region is accepted when the user has walked it and its metrics hold.
- An accepted region's derived positions become the layer under layout_hand.json (origin "derived"). Hand moves still
  win. Pandora's places are kept in `was`.
- Tests follow the rules, not the old places: chimney_shaft_smoke is rewritten as rule checks on whichever layout is
  live.
- Reuse for Goblin-town, Dol Guldur and the Barrow-downs only after Moria is accepted.

## Route B: keep today's Pandora/hand layout

- Pandora's plan stays. The derived work is used as a checker and a source of heights, not of places.
- Apply the common items 1-7 to it:
  - the derived height solve runs on Pandora's plan ("Pandora's plan with derived heights", the study's cheap blend);
  - the falls-out check lists the rooms where Pandora breaks a direction or stacks a walked way. Those go to the user
    as MAPEDITs, region by region, with the derived position shown as a suggestion.
- No generated layer. Every place change is a hand move with provenance.

## Mixed (likely)

- Route A where Pandora is weakest (the Sixth Deep, the Miners' Mine, the Durghash).
- Route B where Pandora agrees with the text within a cell or two (the gate roads, the Bronze and Iron Halls,
  Azaghal's Way).
- The choice is per region, recorded in this ticket.

## Acceptance

- The user chooses a route, or a route per region. The choice is recorded here.
- Items 1-7 are done on the live layout, with rule tests.
- The falls-out count on the live layout is near 0 outside the big features (the Chimney, the huge halls, the Bridge,
  the Endless Stair).

## Validation

Rule tests on synthetic graphs (a cross, a loop, a stair between two floors, a shaft). The falls-out report per
region, on the live layout. Then the user's walk.

## Decisions and evidence

- FEAT.140: the study, rounds 2 and 3, the user's looks, the precedence, structures first.
- FEAT.152: the lore anchors.
- FEAT.146 and FEAT.137: the instance facts and relief.
- The preview is `cd ~/mume/indemma-moria-derived && ./run.sh`.
- 2026-12-01 the user, on the question below (relayed verbatim by the Coordinator): "no idea. needs additional reading, i think. We have
  layers layout, though it got distorted a lot but enlarged rooms and similar. So i think we need to review an relayout layer per layer.
  We need to play around spectacular places as well. They might have to be bigger then they used to be on a paper map."

## Step 1 done: the reading (2026-12-02)

The user: "do it" (12 Sonnet readers in parallel, the two-worker rule lifted for this read-only run). Sheets and overview:
indemma-knowledge readings/moria-storeys-2026-12-02/ (OVERVIEW.md, storey_<N>_sheet.md for all 25 storeys; not checked line by line).
- Moria (space:moria) is 1,366 rooms on 25 storeys (-9 to 15), not 12.
- Shrunk more than distorted: every grand place is drawn 1x1, or a row of 1x1 cells, against "vast", "titanic", "one of the largest in
  all Moria". Proposed sizes from the words, for example the Great Hall lava lake on -9 about 30x24 (now about 6x5 platforms), the
  Gigantic Cavern on -1 about 14x14, the Great Hall of the Trolls on 14 about 3x12, the Durghash hall on -2 about 12x4 with the Stone
  Bridge over the Red Eye 12-15 long, the Dining Hall on -8 6x6; Bronze Hall, the Great Stairway and Durin's Bridge on 0.
- Durin's Chimney is drawn on -8 (two sites 15 cells apart), -6, 0, 4, 6, 8 and 14 as one or two cells: one shaft in one column, about
  8x10 to 10x14. The Endless Stair already stands in one column (x 117.5, y -206.5) on storeys 5 to 15: a fixed core of about 3x3.
- Only 21 exits in all of Moria run against their drawn direction; the readers explain most flagged ones by the words (ramps, winding
  stairs). Real faults: stairs off their column (the Mustering Stairs 34442 14 cells to -4; 41082/41083 19.6 cells, -7 to -9; 38066 12
  cells, -3 to 1), rooms on the wrong storey (38035 on -7 among -3; 37343 on 15 among 14), the Lurgs' Door 38134/38135 10 cells apart
  for "a few paces".
- Price of the relayout, from the reading: about 10 units (the big storeys alone, the small in groups, the Chimney and the Endless Stair
  once across all storeys), 10-15 M tokens, a trial bake each and about 5 package bakes. First unit recommended: the Chimney and the
  Endless Stair as fixed columns, which every storey from -8 to 15 fits round.

## Handoff / resume

Updated: 2026-12-02 CET
Parked: the user, 2026-12-02: "Ok, note it down, write a ticket. Moria will have to wait a bit. We have too many open ends".
Next action: when the user takes Moria up again, check the sheets against the room files, then the first unit (the Chimney and the
Endless Stair as columns) with its price stated again.

## Answer 2026-12-08

The question: Moria's layout: adopt the derived layout (FEAT.140: exits 99.9% in their direction, from room graph, texts and lore), keep today's Pandora/hand layout, or the study's blend (Pandora's plan with derived heights, extended region by region)? The four rules both routes share go ahead meanwhile as FEAT.451.

The user's words (tools/accept.py, 2026-12-08-2309.json):

> We will come back to this. derived layout had issues, for sure, but possibly some nice ideas too

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked (already). Question for the user, recommended yes: keep today's floor plan and mend it. Part of this ticket is out of date: Durin's Chimney has had one tower point for all levels since October (17 of 18 rooms stand round it; 37835 is 12.6 off). Close with the answer. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
