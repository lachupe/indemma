---
id: "FIX.361"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "protocol"
renamed_from: []
owner: "unassigned"
landed: "6376a6786cdd 2026-12-17"
stage: "shots"
stage_note: "landed 2026-12-17; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# FIX.361 — No test keeps the mapper's social lines in step with data/socials/socials.json
## Goal and scope

ARCH.8 slice 5 gave the mapper a table of the socials it names for MMapper.Room.Social (src/parser/SocialLines.inc, 419
lines generated from Indemma's data/socials/socials.json). Nothing checks that the two still agree, so a social added or
reworded on one side silently stops being named, or is named differently, on the other.

## Acceptance

- A parity check like the protocol vocabulary one (tests/protocol_smoke.gd against data/protocol/protocol_vocab.json):
  the generator and the mapper's copy record which socials.json they came from, and a test fails when socials.json and the
  mapper's table differ.

## Validation

Change one social in socials.json without regenerating: the test fails, and passes again after regeneration.

## Decisions and evidence

Asked for by the Coordinator at the slice 5 landing (2026-11-03).

MMapper: https://github.com/lachupe/MMapper.git Indemma 9233e3d9

## Handoff / resume

Updated: 2026-12-17
Commit: branch fix/361-social-lines-parity-1217
Implemented: the table moved to indemma-libs (mumetext/src/mumetext/SocialLines.inc, FEAT.423) with no generator anywhere.
tools/social_lines.py is the generator (`write`) and the check (`check`), from data/socials/socials.json: one row per line,
in the file's order, the header as the table has it. tests/test_social_lines.py: synthetic rule tests (a reworded or added
social is a difference) and the parity of the libs checkout's table with socials.json (skipped with no checkout). The
acceptance's stamp is replaced by comparing the rows themselves: a stamp proves only which file a copy came from, the
rows prove they still agree. Facts row `social.lines` (owner data/socials/socials.json).
Validation: on main's socials.json the libs table (419 rows) agrees; one line of socials.json changed without
regenerating fails the parity test with the row named, and passes again when restored.
Next action: none
Blockers / unverified: none

## Independent review

Reviewer: a fresh reviewer, 2026-12-17. Judged SHA: 6376a6786c. That is the landed commit. Verdict: LAND. Original: <storage>/ticket-analysis-1216/oldbugs-3-review.md.
