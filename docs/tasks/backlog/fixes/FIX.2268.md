---
id: "FIX.2268"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Garden at 119733 from its east gate, and west edge"}
topic_plan: "self"
fast_check: "exact_hand_smoke"
deep_check: "prop_floor_clear_smoke and measure garden beds and gate"
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
landed: "8c1bfdf71aae 2026-12-29"
landed_work: "8c1bfdf71aae"
review: {"reviewer": "gardenlook", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "8c1bfdf71aae", "verdict": "land", "check": ["exact_hand_smoke", "fixture_verbs_smoke", "prop_floor_clear_smoke"], "remaining": "Check ground contact, swinging gate and garden from both sides in release", "source": "storage/fornost-city29/garden-review.md", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851", "landed": "8c1bfdf71aae 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2268 — Fornost Tranquil Garden — restore the flower and herb beds with a small fountain
## Goal and scope

The user asked “Continue fixes. Water and garden next” and earlier “it says garden. Is there no city wall to the west?” Restore the Tranquil Garden 119733 from its words. Preserve the eastern gate and low walls, the cliff west, open sky, the 6 × 16 m plot, city boundary and the exterior. No new exits. No change to the cliff drain.

## Acceptance

- The garden shows flower beds, planted herbs and a small basin for the gently running water. Use a decorative garden feature with no invented drink interaction.
- Keep the west cliff, gate swing, east approach and centre clear. Ground all placements within the narrow plot. No wall kit additions.
- The room immediately to the east and the pond have no edits.

## Validation

Capture rooms: 119733, 3851, 3852

Use exact_hand_smoke and prop_floor_clear_smoke and measure the actual bounds on this room. Check the look on the next package.

## Decisions and evidence

The 18 December Fornost inside study (119733) identifies an open walled garden, paths, herb beds and gentle running water. The source describes delicate flowers and herbs, with only the gate east. MAPEDIT.911 and FIX.1614 supply the plot and cliff. Lead choice is a compact ornamental fountain and paired beds. ADR 0210 exact hand placements, ADR 0496 separate interiors. Existing MapProps.lay_exact owns prop placement.

## Handoff / resume

Pending bounded hand placement.

## Independent review 2026-12-29 · 8c1bfdf71aae · gardenlook

- reviewer: gardenlook
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 8c1bfdf71aae
- verdict: land
- check: exact_hand_smoke, fixture_verbs_smoke, prop_floor_clear_smoke
- remaining: Check ground contact, swinging gate and garden from both sides in release
- source: storage/fornost-city29/garden-review.md
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
