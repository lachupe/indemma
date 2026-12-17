---
id: "FEAT.276"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.276 — S5 Instance icons and miniatures built from the reading's parts (several huts, pen, palisade, ruins), not one stock model

## Goal and scope

S5 Instance icons and miniatures from the reading's parts. An instance's icon/miniature shows what its reading says (several huts, pen, palisade, ruins), not one stock model. Evidence: 12998 In Front of a Palisade: the icon shows just one hut where the words describe a camp (several crude huts round a circle, animal pen, chieftain's quarters); 12780 needs a better instance icon (holly thicket).

## Acceptance

- Icon/miniature composed from the reading parts; 12998 shows several huts round a circle and a pen.
- Count of instances whose reading lists more than one part but whose icon is one model: before -> 0.

## Validation

Census over readings_instances parts vs icon models, `tools/quick_gate.sh`.

## Decisions and evidence

Related: FIX.484, FIX.483, FEAT.274. Source: HANDOVER-2026-11-13, S5.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: count multi-part readings drawn as one model
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main
