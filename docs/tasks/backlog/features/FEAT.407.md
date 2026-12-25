---
id: "FEAT.407"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.407 — Rivendell's house kit: white stone and pale wood walls with porches, balconies and vines; white tile roofs, dark wood on pavilions
## Goal and scope

The user, 2026-11-29, after the Rivendell study (indemma-knowledge `readings/rivendell-2026-11-29/STUDY.md`) showed the inside of
Rivendell drawn as a flat walled town of plain kit houses: "Is the house design "correct"? Is rivendell very different? Color?",
then "Lets redo the house kit for rivendell then, before doing the icon." The user's choices (2026-11-29):
- roofs: "White tile, wood on pavilions" (Rivendell only; the other elven lands keep the grey slate);
- models: "Meshy, small set": about six new wall pieces, the pictures approved before any model is made;
- scope: "Look first": walls, roofs, porches, vines and colour on today's buildings; merging buildings and the valley's terraces
  come after the user has seen it.

What the rooms' words want (the study, section 2.2, and this ticket's evidence): smooth white stone and marble, warm pale wood
("white wood", "a darker wood roof" 105219, "fragrant wood panels" 103174, "carven pillars" 8056, "the brown material could very well
be hard wood" 105225), vines that "merge with the building's graceful decorations" (110119), a house "surrounded by gardens and some
smaller buildings" (8036), white-stone balconies and terraces over the river (8050, 18141-18147, 104122-104123), "a white tile roof"
(111186). Today: closed plaster walls with one church-like lancet window (`elven_house` kit), grey slate lids.

Owned paths: `src/runtime/rooms/map_roof.gd` (the elven lid's look), `src/shared/map/overlay_schema.gd` (`elven_roof`),
`tools/found_gd/rooms/wall_kit_rule.gd` (the new kit, step 2), `data/overlays/regions.json` (region `rivendell`), `assets/wallkits/`
(the new pieces), `tests/elven_roof_smoke.gd`. Not owned: Rivendell's icon, gate and outside (Cities Icons session, goal A,
after this lands).

Steps:
1. **Roofs** (code, no model): an elven place may state its roofs (`elven_roof`); Rivendell states white tile; in such a place a lid
   over a pavilion, platform or balcony is dark wood. The elven lid's shape, curve, gables and spires stay.
2. **Wall pieces** (models): the picture batch indemma-knowledge `generations/image-batches/2026-11-29-rivendell-house-chatgpt.md`
   (six pieces: plain, window, half, vines, porch, balcony; 4 m x 4.15 m x 0.6 m, half 2 m). The user renders and approves the
   pictures, then Meshy (wall module class: 3,000 goal, 4,000 cap). Request rows in docs/model-requests.md.
3. **The kit**: a Rivendell house kit in `WallKitRule` (the six pieces in the `elven_house` slots, the porch, balcony and vines as
   `wall_detail` variants), chosen for Rivendell's roofed rooms by a region statement (like `elven_roof`), not by a place name.
4. **Pictures** for the user (the inside: the courtyard, the entrance, the stairway, the valley from above), then the hand-over.

## Acceptance

- Rivendell's houses: white tile lids, dark wood over its pavilions, the elven lid's shape kept; every other elven land unchanged.
- Rivendell's roofed rooms wear the new walls: white stone with pale wood, windows that are not church lancets, porches, balconies
  and vines mixed in; the doorway the elven archway as today.
- The user approves the look from pictures before landing.

## Validation

`tests/elven_roof_smoke.gd` (a place stating white tile keeps the elven lid in pale tile; a pavilion there is dark wood; the other
elven lands keep the slate); the kit's tests once step 3 lands; `tools/quick_gate.sh`; off-screen captures (the roofs are drawn by
the game, no bake needed for step 1).

## Decisions and evidence

- The user's choices above (2026-11-29); recorded as ADR 0174 in this landing.
- The grey slate with curved eaves was the user's earlier choice for all elven lands (MapRoof.ELVEN, from approved pictures); this
  keeps it everywhere but Rivendell and keeps its shape in Rivendell.
