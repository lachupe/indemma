---
id: "FIX.235"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.235"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.235 — Consider: MUME's level-gap reply (two sentences, wrapped) not read
## Goal and scope

The user, 2026-10-17, testing FEAT.58's Consider button in main: "consider did not work, probably due to this message
difference." The reply seen live:

    A Dúnadan soldier is at a significantly higher level than you.
    You would need a lot of luck, great equipment, powerful spells, and supportive
    allies!

FEAT.58 step 2 reads only the Diku ladder lines ("The perfect match!", "You would need some luck!", ...) in MMapper
(src/parser/CharConsider.cpp, MMapper.Char.Consider) and in the client stub (ExaminePopup.consider_stub()). MUME's
reply has a level-comparison sentence naming the figure, then an advice sentence that may wrap over lines.

Wanted: MMapper reads both sentences (level gap and advice, the advice joined across wrapped lines; any pager pause in
between) into Char.Consider {verdict, grade, text, target}; the stub matches the same until MMapper is rebuilt. The
dialog shows the verdict under the health.

## Acceptance

- The reply above gives a Consider verdict on the dialog (grade "much higher level" or equivalent, the advice text).
- Wrapped advice lines and the level line are recognised whatever the line width.

## Validation

MMapper TestFrontend charConsiderTest with this reply (and wrapped variants); examine_popup_smoke stub case.

## Decisions and evidence

Recorded from the user's FEAT.58 check, 2026-10-17 (feature discussion session). Other rungs of MUME's level-gap
wording are not in the user's logs yet; collect them live rather than invent them.

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree mume3d-ui-fixes), MMapper branch `db/fix235-consider-reply`; gate and SHA in the
coordinator handoff. What changed: MMapper (branch `db/fix235-consider-reply` off `db/frontend-protocol-impl`): `ConsiderReader`
(src/parser/CharConsider.cpp/.h) gathers the reply from the player's `consider` to the advice's last line or the prompt:
the level sentence ("<name> is at a ... level than you.", `level` code such as `significantly-higher`) and the advice,
each possibly wrapped; a pager pause is no prompt; a whole unrelated sentence before the reply is passed over; a level
sentence with no advice is reported at the prompt; a prompt before any reply line (an earlier command's) ends nothing.
The live advice "You would need a lot of luck, great equipment, powerful spells, and supportive allies!" is a new rung,
`allies` (grade 8, between great-equipment and deadly); an unknown advice is `unknown`, grade -1, with its words.
`text` is the whole reply joined. Spec updated (docs/specs/mmapper_frontend_protocol_spec.md). Client stub:
`ExaminePopup.consider_stub()`/`consider_reply()` gather the same way; the dialog shows "Consider: <text>".
Validation: MMapper TestFrontend charConsiderTest (live reply, wrapped level sentence, pager/arrival, prompt cases);
examine_popup_smoke stub case. Not verified live: other level wordings ("much higher"?) are not in the logs.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
