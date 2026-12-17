---
id: "FIX.625"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/ui-batch-1129"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.625 — Room panel shows only two lines of the description at default width
## Goal and scope

At the default width the room info panel shows about two lines of the room description followed by an ellipsis, even for long texts; when narrower it wraps but keeps MUME's own line breaks, so lines come out ragged. Expected (user): the panel auto-sizes to its content, as MUME returns it. Reflow MUME's line breaks into paragraphs and let the panel grow to show the whole description (up to the log's top).

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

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

### 2026-11-29: fixed (ui-batch-1129)

Cause: on a card at least as wide as its default (80 characters, FEAT.27) the description was set unwrapped and cut
with an ellipsis to one measured line (RoomList.fit_words over the text with MUME's line breaks), so a long text
showed its first line or two and "…". Now the description always wraps, and InfoBar.reflow() joins MUME's line breaks
into paragraphs (a blank or indented line starts a new one), so the card grows with Autoresize to hold all of it, down
to the log's top. The width-driven cut (its resize hook and cut width) is deleted; the lists keep FEAT.27's cut.
Pictures (hud_capture --windows, 1280x800, a seven-line MUME-style description): storage/ui-batch-1129/
FIX.625-before.png (two lines and "…") and FIX.625-after.png (all of it, wrapped to the card).
Validation: tests/panel_description_smoke.gd (reflow rule; a long description stands whole and wraps on a wide card).
Closed 2026-11-29 on the user's word ("Close the records"). Landed 89ffa12cb (fix/ui-batch-1129); evidence in this record's handoff and storage/ui-batch-1129/; its named smokes pass on main 751b0fca4.
