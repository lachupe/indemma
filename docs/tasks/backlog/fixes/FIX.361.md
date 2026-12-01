---
id: "FIX.361"
kind: "fix"
status: "open"
priority: "P3"
area: "protocol"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-11-03
Commit: none
Implemented: none
Validation: none
Next action: find the SocialLines.inc generator, give it a stamp of socials.json, and test the stamp in Indemma
Blockers / unverified: where the generator lives (mapper tools/ or Indemma tools/) was not checked
