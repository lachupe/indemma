---
id: "PERF.135"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "33aefbd5db1d 2026-12-17"
stage: "live"
stage_note: "Coordinator \u00b7 identify builder with ticket_review.py attribute PERF.135 --session=ID \u00b7 Coordinator \u00b7 blocked \u00b7 set a verification method and pass condition with task_index.py route"
---

# PERF.135 — Releases bake the Mobile renderer's shaders as well as Forward+
## Goal and scope

Request: the user, 2026-12-17, told that the release bakes only Forward+ while the weak machines run Mobile:
"What? Why? Put it for sure". Then: "Why no mac? Can we do it on github?" and "Can we enable it for more?"
Outcome: a release ships baked shaders for Forward+ and Mobile (Vulkan; Linux and Windows): build.sh exports twice
(Forward+, Mobile) and packer.py joins the Mobile export's baked caches into the code pack. Not here: Metal for macOS
(needs an export on a Mac; a GitHub macOS runner is to be tried) and materials made in code (the baker only sees saved
resources and scenes).
Depends on: none
Constraints: ADR 0269 (revised in part by ADR 0413); ADR 0413.

Fact and owner: new: release.baked_shaders, owner tools/release/packer.py:with_baked.

## Acceptance

- A release build's code pack holds SceneForwardClusteredShaderRD and SceneForwardMobileShaderRD caches; the build
  fails without either.
- A shader cache path baked by both exports holds the same bytes, else the build stops.

## Validation

tests/test_release_packer.py (the join: both sets in, one copy of a shared path, other bytes refused). Deeper: the two
release exports joined on the test machine (job bakemobile1217, <storage>/perf/bake-mobile-1217/).

## Decisions and evidence

- The user, 2026-12-17: bake Mobile too (ADR 0413).
- Why it was missing: Godot 4.7.2's baker bakes only the renderer the exporting editor runs (PERF.39), and build.sh
  exported once, on Forward+.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: perf/bake-mobile-shaders-1217
Implemented: second Mobile export in build.sh, packer.with_baked, the build's check for both sets
Validation: test_release_packer 20 OK; two release exports on the test machine (job bakemobile1217, 2026-12-17):
  Forward+ 610 SceneForwardClusteredShaderRD, Mobile 610 SceneForwardMobileShaderRD, joined with no clash, 1298 baked
  files, 230 MB before compression (Forward+ alone about 154 MB, ADR 0269); each export about 4-7 min
Next action: none (lands with the branch); a GitHub macOS runner trial for Metal is the user's call
Blockers / unverified: a full release build (signing, upload) not run; Metal for macOS not tried
