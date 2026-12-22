---
id: "PERF.182"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "see the ticket's acceptance"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "see the ticket"
deep_check: "the Shaders track's laptop batch"
---

# PERF.182 — Lean and full versions of a shader where the numbers earn them: one source, a define, chosen by the preset, only the chosen one warmed
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader" to the Shaders track: "If needed run highest effort levels, if needed ultracode - make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops. May be we need two versions of shaders, if needed. And then put them all together to be warmed up and precompiled properly!"
Outcome: where the numbers of the shader audit (<storage>/topics/shader-audit-1222/) show a shader too slow on minimal-settings laptops
but worth its cost on desktops, it gets a lean and a full version from ONE source, chosen by a define; the preset chooses it as an ADR
0478 feature (FeatureGroups), and only the chosen version is warmed and drawn. No second copy of any code.
Depends on: the audit's numbers on the laptop and the desktop; the dead-code cuts first (they may make a version unnecessary).
Candidates to judge by number, never by guess: floors (terrain, terrain_land), the sampled lands, house walls (PERF.183 has its own).
Constraints: ADR 0478 (one list, features); no look change in the full version; the lean version's looks shown to the user.

Fact and owner: FeatureGroups (src/runtime/render/feature_groups.gd) for the choice; each shader's owner for its define.

## Acceptance

- For each shader judged: the numbers (GPU ms at a named view on the laptop and the desktop, compile time, pipelines) and the verdict
  (one version or two) written in the ticket.
- Each two-version shader: one file, a define, a feature group the preset picks, warm_pick_smoke proving only the chosen one is held.

## Validation

Fast: warm_pick_smoke, shader_compile_smoke. Deep: the laptop batch with both versions.

## Decisions and evidence

- 2026-12-22: the user's words above; "only where the audit's numbers earn them" (session "Shader"). Filed by the Shaders track.
