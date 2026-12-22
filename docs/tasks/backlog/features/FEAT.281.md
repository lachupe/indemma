---
id: "FEAT.281"
kind: "feature"
status: "done"
priority: "P1"
area: "client/hud"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.281 — Data collection program: a one-time 'please participate' banner for everyone not yet in it, then an entry in the menu
## Goal and scope

The user, 2026-11-14: "We need 'please, participate in our data collection program' banner for everyone who is not yet in the program, once. Then clickable in the menu."

Today the share setting ("Share what I find", FEAT.125 stage 2, src/runtime/features/finds_share.gd) is off by default and only in
Settings. Add a one-time banner for every player who is not in the program (sharing off and never asked): what is sent (map requests,
finds), what is not (no communication), Join / Not now. Shown once (remembered in user:// settings); afterwards a menu entry
("Data collection program") opens the same explanation with Join / Leave.

## Acceptance

- A player not in the program sees the banner exactly once (first start after this lands); Join turns sharing on and registers, Not now leaves it off; it never shows again.
- The menu has an entry that shows the same text and the current state, with Join or Leave.
- Nothing leaves the machine before Join.

## Validation

A HUD smoke: fresh settings show the banner once, a second start does not; the menu entry toggles the setting; quick_gate. Pictures only with the user's OK (CAPTURES=ask).

## Decisions and evidence

Wording of the banner is the user's to approve. Related FEAT.125 (privacy rules of stage 2), FEAT.280.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch feat/279-281-finds-queue (the arch worker; one branch for FEAT.279-281)
Implemented: src/runtime/hud/data_program_dialog.gd (DataProgramDialog): the program's words, Join / Not now while out, Leave / Stay in while in. FindsShare: `asked` kept in user://share/install.cfg; the banner opens at start for a player not in the program and not asked (never headless); Game > Data collection program... (game.data_program) opens it again; the old Settings > Data and logs > Share map requests check is gone (one switch). An mrequest filed while out is held and the program offered: Join sends it, Not now drops it, said so.
Validation: services/requests-worker node tests 13/13; tests/test_finds_pull.py 8/8 and tests/test_mapedit_inbox.py 9/9; finds_share_smoke 17 checks (no leaks), mapedit_request_smoke 18 checks; quick_gate (see the hand-over)
Next action: The user approves the banner's wording (DataProgramDialog.ASK/WHAT/IN/OUT) and takes a look when wanted (CAPTURES=ask).
Blockers / unverified: the live Worker is not redeployed (the user's step); no picture taken (CAPTURES=ask)

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: the banner and the Game menu entry are a look on screen, and no picture of them was taken

Look at: a UI capture at start for a player not in the program (the banner: what is sent, what is not, Join / Not now), then Game > Data collection program (Join / Leave)

Pictures:

## Capture (FEAT.355)

What tools/verify_tickets.py sets up for this ticket's pictures: the banner (the program's dialog) and the Game menu with its entry, over the Prancing Pony.

Capture room: 117079
Capture set-up: #hud show; #open program
Capture set-up: #hud show; #open menu
