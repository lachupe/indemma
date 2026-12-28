---
id: "FEAT.872"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "f4f9633d-52e8-5090-b45b-3bb6686d665e"
verification: {"test": "look_exchange_smoke: the portrait and body of a player on the server's list are drawn without a tell"}
topic_plan: "self"
fast_check: "look_exchange_smoke"
deep_check: "two clients against a local Worker"
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
review: {"reviewer": "indemma-reviewer (looks-1228)", "model": "opus", "day": "2026-12-28", "sha": "9fdfc85d4cc3", "verdict": "land", "check": ["look_exchange_smoke"], "source": "<storage>/topics/sharing-1228/review-872.md", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
stage: "baking"
branch: "feat/looks-server-1228"
worktree: "mume3d-looks-server"
stage_note: "package nb6c-1228"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "machine": "archalpha", "worktree": "mume3d-looks-server", "branch": "feat/looks-server-1228", "started": "2026-12-28T14:08:34Z"}
---

# FEAT.872 — Players who use Indemma see each other's chosen avatar without a tell
## Goal and scope

The user, 2026-12-28: "What i so not like about the tells, you see the indemma style only when the char tells it to you. Others work automatically. Do intro tell right now, but we will need to extend it. Likely over profile data storing on indemma server. If possible do it already".
Follows FEAT.866 (the tell, which stays) and FEAT.865 (consent).

## Acceptance

- Two players who both joined the data collection program see each other's chosen avatar and body without a tell.
- Without consent nothing is fetched or given; Opt out takes the avatar off the server.
- The server never learns whom a player met, holds no plain character name and no time of play.
- The consent page says all of this, and who agreed to the older words is asked again.
- A server that does not have the route yet changes nothing for the player.

## Validation

- `look_exchange_smoke`: what is asked and told and when, a tell against the server's word, Opt out, portrait and body in the game.
- `tests/test_requests_worker.py`: the server's rules.
- Follow-up live: two clients, after the user deployed the Worker (migration 0005).

## Independent review 2026-12-28 · 9fdfc85d4cc3 · indemma-reviewer (looks-1228)

- reviewer: indemma-reviewer (looks-1228)
- model: opus
- day: 2026-12-28
- sha: 9fdfc85d4cc3
- verdict: land
- check: look_exchange_smoke
- source: <storage>/topics/sharing-1228/review-872.md
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e

## Note 2026-12-28

Offered to the coordinator at 72545931: gate green at 9fdfc85d4c, the merge of main on top is not gated (rented machine lacks the new packs).
