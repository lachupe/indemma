---
id: "FEAT.871"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Only the intended occurrence triggers a rule, including on legacy input"}
topic_plan: "docs/plan/dialog-reads.md"
fast_check: "TestXmlElements and TestLineEngine with repeated text"
deep_check: "TestMumeCore replay with missing and present XML ranges"
---

# FEAT.871 — Use exact XML context in line rules where identical text has different meanings

## Goal and scope

User, 2026-12-28 — “Lets just make sure we produce gmcp for everything in xml?”

Follow FEAT.820 by using the existing XML ranges in a concrete rule where the same text can be speech or game output. Keep the existing protocol.

## Acceptance

- Identify a real false positive and reproduce it. Match the precise occurrence inside speech, a room description or movement, preserving the other occurrences on that line.
- Exercise Unicode, split chunks, watched rooms and missing ranges. Keep older senders usable and never infer XML positions by searching repeated text.
- Record which frontend supplies context. Do not assume the MMapper GUI supplies the same ranges as the embedded core.

## Validation

Use TestXmlElements and TestLineEngine with a repeated phrase, then TestMumeCore replay through the affected rule. Compare with a legacy capture.

## Decisions and evidence

The FEAT.820 review found range production in the shared core and no rule consumer. Start by identifying a rule that benefits before changing behaviour.
