---
id: "FIX.1415"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The land shows ground texture when the view opens, on the desktop and the laptop"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "land bake smoke"
deep_check: "land bake log times and one laptop capture batch"
---

# FIX.1415 — The land stays a flat blur for minutes: its detail waits for every other compile, and the only stand-in is 2 units a texel
## Goal and scope

Request: the user, 2026-12-22: "I have the feeling we lost quite some quality of the terrain that we previously had. Many terrains look rather weak and bleak." The user, 2026-12-17, at 5702: "Something happened to the background textures, i mean the land textures - they are just gone"; at 5615: "looks like it is going to load soon, but it never does" (FIX.1242).
Outcome: the land has its ground detail when the view opens and keeps it while walking and after a jump, on every preset and renderer that draws near levels. The stand-in under it reads as ground, never as flat colour.
Excluded: light, tone mapping and haze (FEAT.712).
Depends on: FIX.1242 (the 2026-12-19 fallback detail); the waits of the shader warm-up (Shaders track, step 3): the same quiet rule holds both.
Constraints: ADR 0293 (16 texture inputs); ADR 0419; one owner of the land's look (ADR 0212). No second full land shader on screen.

Fact and owner: `tools/facts.py who land_bake` (src/runtime/world/land_bake.gd)

## Acceptance

- Test machine and the laptop: from the view's opening to all near levels drawn, and after a jump to a new place, measured and recorded; the target is agreed with the user from the first measurement.
- The land bake's shaders are compiled with the warm-up's set, before the view opens; they do not wait behind other compiles.
- 5702 and 1882 at play distance show ground texture in the first picture taken after the view opens.
- Failure case to check: a picture taken before the near levels are drawn must not look like flat colour.

Capture rooms: 5702, 1882, 2226

## Validation

The land bake's own log lines (waited, compiled, all baked) before and after; one capture batch on the laptop.

## Decisions and evidence

Read and compared 2026-12-22; no new run was made.

- Until 2026-12-08/10 the land drew its full shader wherever no level was ready. 8551323e46 and 54c1ad001d removed that shader; since then the stand-in is the shipped far levels, 2 units a texel at the finest.
- LandBake.warm_step() starts only when WorkerClock.compiled() says that no worker is in a long run: it waits behind the warm-up's compiles and other long work on the same threads.
- Laptop, Mobile, cold start, 2026-12-21 (<storage>/topics/aa706/laptop-mobile/run/godot.log): waited 193 s for other compiles, own shaders compiled in 144 s, then the levels filled in 495 s, 89 s and 670 s (tiles restarted by the capture's jumps are in these times). Test machine, Forward+: waited 15-33 s, compiled in 4-19 s, filled mostly in 2-8 s, some 20-42 s and one 158 s.
- The user's picture at 5702 of 2026-12-17 shows the stand-in: ground with no texture at all around the figure.
- FIX.1242 (2026-12-19) gave the stand-in near detail; it did not shorten the wait. Whether it covers play distance is not checked.
- The same Shire farm, 2026-11-24 against 2026-12-21, once the levels are drawn: the ground pictures are all there. What differs then is light and haze.
- Pictures: <storage>/topics/shaders-1221/terrain/.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: none
Implemented: nothing
Validation: none
Next action: decide with the warm-up's waits how the land bake's shaders join the held set; then the fill time on Mobile
Blockers / unverified: which preset and renderer the user played on when the land looked bleak
