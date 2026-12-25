---
id: "PERF.194"
kind: "perf"
status: "done"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
landed: "394de09af9be 2026-12-24"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.194 — Water works out six noises with slopes for its waves: one prepared tiling picture instead
## Goal and scope

Request: the user, 2026-12-22, verbatim, relayed by the session "Shader": "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." The session "Shader", 2026-12-22: "Items 11, 12 and 14 (paving and waves from pictures) come after his answer on item 9." Source: <storage>/topics/shader-audit-1222/findings.md, item 12.
Outcome: room water, rivers and lakes read wave height and slopes from one tiling picture instead of ripples(); the picture changes: it needs the user's look.
Evidence: S/water.gdshaderinc:25-46: flowing() = 2 x ripples() = 6 noises with slopes. water_surface_body:33-34 (water in rooms, on Minimum too) calls it with no fade. ns per pixel on arch's small AMD chip through the audit's glbench (the weak-laptop stand-in; a busy machine, for comparing only): room water 4.42 -> 0.70, river 6.74 -> 2.92, lake 5.13 -> 1.44, at the shore 9.6 -> 3.6; RTX river 0.27 -> 0.13. Sharing the four hashes (old F27) is not worth it: the compiler already does it.
Depends on: PERF.185 (no waves where faded; same files, same picture, first); the user's answer on PERF.181 (the same method).
Constraints: the user's look before landing; textureGrad in per-pixel branches; at most 16 textures a shader (ADR 0293).

Fact and owner: the water's include (water.gdshaderinc).

## Acceptance

- Room water, river, lake and shore views before and after, shown to the user; landed only on the user's word.
- ns per pixel on the weak stand-in before and after.

## Validation

Deep: the views on the laptop (pictures only) and glbench.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: after PERF.185 and the user's answer on PERF.181.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
