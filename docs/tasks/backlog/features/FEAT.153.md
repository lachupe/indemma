---
id: "FEAT.153"
kind: "feature"
status: "needs-decision"
priority: "P2"
area: "feature"
legacy_id: "FEAT.153"
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-01 CET
Next action: a reading of Moria's rooms and the layer layout, then a per-layer relayout with the spectacular places larger than on the
paper map (the user, 2026-12-01, above). Not started: the Caves session sends the Coordinator a short plan with its price (tokens,
bakes) after FEAT.453 step 6, for the user's go.

## Question for the user

Moria's layout: adopt the derived layout (FEAT.140: exits 99.9% in their direction, from room graph, texts and lore),
keep today's Pandora/hand layout, or the study's blend (Pandora's plan with derived heights, extended region by region)?
The four rules both routes share go ahead meanwhile as FEAT.451.

