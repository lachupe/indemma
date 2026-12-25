---
id: "FEAT.197"
kind: "feature"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.197 — Rivers run on past the mapped rooms: hand-drawn courses out to the ME-GIS river, their ends fitted by the warp

Area: bake: bake/warp.py fit points, data/overlays/rivers_hand.json, bake/arda.py rivers
Depends on: none (built with FIX.369)
Owner: unassigned

## Goal and scope

Rivers run on past the mapped rooms into the river the land beyond draws. Today 72 of the 99 mapped rivers of five or
more rooms have their nearest drawn ME-GIS river more than 20 cells from their open end (Lhun 52, Greyflood 53, Bruinen
38, Anduin 18; the Brandywine and the Water none within 60): the warp fits the rivers only at the fitted room points, and
past the last mapped room the ME-GIS line goes where the fit carries it. The ME-GIS lines are also drawn 1-3 px on the
whole-map picture and break into dashes at two texels a cell.

The user's compromise (2026-11-04): from each open river end, a hand-drawn course of about 10 cells (rivers_hand.json,
water with no walkable room in it, its reason kept) out towards the real river; the course's far end a fit point of the
warp, so the ME-GIS river starts there ("the cheaper alternative is fine"). Then the ME-GIS rivers past the courses drawn
as water (a bed and a sheet, as the hand courses), from their lines in the warped frame, not from the downsampled
picture.

Steps: (1) a tool listing the open river ends (FIX.369's rule) with the nearest ME-GIS line of the same name;
(2) the courses, generated as a proposal per river and checked by hand (the big rivers first: Lhun, Brandywine,
Bruinen, Greyflood, Anduin, Isen, Glanduin, Celebrant); (3) the fit points; (4) the outside rivers as water.

## Acceptance

- Every open river end of the mapped rivers runs on as water to a drawn river (or to the sea), no gap and no wall.
- The warp's other fits do not move more than today's error_km report allows (world.json `fit`); FIX.303's lesson: one
  moved point re-shapes the land map-wide, so the change is measured over the whole box.
- No new walkable rooms; the courses keep their reason.

## Validation

Census of open ends with a drawn river within 1 cell (the study's river_gaps measure) before/after; off-screen pictures
of the eight big rivers' ends; water_verdict census; the bake tests.

## Decisions and evidence

Study 2026-11-04 (ThinkPad): storage/edge-continuity/STUDY.md beside the checkout on arch, with the off-screen captures cap/all, cap/nodistant (River Lhun 104303), zoom/ (four zoom levels with --baseline), river_gaps.json and river_ends.json. Linked: MAPEDIT.212 (the Lhun's edge).

## Handoff / resume

Updated: 2026-11-04 CET
Commit: none (record only)
Implemented: none
Validation: none
Next action: after FIX.369: step 1, the open-ends list (Sonnet, about 2 h); the whole about 15-25 h
Blockers / unverified: warp change cost to the cache and to the land map-wide unmeasured

## Decision 2026-11-04 (the user)

"Yes, with courses": a river end opens only where a hand-drawn course (rivers_hand.json) carries its water on; FIX.369
and FEAT.197 are built together. Why: the first FIX.369 trial (fix/369-river-ends 5cd2df1b6, bakes in
storage/fix369 on arch) opened ends with nothing beyond, so the water ended over a drop at some ends: R1 133 -> 142,
R1 ledge 85 -> 96, R2 ledge 21 -> 22, R8 124 -> 125 (R6 bank 433 -> 423), and a new 2.9 hollow south of the pool under
the Waterfall (8195/8196). Order: a pilot on the River Lhun (one course, its fit point, its end opened), then the other
big rivers. Pools and waterfall places keep their banks.

## Pilot 2026-11-04: the Brandywine (feat/197-lhun-pilot)

The user, on the before/after pictures at River Brandywine 2590: "Looks good". RV.7 runs from 2590 north-north-east
past the rooms; every water count equals the no-course baseline; land changes stay in x 186-197, y -73..-51; fit drift
0.0 km on all 29 named points. The Lhun's end at 104303 is a sea reach (its wall/pit is the sea apron's) and the ME-GIS
Lune already starts within 1 cell there: no course needed; the apron is its own question.

For the next courses: (1) R6 bank at 2590's east side passed only after the course was moved to the west half of the
opening (course4); a closed side beside an open end tapers toward that corner, so a later course may trip R6 the same
way: fix it as a rule (hold the bank to the joined corner, or measure R6 without the joined stretch), never by dodging
per course. (2) The course's water lies in a narrow steep cut through flat land, like a trench: gentler banks may be
wanted once several rivers have courses.

## Design for step 4, 2026-12-25

The user on 2026-12-25, asked about the Lhun's hard water edge at 104303 (FIX.1220): the water runs on along the painted river, it does not fade out. The design is in storage/topics/feat-197/design-water-runs-on-1225.md: course_joins.join_ends() follows the far river's line on to a room, the sea, another course or the paint's end; the level comes from course_stretches(), which never raises banks; new are the trace and a width per point. About 150-250 lines. 40 of 42 course ends meet painted river: 6 under 10 cells, 12 of 10-35, 22 of 50 and more (14 touch the sea). Proposed order: RV.12 (Lhun) alone first, pictures, then the rest.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
