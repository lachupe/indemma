---
id: "PERF.182"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "see the ticket's acceptance"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "see the ticket"
deep_check: "the Shaders track's laptop batch"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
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

## Note 2026-12-22

2026-12-22 03:00: the coordinator stopped the laptop until the user decides (board b17cf3c7ee45; the user: "I guess we should not test on a laptop much. THis might trigger security concerns."). The laptop GPU numbers this ticket needs (GPU ms per floor at named views, FIX.575's render_probe --mode=igpu method) cannot be taken meanwhile. Until the user decides: judge by static counts after the dead-code cuts (spirv-opt instructions, texture samples, loops, branches per variant: PERF.179's numbers) and the older laptop numbers (FIX.575, 2026-11-20). If the laptop stays closed, a possible stand-in is Mesa's Intel compiler run offline for the laptop's chip (ARL) through its stub GPU, which prints instructions, cycles and spills per shader: it needs a Mesa build with its drm shim, so it is a machine-time cost to weigh, not started.

## Note 2026-12-22

2026-12-22 04:30, the shader audit's result (<storage>/topics/shader-audit-1222/findings.md, 'One version or two?', table.md per shader), recorded by the Shaders track lead at the session Shader's word, against the user's 'May be we need two versions of shaders, if needed': ONE lean version serves both the slow minimal-settings laptops and the big desktops, for every shader. The two pairs we have stay and are right: the outdoor land sampled / sampled_lit, and water with and without its mirror; of the land pair both compile today, which PERF.190 ends. A separate weak version of the room land is not earned: once the rock floor (PERF.181) and paving (PERF.193) are prepared pictures, what Full adds (parallax, scanned pictures) sits behind a uniform and costs the weak machine nothing to draw; it still compiles, inside the 7.4 s of two pipelines. Numbers: the audit's weak stand-in (arch's small AMD chip, glbench, ns per pixel) and the RTX; the Intel laptop's numbers stay open while the laptop takes pictures only. The session Shader tells the user. Next: none unless the user wants two versions; the Intel numbers when the user allows the laptop.

## Closing reason 2026-12-31

Overtaken: the audit of 22 December found that one lean version serves both; no more versions needed.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
