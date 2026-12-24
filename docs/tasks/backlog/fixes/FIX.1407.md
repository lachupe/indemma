---
id: "FIX.1407"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"scenario": "Every Moria hall, passage, tunnel, mine or cavern room has a reading naming its words and terrain, disagreements are listed, and the game draws each room by it"}
topic_plan: "self"
fast_check: "reading file covers every such Moria room id exactly once"
deep_check: "found refresh, bake and a look in a named batch"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/1407-refix-1224"
worktree: "mume3d-refix-e"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-e", "branch": "fix/1407-refix-1224", "started": "2026-12-24T18:29:59Z"}
---

# FIX.1407 — Moria: read every room's whole description and terrain to decide dwarven hall or cavern
## Goal and scope

Request: the user, 2026-12-22: "It's a mix, i guess. Some rooms are dwarven halls for sure, some are caverns. We need to read the whole description and use terrain data to decide"
Outcome: every Moria room that is a hall, passage, tunnel, mine or cavern has a recorded reading, dwarven hall or cavern, made from its whole description and its terrain, and is drawn by it.
Constraints: ADR 0456 (this decision); 0150 and 0229 where 0456 does not revise them; 0136 (rooms named as caves are rock); a hand's masonry on a room wins. One owner decides the masonry: `MasonryRule`.

Fact and owner: `room.masonry` (`MasonryRule`)

## Acceptance

- Each room's reading names the words of its description and the terrain it rests on. Rooms where the two disagree are listed.
- The game draws each room by its reading; other places that state their walls are unchanged.

## Validation

Route before the work starts. Needs a found refresh and a bake (NEEDS BAKE): it joins a named batch.

## Decisions and evidence

ADR 0456. Open: what decides where description and terrain disagree. Suggested by the documentation session, not decided: the description wins and terrain settles rooms whose words are silent.
Earlier Moria readings are in the knowledge repository (`readings/cloud-summaries/moria-ways-*`).

## Handoff / resume

Updated: 2026-12-22
Implemented: nothing yet
Next action: list the Moria rooms with their terrain and words, then read them
Blockers / unverified: none
