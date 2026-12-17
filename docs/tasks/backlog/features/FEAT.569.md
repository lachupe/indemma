---
id: "FEAT.569"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.569 — The minimum-spec statement and the first ring
## Goal and scope

A short text on the download page and in the launcher (GPUs and RAM we stand behind; what Minimum looks like; how to send
a start record), and a first release to a small ring of players with mixed hardware before the wide one, with every start
record read.

Fact and owner: none; release text and procedure (docs/manual/releasing.md).

From the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, section 10, ticket T6); goal row "Old GPUs" in docs/plan/goals.md; the lowest bar is ADR 0292.

## Acceptance

- The text names a renderer, a RAM figure and the oldest Mac we have a clean start record for.
- Every ring player's first start has a record at intake; every record whose last stage is not "clean" has a ticket.

## Validation

Read by the user; the ring's records at intake.

## Decisions and evidence

- Decided (the user, 2026-12-09, ADR 0298): no hard dates, aim feature freeze 2026-12-17, stabilisation to 2026-12-22, release 2026-12-22; 20 frames a second is the bare minimum, 30 the aim; no Mac of our own for now.
- Needs FIX.996's proof on the tester's Mac and FEAT.567.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing; filed from the plan's draft text
Validation: none
Next action: after FIX.996 is proven on the Mac
Blockers / unverified: FIX.996's proof; FEAT.567
