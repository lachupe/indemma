---
id: "FIX.673"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.673 — Sea texels of the coast classes show as water through dry rooms (1122 Harlond East Gate, 1365)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request and captured context

Found by the A3 houses worker, 2026-11-27, from the FEAT.271 verifier's words at 1122 ("water showing through the sand floor beside the elven building", ticket-shots/2026-11-26-2004/FEAT.271/1122-close.png). Diagnosis (Opus, read-only, data/world of 11-27): classes.bin marks the whole of x 984-996 within 1122 (CITY) and 1365 (FIELD) as sea (blue, sea_mask set); the ground there is only 0.0-0.3 over sea level. Origin: the Arda coast classes (tools/world_bake.py ~836-847). `clear_footprint_classes` (bake/land_blend.py:54) clears water only under space footprints, never under dry rooms; planes_faces.py ~1819-1827 then keeps the sea texels.

Fix at the source: clear the sea class under every dry-terrain room's own floor, as under spaces (one rule), with a map-wide detector (dry room texels classed sea) as a ratchet to 0.

Capture rooms: 1122 1365
