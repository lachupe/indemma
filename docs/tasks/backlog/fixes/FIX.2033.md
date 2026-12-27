---
id: "FIX.2033"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Dark tree at 1950"
verification: {"visual": "At 1950 from above and in third person the figure reads through the oak and the oak is no dark mass"}
topic_plan: "self"
fast_check: "space_model_smoke"
deep_check: "portal_icons_smoke, warm_kinds_smoke"
implementers: ["529e8701-64c8-4a77-bb58-26253e29991f", "Dark tree at 1950"]
stage: "in-progress"
branch: "fix/tree-between-camera-and-figure-1227"
worktree: "mume3d-tree-fade-1227"
assignment: {"session": "529e8701-64c8-4a77-bb58-26253e29991f", "name": "Dark tree at 1950", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-tree-fade-1227", "branch": "fix/tree-between-camera-and-figure-1227", "started": "2026-12-27T08:14:20Z"}
---

# FIX.2033 — A big tree between the camera and the character turns into a dark see-through blob (seen at Old East Road 1950)
## Goal and scope

Request: passed on by the user, 2026-12-27: "One thing you may want to fix in the game: standing at room 1950, the big tree between the camera and the character turns into a dark, see-through blob, both from above and in third person. It spoiled two extra views I tried. None of those are on the page, and I haven't made a ticket yet. Fix?"
Outcome: a model that stands for a place (the oak south of 1950, every such tree, house, tower, hill) shows as one light see-through layer while it is between the camera and the figure. No bake.
Depends on: none. The oak came with MAPEDIT.1537 (the oak south of Old East Road is a tree with a platform).
Constraints: ADR 0092 (a model turns see-through only while it really covers the figure) and ADR 0311 (leaves and closers in the sight cone) stay as they are; the figure stays visible.

Fact and owner: new: model.seen_through, src/runtime/render/material_library.gd:faded_model

## Acceptance

- At 1950, from above and in third person with the oak between camera and figure, the figure is readable and the oak is no dark mass.
- The same holds for every model drawn by PortalIcon, plain or palette material.
- A sneaking (veiled) figure and names stay visible behind such a model.

Capture rooms: 1950

## Validation

space_model_smoke (check_one_layer), material_kinds_smoke, material_library_smoke, portal_icons_smoke, body_fade_steps_smoke, warm_kinds_smoke; pictures of 1950 before and after.

## Decisions and evidence

Cause: PortalIcon faded its models with the engine's alpha depth pre-pass at 50 %. That pre-pass writes depth only for what is over 0.99 opaque, so at 50 % it wrote none and every layer of the mesh was blended over the last. The oak is one two-sided surface of 5,598 triangles: a sight line through its crown crosses a median of 6 layers (90th percentile 14 to 16), half of them back faces in shade, so 1.6 % of what is behind came through instead of 50 % (offline ray count on the .glb, 400 rays per tilt). House models already had the working rule (a depth pass of their own, FEAT.271); trees did not. The palette fade of built trees and hills had the same fault.
Fix: one fade for all models, MaterialLibrary.faded_model(); the pre-pass path and its 97 saved material kinds are gone. The drawing order has one owner, SeeThroughOrder: veiled figure, model, words.

## Handoff / resume

Implemented: branch fix/tree-between-camera-and-figure-1227
Next action: reviews, then tests and pictures
