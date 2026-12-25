---
id: "FEAT.568"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.568 — Start smokes on software drivers and on the CI Mac
## Goal and scope

The game starts to a first world frame on Minimum under a software Vulkan driver (Mobile) and a software OpenGL driver
(Compatibility) in the gate, and on the CI Mac in the release workflow (`.github/workflows/release.yml`), each run keeping its
start record. Finds shaders that fail to compile or bind on a strict driver; says nothing about speed.

Fact and owner: none; a test.

From the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, section 10, ticket T5); goal row "Old GPUs" in docs/plan/goals.md; the lowest bar is ADR 0292.

## Acceptance

- A shader that fails to compile on either software driver fails the smoke with the shader's name.
- The release workflow's Mac job uploads a start record whose last stage is "clean".
- A missing software driver is "not run" (exit 75), never a pass.

## Validation

The smokes themselves on the test machine (lavapipe, llvmpipe); one release workflow dry run.

## Decisions and evidence

- The CI Mac is Apple Silicon (`macos-15`): it proves a Metal start, not the Intel and AMD bar machine.
- The part on the CI Mac needs FEAT.567's record; the software-driver smokes do not.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing; filed from the plan's draft text
Validation: none
Next action: check lavapipe and llvmpipe are installed on the test machine, then the two smokes
Blockers / unverified: none for the software drivers

## Dependency taken from this record's own text, the CI Mac part (2026-12-25)

Depends on: FEAT.567
