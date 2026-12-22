---
id: "FEAT.63"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets/tools"
legacy_id: "FEAT.29 (dressing branch, 2026-10-14; renumbered 63 on landing)"
owner: "unassigned"
source: "User request in conversation, 2026-10-14"
closed: "2026-10-29"
---

# FEAT.63 — Tripo P2.0 support in tools/tripo/tripo.py
## Goal and scope

The user, 2026-10-14, after Tripo's P2.0 announcement (released 2026-09-21): add support for it. Teach
`tools/tripo/tripo.py` (`docs/tripo.md`) the new model and the operations around it:

- P2.0 generation (text, picture, multi-view): native quad-dominant meshes (up to ~25k quads / ~50k
  triangles), semantic parts (clothing and armour separate), several versions per prompt.
- Quad output arrives as FBX only (glTF stores no quads): the finishing (`meshy_finish.py`, `fit_box.py`)
  must import FBX, or the tool asks for triangles.
- Mesh Edit: regenerate one region (e.g. the hands as closed fists with a hole for the grip) and keep the rest.
- Mesh segmentation v2 (beta, `v2.0-20260430`) and Mesh Complete; Smart UV; retopology.
- Upload a mesh we did not make (GLB/FBX/OBJ, file token or URL) for segmentation, and for rigging if
  Tripo now allows it: `docs/tripo.md` says the v2 upload took pictures only.
- The newer v3 API (`openapi.tripo3d.com/v3`), which answered "Invalid API key" to our key on
  2026-10-06; the new features may live only there.

Feeds FEAT.62 (dressing: garments as separate parts) and the weapon grip (fists by Mesh Edit).

## Acceptance

- `tripo.py` steps for P2 generation, Mesh Edit, segmentation, Mesh Complete, Smart UV and upload, each
  with `--dry`, logged to `tasks.jsonl` with its credits like the existing steps.
- `docs/tripo.md` updated: version strings, prices, what our key reaches, gotchas.
- The cost said and confirmed before every paid step (standing rule); P1 stays the default for props.

## Validation

First a free check: well-formed requests against an empty or low wallet answer 2010 (not enough credit)
when valid, their own error when not (the method in `docs/tripo.md`). Then one priced trial chosen with
the user: e.g. one armoured figure in P2 against P1, parts split, Mesh Edit on its hands.

## Decisions and evidence

- Sources: VoxelMatters on P2.0; Tripo Developers, Mesh Segmentation and ComfyUI nodes (version strings);
  RuntimeWire on parts. Tripo's own blog refused automated fetches.
- Unknown: P2's version string and price on our API (a reseller lists 200 of its own credits per
  generation); whether the parts hold up beyond Tripo's demos. 65 credits were left on 2026-10-06.
- P2 adds no finger bones; rig versions seen are v1.0-20240301 and v2.0-20250506.

## Finger bones and hands (added 2026-10-14, the user's yes)

Neither Tripo's nor Meshy's rig has finger bones (the Tripo Ranger: 23 bones), so hands stay as
modelled and an open hand lets the weapon lie loose. P2.0 announces no rigging change; check it
cheaply: rig-check is free, a rig 25 credits, on one P2 figure.

- Mesh Edit on the hands: regenerate only the hands, either as closed fists with a hole for the grip
  (no fingers needed) or with separated, slightly spread fingers, the input any rigger needs to give
  each finger a bone (FEAT.64 does the rigging on the UAL skeleton).
- Acceptance: one figure's hands re-made without changing the rest; in the weapon lineup the fist
  closes on the grip, or the fingers come apart cleanly for rigging.

## Handoff / resume

Updated: 2026-10-14
Commit: branch `claude/feat-dressing-task` (this record only)
Implemented: nothing
Validation: none
Next action: the free access check
Blockers / unverified: v3 API key access; prices
Proposed TODO / changelog text: none until built
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; Tripo v2 shut down; v3 landed (cf501c064)
