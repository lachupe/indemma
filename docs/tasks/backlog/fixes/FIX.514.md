---
id: "FIX.514"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/ui-batch-1129"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.514 — Off-screen captures show the data collection program dialog over the middle of every picture
## Goal and scope

Every off-screen capture (tools/render_capture_set.sh, tools/world_capture.gd under Xvfb) taken on arch on 2026-11-14 at main
594d0d6e0 shows the "Data collection program" dialog (FEAT.281, b971d7875) over the middle of the picture, where the room
looked at stands: FindsShare.offer_on_start is true for any display but "headless", and a capture's user dir has no
install.cfg with `share/asked`. Found by the map-edit worker for MAPEDIT.448-480 (pictures in sibling storage
m448-cap/). Owned paths: src/runtime/features/finds_share.gd (or the capture tools' start).

## Acceptance

- No capture, probe or smoke run under Xvfb or with --script shows the dialog; a player's first start still does.
- A check that forbids it (a capture's start with no install.cfg offers nothing).

## Validation

One world_capture of any room shows no dialog; tests/finds_share_smoke.gd; the plain quick gate.

## Decisions and evidence

None yet.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: offer the program only in the game's own start (not a --script run), or let the capture tools mark the offer answered
Blockers / unverified: none

### 2026-11-29: fixed on main, the duplicate guard removed (ui-batch-1129)

The banner's start path was closed in f7fad5b9e (FindsShare.offer_on_start false under any `--script` main loop),
which predates the ticket's 594d0d6e0 note; tools/world_capture.gd, where it was seen, is gone (every capture now
goes through capture_console.gd under --script). Checked: an off-screen hud_capture with a fresh user:// that has
no share/install.cfg shows no banner (storage/ui-batch-1129/FIX.514-fresh-user-dir.png). The other ways it opens
are asked for: `#createticket` while out of the program (queue_request), the menu entry, and the capture console's
`#open program`. verify_capture.sh still wrote an "asked" install.cfg into its run as a second guard; that is
deleted, so the one rule is offer_on_start (tests/finds_share_smoke.gd).
Closed 2026-11-29 on the user's word ("Close the records"). Landed 89ffa12cb (fix/ui-batch-1129); evidence in this record's handoff and storage/ui-batch-1129/; its named smokes pass on main 751b0fca4.
