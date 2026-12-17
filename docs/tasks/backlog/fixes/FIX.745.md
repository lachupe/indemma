---
id: "FIX.745"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.745 — tools/blender/meshy_finish.py defaults to flat shading and 256 px textures; the house rule is smooth at 1024 px (tools/meshy/family.json)
## Goal and scope

`tools/blender/meshy_finish.py` defaults to `--texture 256` and flat faces (its `--smooth` is opt-in, lines 31-32), the
dropped Standout 7 look. The user's standing rule: bodies and models are finished smooth at 1024 px, as every `finish`
command in `tools/meshy/family.json` already passes (`--smooth --texture 1024`). A run that forgets the flags makes a flat,
blurred model. Owned path: tools/blender/meshy_finish.py (and its docstring), plus any caller that relies on the old
default.

## Acceptance

- Without flags, meshy_finish.py keeps smooth normals and caps textures at 1024 px; flat or smaller textures only by an
  explicit flag.
- The docstring no longer describes the Standout 7 look as the target.

## Validation

A unit test of the argument defaults; the plain quick gate.

Named checks: a new test: test_meshy_finish_defaults.py (to be written by the fix: meshy_finish.py without flags keeps smooth normals and a 1024 px texture cap).

## Decisions and evidence

- Found by the pre-public audit's skill review, 2026-11-30; filed by the Asset reshaping session on the Laptop
  Coordinator's word. The rule is in skill indemma-fix-models (branch docs/rules-from-memory).

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: nothing
Validation: none
Next action: change the two defaults and the docstring
Blockers / unverified: none
