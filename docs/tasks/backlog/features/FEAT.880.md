---
id: "FEAT.880"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "f4f9633d-52e8-5090-b45b-3bb6686d665e"
verification: {"test": "finds_share_smoke, collector_smoke, guide_smoke, look_exchange_smoke: green at 960f40e5c4"}
topic_plan: "self"
fast_check: "finds_share_smoke"
deep_check: "guide_smoke, client_effects_smoke and pictures of the page"
stage: "handed-over"
branch: "feat/share-choices-1228"
worktree: "mume3d-share-choices"
stage_note: "At 960f40e5c4: gate 26 of 26, review land, pictures looked at. Handed to the coordinator."
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "machine": "archalpha", "worktree": "mume3d-share-choices", "branch": "feat/share-choices-1228", "started": "2026-12-28T20:22:19Z"}
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-29", "sha": "960f40e5c463", "verdict": "land", "check": ["finds_share_smoke"], "source": "review agent, three passes, 2026-12-29", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
---

# FEAT.880 — Consent split into choices per kind (Send and Examine) on a shorter, clearer page
## Goal and scope

Request: "May be we need a split choice, what they want to share and what not? Sharing mobs, exits, equipment and room data ... Sending tickets and
bug reports. Sending selected avatar (and what else) for others to see." "Also simplify the consent page a bit. Explain it clearly - what is
collected, what may be sent." (the user, 2026-12-28)
Outcome: one consent becomes three choices, each off until ticked, on one short page that says for each what is collected and what is sent. The guide's question page
offers the same.
Widened 2026-12-29 (the user; ADR 0592): a Send switch each for rooms, exits, items, creatures, objects; an Examine switch each for items, creatures, objects, off until ticked; no automatic looks along exits; the same switches in the consent window, in Settings and under the eye.
Constraints: ADR 0580, 0581 (refined by 0584, 0592); FEAT.865.

Fact and owner: new: shared_kinds

## Acceptance

- The page and the guide's question show seven Send choices (rooms, exits, items, creatures, objects, tickets and bug reports, my avatar) and three Examine choices (items, creatures, objects), off for a new player, with Share nothing, Share everything and Share what I ticked.
- Each choice works alone: only its kind is collected and sent; a choice taken back deletes what still waits of its kind, and the avatar from the server.
- Only a kind ticked under Examine, and sent, is examined; exits never; the room comparison works only while rooms are sent; the capture, which stays on the computer, while anything is shared.
- Who agreed to the earlier page is asked once more.
- Each choice says what is collected, what is sent, and an example, true to the code.

## Validation

- `finds_share_smoke`: each choice alone, taken back, kept over a restart; `guide_smoke`: the question; `look_exchange_smoke`: the avatar.
- Pictures of the page and of the guide's question, looked at.

## Independent review 2026-12-28 · 6dfe65a23457 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-28
- sha: 6dfe65a23457
- verdict: land
- check: look_exchange_smoke
- source: review agent, two passes, 2026-12-28
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e

## Independent review 2026-12-29 · 960f40e5c463 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-29
- sha: 960f40e5c463
- verdict: land
- check: finds_share_smoke
- source: review agent, three passes, 2026-12-29
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
