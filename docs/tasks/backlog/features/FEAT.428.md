---
id: "FEAT.428"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.428 — Asset atlas: a picture for every installed piece, so a scene picture can be matched against our models
## Goal and scope

The user, 2026-11-30: "Will our asset library work to match new vision image vs old assets?" `tools/asset_find.py` finds installed pieces by name, kit and `what` (and `--deep` their prompts) and shows the source picture of each hit, but only pieces whose thing record links a picture have one (2 of 11 "table" hits). Give every installed piece of data/props/imported_pieces.json a picture: its library picture where a thing record links it, else an off-screen render (tools/blender/render_views.py, quarter view, small) kept under the store, so `asset_find.py --sheet` shows every candidate beside a scene picture. Owned: tools/asset_find.py, a render step for missing pictures.

## Acceptance

- `asset_find.py WORD --sheet OUT` shows a picture for every hit.
- New installs (tools/meshy_kit/install.py) get their picture without a second step.
- Renders live outside git (store or keep), named in no committed file by a machine path.

## Validation

A run over all ~930 pieces (Blender headless at the machine's NICE); a spot check of 20 sheets; the plain gate.

## Decisions and evidence

Skill indemma-curate-rooms step 5 (reuse first) depends on it. Today the Blue Mountains' 42 props have pictures and prompts in their thing records (data/things/prop/bm-*.json).

## Handoff / resume

Updated: 2026-11-30 Europe
Commit: feat/bm-props2-285 @ 66dbdcad2 (asset_find.py, skill indemma-curate-rooms)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: decide where the renders live (store pack vs keep), then batch-render the pieces without a picture
Blockers / unverified: none
