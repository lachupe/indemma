---
id: "FIX.644"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "470966baa114 2026-12-11 terrain_smoke"
closed: "2026-12-12"
---

# FIX.644 — terrain_smoke hangs early in its checks under a renderer (killed at 900 s, no shot reached)
## Goal and scope

Found by the Emyn-nu-Fuin session on 2026-11-25 while moving screenshot tests onto the capture console (FEAT.355): with a renderer (GPU --capture), the test fails on main before any shot; headless it passes. So its picture capture cannot be proven or moved to the console until this is fixed.

## Acceptance

- The test passes under a renderer as it does headless.
- Its --capture then goes through the console (FEAT.355).

## Validation

The test with --capture on the GPU; quick gate.

## Decisions and evidence

Not yet traced. The census is in FEAT.355's record.

## Handoff / resume

Updated: 2026-11-25 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: reproduce under a renderer
Blockers / unverified: none