- Kept elven pieces in `keep/meshy` (elven-dwelling, elven-cottage, elven-buildings-small/large) show the wanted style (pale wood
  posts and brackets, vines, carved white stone) and are the batch's references; no existing wall module has it.
- Roof step pictures: storage `rivendell-study/pictures-roof2` (the courtyard and the valley from above, white tile and one dark
  wood pavilion).

## Handoff / resume

Updated: 2026-11-29 (Europe)
Commit: feat/rivendell-house-kit (see the hand-over SHA)
Implemented: step 1 (roofs); the "improved roof kit" step (the user, 2026-11-29: "we need an improved roof kit"): the five roof
models installed (data/props/meshy_kits/rivendell-roofs-1129.json, pieces rv1129_*; things records module:rivendell-*roof*) and
every lid whose look has a kit built from its pieces: `MapRoof.LID_KITS` generalises the town kit's three slots (span, end,
single) to a kit per look -- the town kit for the Men's coverings, `white_tile` (span, gable end turned to face out, square) and
`dark_wood` (the pavilion span for middle and ends -- there is no pavilion gable end, the ends stay open like a pavilion's -- and
the pavilion square). Models in their own texture, muted (`saturation` 0.35 for the tan Meshy tile, 0.7 for the wood) and a fifth
toward the place's palette; no finials or upturned eave board on a kit lid (the models carry their spires). The 6k pavilion span
leans about 9 degrees along its ridge as Meshy made it: levelled where it is placed (a shear, its ends upright) and turned about on
every other cell so neighbours meet at one height; the GLB is untouched. The elven slate (no stated look) keeps its geometry.
Validation: elven_roof_smoke passed (53 checks: kit pieces per slot, gables face out, eaves past the walls, nothing under the eave
line, pavilion pieces, the slate and Bree unchanged); elven_lids_map_smoke passed (233 elven buildings); captures in storage
rivendell-study/pictures-roof4 (the courtyard, the valley from above and three oblique views).
Next action: the user looks at pictures-roof4; then the six wall pictures (step 2). Most of Rivendell's lids are one-room
buildings, so the square roof is most of what is seen; spans and gable ends show on the few longer buildings.
Blockers / unverified: the store push of the new pack (assets/props/meshy-rivendell-roofs) is the coordinator's
(`tools/store.sh push`), not done by the worker.

## Map-edit package 2026-12-21

MAPEDIT.1444, 8044, 2026-12-12: "We need much, much better elven roofs". Capture `roof:8010:orbit:0:0.8:40`. The gap between roof and wall is FIX.1194's (MAPEDIT.1445).

Capture lines: `roof:8010:orbit:0:0.8:40`

## Check 2026-12-22 (House kit)

Rivendell's upper storeys (rooms over 8010) wear the look timber from their reading ('walls timber (building) as A Simple Livingroom'), so dark planks stand under the new white gables, while ADR 0174 asks for white stone and pale carved wood. Picture: storage topics/feat-633/review-43/claude-1221/goal-3/round-3/rivendell-8010-eye.png. The new elven wall rules do not reach a wall with a look. To decide there: a pale wood for the look in elven places, or the reading.

## Note 2026-12-22

2026-12-22, the user chose the walls of Rivendell's great house: 'Go for C then', a white stone shell with a wooden heart (ADR 0174). The pale-wood wall set of FEAT.730 is for inside faces; outside faces need white stone with round-headed oak windows, stone piers with arches, a stone balustrade. Study: indemma-knowledge readings/rivendell-2026-12-22.

## Note 2026-12-22

2026-12-22: order for Rivendell by the user: first FEAT.733 (the valley), then the great house (white stone shell, wooden heart), its green (climbing plants on stone: 13 % of built rooms against 3 % in the Grey Havens; the user: 'I recall there shouldbe more green used then in grey havens').

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
