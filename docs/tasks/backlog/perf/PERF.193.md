---
id: "PERF.193"
kind: "perf"
status: "open"
priority: "P0"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
---

# PERF.193 — Paving builds whole stones again and again for one pixel: streets and cobbled roads from prepared pictures
## Goal and scope

Request: the user, 2026-12-22, verbatim, relayed by the session "Shader": "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." The session "Shader", 2026-12-22: "Items 11, 12 and 14 (paving and waves from pictures) come after his answer on item 9." Source: <storage>/topics/shader-audit-1222/findings.md, items 11 and 14.
Outcome: streets (room land) and outdoor cobbled roads read slope, height and colour from prepared pictures per paving kind instead of building each stone per pixel. The picture changes: it needs the user's look.
Evidence: S/road_stones.gdshaderinc:387-404: a look builds the stone 7 times (itself, 2 for the slope, 4 for shade). Outdoors near the camera (world_terrain_sampled_body:189) two looks plus up to 16 parallax steps (line 454) = up to 30 stones for one pixel. ns per pixel on arch's small AMD chip through the audit's glbench (the weak-laptop stand-in; a busy machine, for comparing only): street room 18.5, from map height 24.6; RTX: street with Fine ground 2.62, outdoor cobbled road 4.62 (9.6 ms at 1080p if it filled the picture). With pictures: street 4.2 weak, 0.27 RTX; outdoor road 1.25 RTX (3-step parallax). Price: 16 to 18 pictures of 1024 px, about 25 MB compressed. A first step without pictures (F17, 2 taps instead of 6) gives the same picture only beyond 0.14 to 0.19 units a pixel (a camera 110 to 160 units away). The scene feeds the outdoor road made-up tables (all 1.0) and loses the stones' colour.
Depends on: the user's answer on PERF.181 (the rock floor from one prepared picture, the audit's item 9): the same method.
Constraints: the user's look before landing; no texture() with implicit derivatives inside a per-pixel branch (textureGrad); at most 16 textures a shader (ADR 0293).

Fact and owner: the paving's include (road_stones.gdshaderinc) and its texture arrays.

## Acceptance

- Street and outdoor cobbled road views before and after, shown to the user; landed only on the user's word.
- ns per pixel on the weak stand-in and RTX before and after.

## Validation

Deep: the views on the laptop (pictures only) and glbench.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: wait for the user's answer on PERF.181.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.

## Note 2026-12-23

The user, 2026-12-23, to the session Shader: "The ground shader is far too big, and almost everything it calculates could be prepared offline. Well, do it then, this is prio 0", and "Land ALL of improvements this kind!" (so no look before landing). Widened to every calculated floor material: setts, flags, cobbles, dwarven tiles and marble, broken paving, planks, rushes, gravel, earth. Part 1 of PERF.214.
