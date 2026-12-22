---
id: "FEAT.143"
kind: "feature"
status: "superseded"
priority: "P2"
area: "props/archways"
legacy_id: "FEAT.143"
owner: "unassigned"
superseded_by: "FIX.1241"
closed: "2026-12-21"
---

# FEAT.143 — Special archways (FEAT.97 kind 3): spec choosing the looks, generated placeholders first, Meshy after ~11-06

## Goal and scope

Type: research then task. Depends on: none for the spec; FEAT.142 for drawing on edges. Part of FEAT.141 (package 10)
and FEAT.97 (kind 3, special archways).

The user, 2026-10-28, on D6: "you find out, write down in spec ticket, when meshy credit is back, we wilkl model. But
we can first procedurally generate something, which takes it's place".

1. **Choose the looks** and write them here (or in a spec beside this record): one entry per kind with the words that
   pick it, a room count and two example rooms. Candidates from the study (`ADVICE.md` question 2, `CONCEPT.md` §5.3):
   natural rock arch, ruined arch, trees grown into an arch (and the root arch of bent trunks), garden trellis, gate
   arch, orc skull arch. Counts come from the fixtures and exits census (`FIXTURES.md` 2.5, `census/CENSUS.md`).
2. **Generated placeholders first**: one parameterised mesh per chosen kind (FEAT.91 "schematic first"), drawn where
   the words name that kind, in the place the Meshy model will take.
3. **Meshy after ~2026-11-06** (credits) and after the user's look at the placeholders; briefs may be written before.

D2 is the plain case: a loose archway is "plain arch, i hope of special kind, given description - natural, grown or
built etc", so the kind a loose arch gets comes from this list.

## Acceptance

- The spec names each kind, its words and its rooms; the user has looked at it.
- Each kind has a generated placeholder drawn by a word rule; a rule test per kind on a synthetic room, with a
  negation control.
- A Meshy brief per kind, run only after 11-06 and the user's look.

## Validation

Rule tests in `tests/props_smoke.gd` or the archway smoke; the user's look at about 10 rooms per kind.

## Decisions and evidence

- `indemma-knowledge/proposals/exits-openings-2026-10-28/CONCEPT.md` §5.2-5.3, `ADVICE.md` §5 question 2.
- `indemma-knowledge/proposals/fixtures-2026-10-28/FIXTURES.md` 2.5 (natural-rock arch to a `rock` look; T2 in
  FEAT.144).

## Handoff / resume

Updated: 2026-10-28 CET
Commit: docs/tickets-studies-1028 (this record)
Implemented: nothing
Validation: none
Next action: count the rooms per candidate kind and write the spec
Blockers / unverified: Meshy credits until ~11-06
Proposed TODO / changelog text: none

## Superseded 2026-12-21 by FIX.1241

ADR 0427, addition 2026-12-18: no free-standing arches, no exceptions. Audit 2026-12-21, reviewed by Fable.
