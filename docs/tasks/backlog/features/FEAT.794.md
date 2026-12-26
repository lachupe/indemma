---
id: "FEAT.794"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Graphics"
verification: {"visual": "The Shire foreground has a fine fruit tree crown with readable branches through zoom"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "far_levels_smoke"
deep_check: "tree_kit_switch_smoke"
track: "Improving visuals track"
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc", "Graphics"]
stage: "handed-over"
branch: "feat/794-foliage-1226"
worktree: "mume3d-foliage794"
stage_note: "18 Full replacements, verified source archives. Light stock. Preserve for follow-up on 66px oak density and small-instance reach. No final laptop or continuous zoom validation yet."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-foliage794", "branch": "feat/794-foliage-1226", "started": "2026-12-26T09:29:05Z"}
---

# FEAT.794 — Shire orchard crowns at Full quality and through zoom, starting with the left apple tree
## Goal and scope

The user in Graphics, 2026-12-26. “I particularly do not quite like that free in shire screenshot. On the left side. This was supposed to be the high end shot. And this kind of trees end up everywhere now.”

Judge the foreground orchard group on Full. Start with the mature split trunk and check the same crown problem on other broadleaf trees before any family-wide replacement. Follow the model process, reuse existing sources first. Preserve reading-driven tree choice, seasonal identity, footprint and height.

## Acceptance

- In the existing Shire framing, near leaves read as clusters with gaps and a distinct branch structure. The crown must still read as a fruit tree. Check at player height, on approach and through continuous zoom.
- Check silhouettes, colours and transition distances on Full and Laptop. Compare frame and GPU time, material count and triangles with the baseline on the same hardware. Preserve the laptop budget and verify in a dense stand as well as the orchard.
- No global distance change to disguise a near model. Coordinate any change to mesh.levels or level.bias with Performance.

## Validation

Compare keep/showcase/alpha/img/m1.jpg and candidate c-m1a-shire.jpg, room 1882, orbit 90 0.25 22 at hour 15. Use far_levels_smoke and tree_kit_switch_smoke for model levels. No new captures until requested.

## Decisions and evidence

The Full shot uses orchard cover. Visual match suggests Orchard_Apple_Tree_B, A and C. Confirm the individual placement before changing a model. These pieces lack authored levels. Named fruit trees also use A and B. See storage/graphics-abc-1225/shire.md. The previous broadleaf study FEAT.321 was closed on 2026-12-25. This is a new finding against the showcase.

## Note 2026-12-26

Capture rooms: 1882

## Apple B and broad oak crown trial, 26 Dec

User asked for before and after plus performance, especially laptop. Isolated trial only, no game asset or LOD edit. Two static reviews passed at a134b4d62e33. See <storage>/trees794/{trees.html,portraits.png,lod.md,model/README.md,tree_trial_794.gd}. Forward+ ABBA 36 trees, 240 samples each. Desktop GPU median ms before→after at 1600×1000 with shadows apple 0.924→1.027, broad oak 1.146→1.444, oak LOD1 0.926→1.121. Same desktop at scale .7 without shadows apple 0.488→0.509 (within block drift), LOD1 0.432→0.537. These two are relevant to Laptop. No zero samples. Real laptop request 3b4bd341fd9a pending. Before adoption check mid oak bark, transition to distant oak and Shire zoom. No inference from Bree.

## Shire and foliage trials

User approved prototype appearance for further trial in actual Shire. Check LODs, possible extra close level, real laptop, parallel branches per species and trial for common blurry undergrowth. No adoption yet.

## Graphics trial status, 26 Dec

Still in progress on trial/trees-794. <storage>/trees794/catalog.html has 19 living tree studies. Seven variants prepared for Shire, three undergrowth comparisons prepared separately. Awaiting live captures and ThinkPad bench 3b4bd341fd9a or ff2fc1ab829a. No production changes.

## Full Shire evidence at 2560×1440, 26 Dec

In trial/trees-794 on d8e79d7a0e with scratch <storage>/trees794/shire/bench.patch, room 1882 orbit 90 0.25 22 at 15, road eyes, hobbit. Full settings, shader warm-up disabled after preload exceeded GPU memory. Before and after shots under shire, viewer shire.html, zoom.mp4 96 frames. First run ended during move to 2990 under heavy memory pressure, use 1882 only. Apple B confirmed at (714,948), 413px, trial=true override=false. Actual crown pop at frames 54→55 (~90→87px), oak 73→74 (~145→140px), elm 41→42 and beech 47→48. Witnesses pop.png, oak-pop.png, wood.md. Prefer a lighter related foliage middle level before stock distant model. Scope is trial only, no global thresholds changed. Performance and ThinkPad validation pending.

## Release decision pending comparison

User: “I am not sure at all anymore. I need a comparison, like you did. Have you rendered the trees completelly new?” No adoption authorized. Present original Meshy versus retained wood with replaced near foliage, and separate middle studies. Do not treat the near trial as a newly modelled tree.

## Laptop measurement and middle studies

Actual ThinkPad test, user authorized via laptop session eaaf76e15ae0. AC balanced Intel ARL Forward+ no shadows 1120x700. Static 36-tree stand ABBA, 60 frames/block. <storage>/trees794/t14/timings.json GPU medians apple 6.606→7.271 ms, first oak_mid 3.333→4.064 ms. Full oak adjacent deltas +1.009/+0.950 ms, clocks drifted, ignore pooled. One extra batched draw. No full-game FPS inference. Revised apple_mid 1682 triangles and oak_mid2 1981 triangles reuse near sprays, six offline silhouette checks 95–98% apple, mean 91.46% oak. Those new mids have no in-engine test. Laptop unchanged in production.

## Replacement scope, user decision 26 Dec

User: “I want your trees for sure. Not so sure about he laptop, but we should try?” Then “Not 7, everything your improve, we very likely want to replace the old”. Supersedes trial-only constraint. Prepare improved variants throughout, not limited to seven or the Shire. Preserve source GLBs. Full and Balanced adoption after verification, Laptop separate trial while keeping defaults. Include undergrowth candidates where verified better.

## Review routing

User 26 Dec: use available Claude sessions, for example laptop Claude, for independent reviews. Arch local login limit does not apply to all. Request static reviews before Godot, no laptop game runs.

## Landing priority

User: Oh, land this asap. Ask coordinator for review, the orga session. Requested on coordinator thread and called in volunteered laptop Claude pre-Godot checks.

## Production zoom and counts

9e181d9325. Arch 2560×1440 Forward+, Full kit. storage/trees794/production/shots/shire.png. After first-person paging, orbit-only with reduced texture settings. orbit/shots/zoom73.png to zoom74.png oak retains gaps and tone. zoom62.png to zoom63.png at 66 px oak stays green, visibly loses fine gaps. Whole scene 60-frame means 3,502,286 / 3,339,704 / 3,092,983 primitives at 55/63/95. counts/index.html and count-analysis/notes.md separate the seven-species trial estimates. Follow-up: measure effective middle reach for small instances, refine distant density. Keep Light stock. Targeted Godot 11/12 passed, pre-merge named tree fixture fails, c7a4902474 in nb1226 addresses it. Census issue fixed there by 5e8e6e2c02.

## Landed crowns and Shire triangle counts

Verified origin/main ebccf8b6b4 contains a5a0de913e and shader records 575f29e85f. nr1614 gate passed. Extra far_levels_smoke failed five Beorn farm checks confirmed on main by Orga 252f2bc4a7cd, routed to House Kit. storage/trees794/counts/index.html compares geometry with measured scene totals. Oak 8910/1981/299. Widest trial sample 8/852 near, 446 small instances estimated middle under updated apple switches. Final laptop, 66 px oak density and continuous motion still open.
