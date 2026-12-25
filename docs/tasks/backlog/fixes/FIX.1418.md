---
id: "FIX.1418"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "see the ticket's acceptance"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "see the ticket"
deep_check: "the Shaders track's laptop batch"
worker_size: "medium"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "a8027fccbe12 2026-12-23"
landed_work: "4fc79a2a1eaa"
review: {"reviewer": "a169527f", "model": "Claude Opus 5.5", "day": "2026-12-22", "sha": "218fdf9e26", "verdict": "land", "check": ["test_release_packer.py", "test_shader_materials.py"], "remaining": "ticket-1 and ticket-3 are proven only after the package's export, by the coordinator: the audit's unpack_spirv.py and match.py on the pck, and a first start with --verbose on Forward+ and Mobile with no cache miss of ours; at the merge rerun tools/shader_materials.py (FEAT.723 removed sky_volumetric) and facts.py table --write", "source": "<storage>/topics/shaders-1221/1418-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "landed": "a8027fccbe12 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1418 — Release 0.3.0 bakes none of our floors, palette or house walls and about 305 copies of the standard material; the release check must fail on a drawn shader missing from the bake
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader" to the Shaders track: "If needed run highest effort levels, if needed ultracode - make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops. May be we need two versions of shaders, if needed. And then put them all together to be warmed up and precompiled properly!"; the session "Shader" (2026-12-22): "make the release check fail when one of our drawn shaders is missing from the
bake". Found by the session "Shader code audit": <storage>/topics/shader-audit-1222/findings.md, A3.
Outcome: the release's baked shaders are ours: every spatial shader file the game draws is baked for Forward+ and Mobile, and the
baked standard materials nobody draws are left out.
Evidence (A3): release 0.3.0's indemma.pck holds 308 Forward+ and 308 Mobile scene shaders, 243 of its 349 MB. Three are ours (the
land's saved ShaderMaterials, src/runtime/world/land_materials/*.tres); 305 are Godot's standard material from imported models'
own materials, of which 49 (Forward+) and 40 (Mobile) were ever created in any cache on the test machine. Godot's shader baker visits
exported Material resources only (editor/export/shader_baker_export_plugin.cpp), never a bare .gdshader, and every other shader of ours
gets its material from ShaderMaterial.new() (27 places), so 54 of 57 are compiled from source on a player's first start.
Change (the audit's proposal, to check): (a) one generated saved ShaderMaterial per spatial shader file of the catalogue (PERF.126's
ShaderCatalogue), with a test that none is missing; (b) the packer drops baked standard materials not in data/render/warm_kinds.json
(packer.py with_baked already rewrites these files).
Depends on: PERF.126 (the catalogue and the held set). Last of the track's shader work ("put them all together"), but its cause is known.
Constraints: ADR 0269 (Forward+ shader baker), ADR 0478; the release is the coordinator's: no export or package by a worker.

Fact and owner: `tools/facts.py who baked` (the packer and the export preset).

## Acceptance

- `scripts/unpack_spirv.py` (audit) on the next pack: every drawn shader file of ours baked for both renderers; the pack grows by our
  shaders (about 40-80 MB); the trim is PERF.189's.
- The release check fails when a drawn shader of ours is missing from the bake (plant one and show it red).
- A first start's verbose log shows no "Shader cache miss" for ours.

## Validation

Fast: the completeness test of the generated materials; a packer test on a fixture. Deep: the coordinator's next package.
After that package's export the coordinator proves ticket-1 and ticket-3: the audit's unpack_spirv.py and match.py on the pck
(ours in SceneForwardClustered and SceneForwardMobile, the sky and the avatar ring in Sky and Canvas), and a first start with
--verbose on Forward+ and on Mobile whose "Shader cache miss" lines (each names only a sha1) match none of match.py's list of
ours. Until then the Changelog line is a claim.

## Decisions and evidence

- 2026-12-22: cause proven by the shader audit (A3). Filed by the Shaders track.
- 2026-12-22: the trim of the standard material's unused bakes (about 196 MB) moved to PERF.189: Python cannot tell which baked
  cache is which material (1418-notes.md section 1); this ticket makes the pack grow by our shaders. Acceptance ticket-1
  rewritten so (the lead, from review r2's A2).

## Note 2026-12-22

Round 1 @ 487a3a090b: (a) data/render/shader_materials + tools/shader_materials.py, (c) packer.unbaked; (b) not buildable in Python (cache name = sha1 of compiled code), options in <storage>/topics/shaders-1221/1418-notes.md

## Note 2026-12-22

2026-12-22 06:30 (the lead, the user asleep): round 1 @ 487a3a090b builds (a) one generated saved ShaderMaterial per shader file (data/render/shader_materials/, tools/shader_materials.py, tests/test_shader_materials.py; land_materials/ folded in) and (c) packer.unbaked(): the build stops when a shader file of ours has no exported saved material or a renderer's caches are missing (fixture test). Part (b), dropping the unused standard-material bakes, is split to PERF.189: a cache file is named by the sha1 of compiled code, so the packer cannot map it to a material without guessing, and arch created 49 standard shader versions against 36 held keys (unexplained). Shipping every standard bake as today risks nothing; a wrong trim would make a player compile on first sight. So this ticket's acceptance line 'the pack about 196 MB smaller' moves to PERF.189; the pack grows by our ~58 shaders instead. Lands after PERF.126 (based on its tip).

## Note 2026-12-22

2026-12-22 04:20 (the lead): review r1 (fresh Opus high) LAND AFTER FIXES; all four findings fixed in 218fdf9e26 (facts rows, baker failure lines stop the build, one Python shader-file rule, a stale regex). Stage set back from handed-over to in-progress: the branch sits on PERF.126's unlanded tip c959eaa689 and must not land before PERF.126. PLEASE LAND follows PERF.126's landing, after a rebase and tools/shader_materials.py rerun (FEAT.723 removed a shader; the tree test names any left-over material).

## Independent review 2026-12-22 · 218fdf9e26 · a169527f

- reviewer: a169527f
- model: Claude Opus 5.5
- day: 2026-12-22
- sha: 218fdf9e26
- verdict: land
- check: test_release_packer.py, test_shader_materials.py
- remaining: ticket-1 and ticket-3 are proven only after the package's export, by the coordinator: the audit's unpack_spirv.py and match.py on the pck, and a first start with --verbose on Forward+ and Mobile with no cache miss of ours; at the merge rerun tools/shader_materials.py (FEAT.723 removed sky_volumetric) and facts.py table --write
- source: <storage>/topics/shaders-1221/1418-review-r2.md
- recorded_by: 6046e22c-8cfd-419c-b4c0-1a2dccc455f2

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
