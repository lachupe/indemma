---
id: "FEAT.53"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.53"
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.53 — Nightly visual checks of accepted places, starting with the Great Gates (MAPEDIT.13)
## Goal and scope

The user, 2026-10-16, after looking at MAPEDIT.13 (The Great Gates #17903, Threshold of Moria #16350): "Looks very
good! May be even cover it with visual test for the sake of it, the long nightly test". Wanted: a rendered check
in the nightly tier (tests/tiers.txt `nightly`, tools/verifier.sh's nightly_hour, never in a gate) that renders the
accepted look off screen (xvfb, Forward+ and Compatibility, the play camera and first person at the named rooms) and
compares it with an accepted reference within a tolerance, so a later landing that breaks the gate's look is named.
Start with the Great Gates; design it so more accepted places (the user's "ok" rows in docs/revision.md) can be added
by a line each. Reuse the existing capture tooling (tests/capture_dir.gd, test_capture_review.py, inventory_visual_smoke).

## Acceptance

- A nightly test renders 17903 and 16350 and passes on today's accepted look, fails on a deliberate change.
- Adding another accepted place is one entry; references are committed with the date and the user's acceptance.

## Validation

The new nightly test run by hand once (`tests/run_all.sh --tier=nightly`), off screen only; never in a gate.

## Decisions and evidence

Filed by the coordinator. MAPEDIT.13 was accepted by the user the same day.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
