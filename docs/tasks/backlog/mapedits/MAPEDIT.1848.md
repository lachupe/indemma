---
id: "MAPEDIT.1848"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "House Kit New"
verification: {"visual": "Two quay fingers, compact cargo and one attached rope support, all approaches clear."}
topic_plan: "self"
fast_check: "Compare prop transforms, counts, lane clearance, wet edge and beam height."
deep_check: "Verify party and camera from each approach on matching shared world."
implementers: ["House Kit New", "b5bb35e7-977c-51c0-8307-92df59a21192"]
stage: "in-progress"
branch: "mapedit/1848-landing-timber-0101"
worktree: "mume3d-hk-timber"
assignment: {"session": "b5bb35e7-977c-51c0-8307-92df59a21192", "name": "House Kit New", "machine": "archalpha", "worktree": "mume3d-hk-timber", "branch": "mapedit/1848-landing-timber-0101", "started": "2026-12-31T21:27:27Z"}
---

# MAPEDIT.1848 — Tharbad — twin landing piers, warehouse cargo and rope support

## Request

User “And push sewers work more” and “Take over more style designing please. Do some design, architecture and well, building blocks design instead of opus please”. Earlier “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!”

Architecture by Tharbad reshaping. House Kit New implements only. Drawing and dimensions in storage/topics/tharbad-30/architect/timber.svg. All dimensions below in metres. Inspect the latest actual placements first. Reuse existing props and avoid duplicates.

|Cell|Study baseline|Target|
|---|---|---|
|11653|Plank landing, small boats, count two landing props requested by the bake. Actual placement unresolved.|Check both pier instances and their transforms first. Two transverse-planked fingers along the north approach, at lateral offsets ±4 from the route where possible, 2.2 wide and up to 4.4 into water. Fit to actual shore and stay inside the room. Keep 4.6 free in middle and through east turn. Moor boats outboard, no post in lane. If two existing piers already work, retain and document. No new crossing.|
|11655|Open cargo passage|Two low iron-bound casks and a single straw-coloured lashed bale in northeast against stone, group at most 3.2 by 1.5, below 1.25 high. No new wall recess. Keep the west to south path clear.|
|11686|Hanging rope and downward way, support unverified|Use one dark old oak beam at the existing rope head, three narrow hemp wraps immediately above descent. Align within 0.05 of actual rope, short axis across ceiling into sound rock on both sides. Beam depth 0.32–0.42, width 0.24–0.32, clear underside at least 2.5. No second rope, movement or lid change. Verify after the planned lower room move.|

## Acceptance

- Render the two timber fingers joined flush to dry planks, not floating off the bank. Verify the west water edge and north swim transition. Preserve water level, existing route widths if wider, all room bounds, doors, hazards and figures.
- Maintain dry warm timber edges and dark soaked ends at water, iron in dull charcoal, restrained pale hemp. No new lamps, signs, collisions, legacy wall kits or global rules.
- Keep cargo and support out of camera paths and preserve all movement. If existing models cannot fit, report dimensions for redesign before changing silhouette.

## Validation

Capture rooms: 11653, 11655, 11686

Check from north approach and east turn, from west through cargo and from beneath the beam. Return transform, overlap and clearance proof against matching main, delta and inverse. Review before Godot, shared verification only.

## Note 2026-12-31

Branch mapedit/1848-landing-timber-0101 @ f1f3cbb9c0: casks in 11655 only; bale, rope beam and 4.4 pier fingers do not fit existing models (PROOF-1848.md). Awaiting design review; not for landing.

## Note 2026-12-31

User “Just mame sure the models do NOT look like this plastic pieces. Only if we aim to replace them, then fill a meshy request right away”. Waits on model: prop:tharbad-pipeweed-bale Waits on model: prop:tharbad-rope-head Meshy entries docs/model-requests.md. Keep existing textured piers and casks subject to camera checks. No plastic stand-ins.

## Study to use, 2027-01-02

The knowledge repository holds a draft no ticket cited: indemma-knowledge proposals/tharbad-narrow-2026-12-29 (Tharbad street and roof study, asked by the user: narrower streets, filler buildings, roof level; Snake Alley, the inn block with a 6 m inn and 10 m street, 96 m2 more on roofs 11582 and 11584; Tharbad.html compares handover and proposal). It is a draft for discussion and changes what the user sees: nothing of it is built without the user's word on the pictures.
