---
id: "FEAT.690"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House Kit"
verification: {"test": "A repeatable local report identifies building, room, side and measured discrepancy for missing or duplicate wall spans, obstructed openings, unsupported bases, detached roofs and return-state changes."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Inject one broken sample per rule plus valid split, open and elevated controls."
deep_check: "Run against the existing Bree export and compare findings with whole-room captures at the same camera. Flag unmeasured geometry separately."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit"]
stage: "in-progress"
branch: "fix/house-release-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "Main a6577f6e0f includes measured footings, threshold alignment, shared partition visibility, sealed plot slabs and validated roof grouping. Verify against post-bake data and original room views. Full coverage and legacy fallback checks remain open."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "House Kit", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "fix/house-release-1221", "started": "2026-12-21T01:26:06Z"}
---

# FEAT.690 — Audit generated house geometry and transitions before city review
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Audit generated house geometry and transitions before city review. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FEAT.633, expand alongside each step. Cases include MAPEDIT.1478–1481 and 1485.
Capture rooms: 117690, 117078, 117710

Fact and owner: Read side.stretch_owner and building.one_house from their current owners. No new geometry decisions.

## Acceptance

- A repeatable local report identifies building, room, side and measured discrepancy for missing or duplicate wall spans, obstructed openings, unsupported bases, detached roofs and return-state changes.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Run tests/test_bree_crowns.py and tests/test_house_plan_audit.py against the current export.

Fast check — Inject one broken sample per rule plus valid split, open and elevated controls.

Deep check — Run against the existing Bree export and compare findings with whole-room captures at the same camera. Flag unmeasured geometry separately.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

2026-12-20 local prototype. 4f5f420325 checks 49 plans, 60 members and 69 exit faces over 58 ways. Four model entrances still need scene inspection. 28a7daef3d adds tools/bree_houses_probe.gd. On the local map 13 visits passed 98 checks. These compare paired thresholds, leaf counts, selected header contact and roof return states. They do not prove triangle clearance, all foundations or visual acceptance.

2026-12-20 engine work, local prototype. 808bff2733 extends the scene checks to 18 visits and 231 checks. 55d6480734 adds offline game command checks across active frames. Four round trips passed 225 checks on the prototype. The test checks leaf motion and movement blocking, not every possible obstacle in a swept volume.

2026-12-20 local engine prototype. At 8947211855 the 18-visit probe passed 437 checks including shifted and overlapping plans, read-only wall measurements, measured roof seat, closed and open gate and return. The offline passage probe also tests stale model apertures and actual visible leaf geometry. Four remote or model openings remain outside the record audit.

2026-12-20 local prototype. Use additional entries --entry=120219:north --entry=117652:east --entry=117699:south for the tower, shop and barracks. Open passages check movement both ways and return, empty leaf ownership, wall intervals and nearby individual meshes. All seven passed 435 checks at 66bf3f9443, alongside 437 scene checks and 46 architecture checks. Grand Hall is the outstanding model-owned crossing.

2026-12-20 local prototype f3a577b0b0 adds a visible wall assertion for walled open passages. Seven offline trips passed 441 checks and 18 scene visits passed 437. Architecture passed 46. See storage/house-storey.log, bree-storeycheck.log and house-storey-architecture.log. The final eight pictures in storage/bree-storey1 were inspected.

2026-12-20 local prototype, pending review. e96c8450d3 adds the doors of approaches and uses the actual plot centre and dimensions. On installed data 65 ways include nine approach doors. There are three failures across two ways and six unmeasured model or remote ways. The fractional inn frontage disagrees by 5.32 m. The courtyard door lacks a leaf and its opposing centres differ by 48 m east and 16 m north. Repeat after data regeneration.

2026-12-20, local prototype a7ed1c322c. The optional --all-plans sweep in tools/bree_houses_probe.gd visits every accepted room. Installed world passed 2884 checks across 74 visits after new panel, bed, frame and floor checks. Cooked courtyard and visual review remain separate.

2026-12-20, regenerated prototype only. Second bake bree-fit-1220 passed. Static audit on that folder found zero centre issues across 65 ways. The final client visited 74 views including every plan room, 2905 checks clean. The previous world failed by 16 m at 117670 north. See the prototype checkpoint in the track.

## Handoff / resume

Keep open for visual verification, independent review and the user’s prototype check. See the [walkthrough](../../../plan/house-kit-track.md#bree-overnight-work-2026-12-20).
