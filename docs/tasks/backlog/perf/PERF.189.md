---
id: "PERF.189"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
---

# PERF.189 — The release ships about 305 baked standard materials nobody draws (about 196 MB): ship only the drawn ones, exactly
## Goal and scope

Request: the user, 2026-12-22, verbatim, relayed by the session "Shader": "make sure you eradicate silly, stupid, unnecessary and slow
things out of our shaders ... And then put them all together to be warmed up and precompiled properly!" Split from FIX.1418 (part b) by
the Shaders track lead, 2026-12-22: FIX.1418 lands our own shaders' bake and the release check; this ticket trims what is not drawn.
Outcome: the release pack holds the baked standard materials the game draws and no others (release 0.3.0: 305 per renderer, 243 of
349 MB with ours; never created on arch: about 196 MB), without any drawn one losing its bake.
Evidence (FIX.1418's worker, <storage>/topics/shaders-1221/1418-notes.md): the baker visits data/render/material_kinds/ (358 saved
standard materials, shipped for the baker) and the imported models' own materials; a baked cache file is named by Godot's sha1 over
the compiled code (shader_rd.cpp:560), so the packer cannot tell which material a cache came from. 16 of the 36 standard keys in
data/render/warm_kinds.json have no saved kind. Arch created 49 standard shader versions on Forward+ and 40 on Mobile (shader audit
A3), more than the 36 held keys: explain that gap first, or a trim drops a drawn one.
Options (none chosen): (i) a bake-only export (resources filter) per renderer of exactly the held kinds, the full export with the baker
off, the packer shipping only those caches; (ii) a GPU run per renderer that warms the held set into an empty shader cache, its files
the packer's keep list; (iii) material_kinds/ generated from the held set's standard keys (the 16 missing saved first), so the baker
visits only what is drawn.
Depends on: FIX.1418 (lands first), PERF.126 (the held set complete: census 0 unheld).
Constraints: ADR 0269, ADR 0413, ADR 0478; no drawn material may lose its bake (a first-draw compile is what the track removes).

Fact and owner: the packer and the export preset (`tools/facts.py who baked`).

## Acceptance

- The 49/36 gap explained with the list of shader versions created at runtime per renderer.
- The next pack holds every drawn standard material's bake for both renderers and none other; about 196 MB smaller.
- A first start on each renderer with --verbose shows no "Shader cache miss" for any standard material in a Bree walk.

## Validation

Fast: a packer fixture test. Deep: the coordinator's next package plus one verbose start per renderer.

## Decisions and evidence

- 2026-12-22: split from FIX.1418 by the Shaders track lead (the night; the user asleep): shipping every standard bake as today risks
  nothing, a wrong trim makes a player compile on first sight.
\n## Handoff / resume\n\nUpdated: 2026-12-22\nNext action: explain the 49/36 gap (a read of the warm-up's std: keys against the caches arch created).\nBlockers / unverified: none\n