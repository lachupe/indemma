---
id: "FIX.2033"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "At 1950 from above and in third person the figure reads through the oak and the oak is no dark mass"}
topic_plan: "self"
fast_check: "space_model_smoke"
deep_check: "portal_icons_smoke, warm_kinds_smoke"
implementers: ["529e8701-64c8-4a77-bb58-26253e29991f", "Dark tree at 1950", "Fix the dark see-through tree at room 1950"]
landed: "1a8f0b657922 2026-12-27"
landed_work: "1a8f0b657922"
review: {"reviewer": "independent Opus reviewer (fresh context)", "model": "opus", "day": "2026-12-27", "sha": "7119661f6332", "verdict": "land", "check": ["space_model_smoke"], "source": "storage/topics/fix-2033/review-final.md", "topic": {}, "recorded_by": "529e8701-64c8-4a77-bb58-26253e29991f", "landed": "1a8f0b657922 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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
Fix: one fade for all models, MaterialLibrary.faded_model(): the see-through colour is drawn over a depth pass of its own, so only the nearest layer shows. The colour keeps the engine's pre-pass mode, because a plain see-through material casts no shadow and the oak would lose its shadow while faded. The drawing order has one owner, SeeThroughOrder: veiled figure, model, words, stamps.
Reviews: first review (independent, at 651c09ce60) held it for the stale warm-up list, an old expectation in warm_kinds_smoke and the cast ring's own order number. The second look found the lost shadow and the place names. All fixed in 04c6a68a8f and e86f79af0e.
Accepted: rain, smoke and other see-through things in front of a faded model are halved with it. A model with cut-out leaves would lay solid cards in the depth pass; no such model was found.

Pictures (one run, e86f79af0e against main c7a5ea6b09, storage/ticket-shots/fix2033-1227/pair, sheets c1 to c3 and crop): at 1950 from above the figure was wholly lost behind a near-black crown (above-right) and is now plain to see, its ring too; in third person the dark crown and trunk are now one light veil. The oak's shadow stays. Where the oak does not cover the figure the views are unchanged.
Tests: space_model, material_kinds, material_library, architecture, body_fade_steps, portal_icons, shader_warmup, way_out_labels, label_kinds, nameplate_wrap, socials, tangents, house_door, scripts_compile and warm_held smokes pass at e86f79af0e; warm_kinds_smoke passes at 7119661f63. skill_acts_smoke fails three checks (an orc that fights back keeps its place, its back turned, faces the player) on this branch and the same three on main c7a5ea6b09: not from this work.
Warm-up list: regenerated on arch; one row only past walks had seen (two-sided see-through without the pre-pass, the old house fade) was removed by hand. If a later walk brings it back, a wall, roof, chamber or wall-art fade draws it and must declare it: do not remove it by hand again.
Final re-check of the code at 7119661f63: LAND (storage/topics/fix-2033/review-final.md). Also accepted: way letters and exit lines that do not draw over are halved behind a faded model; no test guards the order of the cast ring or the place names.

Palette models: a cairn's mound over the figure (room mume:3167628, storage/ticket-shots/fix2033-1227/barrow/cairn) fades as one even layer without speckle; figure, ring and way letter are clear. A sneaking figure and its name behind a faded model were not pictured: that rests on the drawing order and its tests.
Gate: quick_gate --landing PASSED at 1a8f0b6579 on the rented machine, 6 smokes and 29 Python modules. After the final re-check only a test's word list, the changelog and mirror lines and a clean merge of main were added.

## Handoff / resume

Implemented: branch fix/tree-between-camera-and-figure-1227
Next action: land; no bake needed

## Independent review 2026-12-27 · 7119661f6332 · independent Opus reviewer (fresh context)

- reviewer: independent Opus reviewer (fresh context)
- model: opus
- day: 2026-12-27
- sha: 7119661f6332
- verdict: land
- check: space_model_smoke
- source: storage/topics/fix-2033/review-final.md
- recorded_by: 529e8701-64c8-4a77-bb58-26253e29991f

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
