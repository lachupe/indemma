---
id: "PERF.185"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
topic_plan: "docs/plan/shader-track.md"
verification: {"measurement": "ns per pixel before and after on the weak stand-in and the RTX (the audit's glbench); pixel difference 0 at the water views the worker names; instruction counts by count_ref.py"}
fast_check: "shader_compile_smoke on the three renderers; count_ref.py --compare"
deep_check: "the pixel-difference views and glbench"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "71c6da012e96 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.185 — Water works out its waves where they are faded to nothing: far water and the shore's broken line
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader": "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." Found by the session "Shader code audit" (<storage>/topics/shader-audit-1222/findings.md, items 8 and 12); filed by the Shaders track.
Outcome: water draws its waves only where they reach the picture: no ripples where `near_fade` is 0 (beyond about 70 m), and the
shore's `broken` noise only inside the 0.2 m shore band. The same pictures.
Evidence (audit, weak = arch's small AMD chip, ns per pixel; RTX 3060 Ti): S/water.gdshaderinc:25-46 flowing() = 2 x ripples() = 6
noises with slopes; water_reach_body:94-95 calls it twice at any distance although `near_fade` (line 93) multiplies all of it by 0
beyond 70 m; water_surface_body:33-34 the same in every wet room, on Minimum too. Without the waves: river 9.56 -> 3.59, from map
height 7.66 -> 2.01, room water 4.42 -> 0.70, open sea 5.69 -> 2.12 weak; RTX river 0.27 -> 0.13. The last lines of
water_reach_body work out `broken` (1 noise) for every pixel, used only in the shore band.
Excluded: waves from one prepared tiling picture (the audit's 8b): a look change, a later ticket with the user's look.
Constraints: no look change; one noise and hash; no new variant; no implicit derivative moved into a branch that changes its value.

Fact and owner: the water shaders' owner (`tools/facts.py who water`).

## Acceptance

- Waves and `broken` are skipped where their weight is 0, by a branch on a value that is uniform enough not to cost more than it saves
  (measured).
- The same pictures: a river near and far, open sea, room water, a shore, before and after, pixel difference 0.
- Weak-chip and RTX ns per pixel before and after (the audit's glbench), and the water pipelines' compile time.

## Validation

Fast: shader_compile_smoke; the audit's samepic.py on its water scenes. Deep: the pixel diffs above in the track's picture batch.

## Decisions and evidence

- 2026-12-22: filed from the audit by the Shaders track; same picture by construction, to be proven.

## Handoff / resume

Updated: 2026-12-22
Next action: a worker of the Shaders track.
Blockers / unverified: none

## Note 2026-12-22

Fresh review r1 (Opus, high effort; storage topics/shaders-1221/185-review-r1.md): LAND AFTER FIXES. F1 (high): in water_surface_body the branch put chop's 1.6 multiply inside the if and slope's 0.07 multiply after it, a constant chain a GPU compiler may fold on main; ordinary room water (open_sea 0) could change in the last bit. Fix: chop and slope in one block as on main. The reach is safe (swell scale 0.25 is a power of two, chop's next multiply varies). F2/F4/F5 (kit): sign-of-zero count fixed, a second verdict line for sign-only NORMAL differences at skipped pixels, 8 control pairs, dumps in batches (peak disk under 1 GB). F3: a signed zero in NORMAL cannot change a game pixel (every reader traced). F6: trailers at hand-over. F7: the surface skip pays only on a see-through sea room's WaterSeen sheet; the audit's 'room water 4.42 -> 0.70' is not this change's gain; the worker looks for one such room or 'none'. F8: view 33 (103969 from above, orbit 0/0.8/21) appended to the capture list A before any run. Fix round sent to the worker 04:40; no Godot, no GPU by the worker.

## Note 2026-12-22

Fix round @ 0433c405c9 (one commit on 3841e59e88): F1 applied exactly as the review's code (chop and slope in one block; the reach unchanged, safe by the review's reading). Kit: cmp.py count fixed, an F2-rule verdict line, 8 control files, run_kit.sh in batches (peak disk about 512 MB). F7: room 110683 (Shallow Gulf, Grey Havens) takes the surface skip path: see-through floor over the Sunken Wreck 110719 (layout_hand space:shallow-gulf, below seen), sea look in the world frame. View 34 (110683, orbit 0/0.8/21) added to capture list A, before any run. Compile time: no tool times the four water pipelines in Godot; the proxy is glbench's link ms (GL driver, caches off), to be stated at hand-over.

## Note 2026-12-22

2026-12-22 05:30, lead: glbench at 1280x720, 20 draws, caches off. The inputs were remade from 0433c405c9 and checked identical. Weak chip, ns per pixel, main -> branch: river far, every pixel faded: 7.66 -> 3.73 (-51 %), with SSR 7.75 -> 4.06. Room sea (open_sea 1): 5.57 -> 1.73 (-69 %), with SSR 5.63 -> 1.80. Near river, lake and sea, and room water with open_sea 0, are unchanged (9.12/9.14, 7.49/7.53, 5.69/5.69, 4.42/4.43): the branch costs nothing where nothing is skipped. RTX: river far 0.23 -> 0.12, room sea 0.16 -> 0.06, the rest unchanged. Compile proxy (GL link, caches off, 12 programs): within noise (weak 2.1 vs 3.2 s, RTX 4.3 vs 4.2 s; one program varies 50-700 ms between runs). Files: <storage>/topics/shaders-1221/185/bench_weak.jsonl and bench_nv.jsonl. The same picture is judged by the track's rule (docs/plan/shader-track.md, 'The same picture with a branch', the session Shader's threshold of 2026-12-22): the weak kit found the skip class exact; views 24-34 of run D come after the 13:00 bake.

## Note 2026-12-22

2026-12-22 05:43, lead: count_ref, main bce1b9c746 -> 0433c405c9. Instructions left after spirv-opt: water_reach 3,831 -> 3,847, water_reach_ssr 4,072 -> 4,089, water_surface 1,660 -> 1,675, water_surface_ssr 1,899 -> 1,914 (+0.4-0.9 %, the branches). No texture read added; the other 56 shaders are unchanged. The compile cost is the same: the gated code is still compiled and only skipped at draw. File: <storage>/topics/shaders-1221/185/counts.md.

## Verification 2026-12-23: failed

The landing 5e8290b9a6e2 names it in a `Fixes:` trailer, but its rooms (110683) printed the same before and after the package (tools/room_changes.py show PERF.185): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23: the failed verification above is void

FIX.1571: the room check counted landings that baked nothing, so 'Verification 2026-12-23: failed' says nothing about this ticket.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
