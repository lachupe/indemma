---
id: "FEAT.451"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
track: "House kit track"
closed: "2026-12-31"
superseded_by: "FEAT.889"
---

# FEAT.451 — Moria: four layout rules that need no route decision (falls-out checker, stair rule, up/down in one column, one Durin's Chimney)
## Goal and scope

The four rules the Moria layout study (FEAT.140 round 3; `indemma-knowledge/proposals/moria-layout-2026-10-28/`, METHODS,
LESSONS) holds common to both routes of FEAT.153, so they need no route decision. Main has none of them. Generic, not
Moria-only (AGENTS.md principle 1): any local space.

1. **Falls-out checker** on the live layout: rooms whose exits do not reach their neighbours' cells (a contract test /
   census). On today's layout it exposes Pandora's worst stacking (Sixth Deep, Miners' Mine, Durghash: 13-14 cells off).
2. **Stair rule:** stair and ramp rooms span between their two floors and get no storey of their own (study: all 263
   up/down exits then point the right way).
3. **Up/down in one column:** a way up or down keeps both rooms in one cell column.
4. **One Durin's Chimney:** one shaft, drawn once (`chimney_shaft_smoke` as a rule check).

Source: branch survey 2026-12-01 (`<storage>/branch-survey-1201/summary.md`; the branch proto/moria-derived is kept,
tag archive/proto/moria-derived). The user, 2026-12-01, to the coordinator: "I think moria session had a few nice
ideas, but we never returned to that one", and on this plan: "Ok." Owner: the Caves track, after its current blocks.

## Acceptance

- Each rule is a check over any map (counts are reported, not asserted as today's numbers), in one place each.
- The falls-out checker names every falling-out room on today's main; the stair rule and the up/down column hold for
  the rooms they touch without moving rooms whose exits already meet.

## Validation

quick_gate on the branch; the census numbers before/after in this record; pictures of Moria after the package bake.

## Decisions and evidence

- Route choice (derived layout vs Pandora's vs the blend) stays FEAT.153's question for the user.

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Moria plan, House kit, 24 December (parked)

One plan over all Moria tickets: storage/topics/feat-633/review-43/claude-1221/moria-plan-1224.md. Recommendation, not decided by the user: keep today's layout and mend it; FEAT.140 and FEAT.153 fold in here. New faults without a ticket: dirt tracks on 68 level floors, 13 ways with a stair into lava, one stair width everywhere. Moria's turn comes after the cities, the Blue Mountains and the outdoor places (the user, 24 December).

## Hand-over for a fresh agent

HEAD TICKET of the parked Moria work (the plan names no single head; FEAT.451 is chosen as the layout checks come first). Parked 2026-12-24 on the user's word: "Finish your current work on moria, write it all in tickets for the future and park it for now." Moria's turn comes after cities, Blue Mountains, outdoor places (the user: cities, then Blue Mountains, then outdoor places, then Moria, orc caves, warrens). Tickets in this family: FIX.1232 226 1589 1590 1407; FEAT.140 153 262 451 671 729 755 760; MAPEDIT.31 325 1467. Each has its own "Parked 2026-12-24" note. WHERE THINGS LIE - Plan, stair study, 3 models (.glb) and sample sheet: knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/ (moria-plan-1224.md, moria-stair-1224.md, broken-stair-near/middle/far.glb, sheet-today-sample.png). - Reading of all Moria rooms: same folder one level up: final.md, final.jsonl (1,247 rooms: hall 841, cavern 157, cut 129, works_in_cavern 119, open air 1), plus reader-a/b and disagree.jsonl. - Branches: feat/moria-broken-stair-1224 @ 923f625ec2 (broken stair model, nothing placed); tmp/moria-stair-shots-1224 (viewer trial, never to land); fix/1232-square-floor-1224 @ fa8b1e5f5c (DO NOT LAND: changes 0 Moria rooms); fix/1407-refix-1224 @ d7ea75b40f (old 326-room draft, out of date, drop). - Pictures of the broken stair: moria-stair-1224/ (today/, sample/) next to the plan on the build machine's storage (topics/feat-633/review-43/claude-1221). THE PLAN'S STAGES, IN ORDER (sizes S/M/L; "bake" = shows after the next world bake) 1a Proof round, no code (S): FIX.1589 (+1585), FIX.1590, FIX.226, FEAT.729, MAPEDIT.31, mapedit 987. Pictures and reviews only. 1b Broken stair 37489: FEAT.755. Model built; placing it still to do (see FEAT.755's note). 1c Joins and depth (S, bake): FIX.1676, FIX.1631, MAPEDIT.1236. Land first, before stage 2. 2 Hall or cavern (L, bake): FIX.1407. The reading becomes each room's masonry. 3a Level floors in Moria (M, bake): FIX.1232 (Moria part, extends FIX.1589). 3b Checks and mends (M): FEAT.451 with FEAT.140 as a source. About 150 places need a hand, not 1,366 rooms. 3c Made floors on open land (M, bake): FIX.1232 rest (14417 with 14416). Free of the Moria packages. 4 Walkways over the dark (L, bake): FEAT.671 + FEAT.760 as one package; MAPEDIT.1236 first. 5 Big stairs (L): study of FEAT.755, one sample, then the kit. 6 Great places, one package each (L): FEAT.262 comes with the lake's place. Order rules: 1c before 2; 2 before 3a and 4; 3a before 5; 3b, 4, 5, 6 all write layout_hand.json: one region, one writer. Land feat/town-hillside-1224 before 3a. Details and clashes with open branches: plan sections 5. DECIDED (the user's words) - FIX.1407: "i take it as a vast cavern with dwarven buildings". The words decide a room; a silent room follows its neighbours (this is the lead's reading, not the user's). - FIX.1232: "if we know this specific floor is a flat, man made (dwarf, elf ...) terrain, it should be generally civilized. And if it does not stack with the other rooms, it is a general issue of the layout, design, stairs". So do not land fix/1232-square-floor-1224 as it is; build the plan's section 4 rule. - Broken stair 37489: "yes, thought very curious, how it will work in the game with fights and patrols of mobs :)" - 2026-12-01: "we need to review an relayout layer per layer. We need to play around spectacular places as well."; 2026-11-25: "do not overdo on stretching rooms, as we did in moria". - All Moria tickets belong to the House kit session (the user, 2026-12-24). STILL TO ASK THE USER (one at a time, recommended first) 1. Keep today's floor plan of Moria and mend it, instead of the derived layout (FEAT.140)? Recommended yes. Decides FEAT.153. 2. Is the Great Stairway 34355-34357 ("a monumental stairway, two hundred feet wide") the first big stair sample? Recommended yes; the user sees the sample before anything is placed. Also: whether FEAT.140 folds into this ticket (recommended yes), and FEAT.152's lore places when their stage comes. NEW FAULTS ON NO OTHER TICKET (measured, plan section 2): dirt tracks painted on 68 level dwarven floors; 13 stairs laid into lava (96472 north); every hall-to-hall stair is 6 units wide whatever the words say (37597). FIRST STEP FOR A FRESH AGENT Do not start with code. Read the plan (sections 1, 4, 5), then do stage 1a: pictures at 96472 (flat?), 37879 (stair fills opening), 34276 looking up, 37248 towards 37252, and the stairs 18058, 36309, 37590, then close or reopen those tickets. Then ask the two questions above and start stage 2 from final.jsonl: settle the 171 disputed rooms (disagree.jsonl) and read the 121 rooms the job left out. Not checked in the plan: nothing was run in the game; no frame times; the level-floor census may be off by a few rooms.

## Correction to the hand-over, 2026-12-24

Stage 1b (broken stair, FEAT.755) is further than written above: feat/moria-broken-stair-1224 @ a19f243606 places the stair in 37489; it has never run in the game. State and first step in FEAT.755's last note.

## Note 2026-12-29

Foot of the Long Stair (session Moria, 29 Dec, paper only), answering the layout brief in moria-junctions.md: recommended foot 37885 at -20.6 level with Hwain's Way, 38024 at -16.8, and the Sloping Passage raised (37886 -21.2 and 6 deep, 37915 -20.4, 37914 -19.2, 38269 -16.8, 37916 -23.8, 37917 -25.7). The words of 37915 say the tunnel south plunges down; today it climbs 1.4. No new bent link, jump or collision outside the shaft. Drawing, options and weak points: <storage>/moria-foot-1229/foot.md. Waits for the architect.

## Superseded 2026-12-31 by FEAT.889

Closed, not finished: the user, 2026-12-31, "CLose moria tickets, moria worker is on moria now". Moria's work is with session Moria (FEAT.889). The open points and readings above stay valid as input.
