---
id: "FIX.2188"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The path between sarcophagi in 23 stays free and the six skeletons in 119194 remain"}
topic_plan: "self"
fast_check: "overlay_source_smoke"
deep_check: "Inspect 23 and 119194 on the new world"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276", "01a2bd48-df4b-7fb3-8eb3-564aab5d3bcb"]
landed: "6c5f6d8b3598 2026-12-29"
landed_work: "6c5f6d8b3598"
review: {"reviewer": "codex-tomb-review", "model": "Codex high", "day": "2026-12-28", "sha": "14057ea8aa69", "verdict": "land", "check": ["overlay_source_smoke"], "source": "storage/ered1228/tomb-review.md. Room 23 paired coffins only, forgotten tomb unchanged.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "landed": "6c5f6d8b3598 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2188 — Clear the living dwarven burial aisles and place sealed sarcophagi with votive lamps
## Goal and scope

The user on December 28 requested “I guess in the room where the dead lie there should be no skeletons on the ground. Not in the living dwarven city. Make a few pictures, borrow the design.”

They clarified “Keep the six in the forgotten tomb and clear the living city’s burial rooms”. Preserve the six recorded skeletons in 119194. In the Blue Mountains Hall of the Dead, borrow the reference’s ordered stone sarcophagi, votive lamps and clear centre aisle. Leave Moria alone.

## Acceptance

- Room 23 has an unobstructed path from the north between two ranks of sealed stone sarcophagi. Retain the dim torches and notice board.
- Room 119194 retains the recorded six skeletons in its forgotten tomb. Ordinary halls of heroes retain their statues.

## Validation

Capture rooms: 23, 119194

Inspect the post-bake Hall of the Dead from the central aisle. Compare the forgotten tomb with the previous capture. Check hand placement and the overlay schema.

## Decisions and evidence

The living city’s burial room contains no recorded skeletons. Its reading asks for eight sarcophagi, four torches, and a board. The conflicting screenshot shows a separate forgotten tomb on the Ancient Broken Road whose saved contents say “There are six skeletons here.” The user chose to keep them in place.

## Handoff / resume

Verify the two rooms on the next bake.

## Independent review 2026-12-28 · 14057ea8aa69 · codex-tomb-review

- reviewer: codex-tomb-review
- model: Codex high
- day: 2026-12-28
- sha: 14057ea8aa69
- verdict: land
- check: overlay_source_smoke
- source: storage/ered1228/tomb-review.md. Room 23 paired coffins only, forgotten tomb unchanged.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
