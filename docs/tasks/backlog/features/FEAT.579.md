---
id: "FEAT.579"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "0760357d5de6 2026-12-13"
asked_user: "2026-12-16 0760357d5de6 34bb4b530c25619e the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.579 — Player manual for the client language and the prompt that lets an AI convert another client's config
## Goal and scope

The user, 2026-12-09: "Then, in the end, we need a proper manual and AI prompts for people to convert their configs into
core + player config." Earlier (2026-12-03, FEAT.457): "I'd ignore it and write a comprehensive manual for AI's to convert
their configs in ours".

Design section "Manual and the conversion prompt". `MANUAL.md`: the language, the layers, the folders, the editors;
`#help TOPIC` shows its sections. `CONVERT.md`: one self-contained prompt for an AI, given with a powwow, TinTin++, Mudlet,
JMC or zMUD config; it carries the language reference, the events and kind ids, the template's content and the output rule
(shared rules to core, one character's to its folder, what the template does left out, what cannot be expressed listed).
Both ship in the pack and are mirrored into the config folder.

Fact and owner: none new: text; the verb lines come from the command registry, never a second list

## Acceptance

- Every example in the manual runs in a test.
- The prompt, given the user's own powwow files and one config of each other client, yields files that read with no diagnostic.

## Validation

tests/test_client_manual.py over every fenced example; the conversions read by the resolver; the user reads the manual.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: last, when the language of FEAT.545, FEAT.541 and FEAT.456 stands
Blockers / unverified: FEAT.545, FEAT.541, FEAT.456, FEAT.575

### 2026-12-09 (ADR 0304)

ADR 0304 item 4: the prompt's output is a `core.txt` and a `player/X.txt`; the client's Import (FEAT.576) takes them.

### 2026-12-09 (ADR 0305)

The prompt's output is `core.txt` and one file per character.
