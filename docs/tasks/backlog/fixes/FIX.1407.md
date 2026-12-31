---
id: "FIX.1407"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Every Moria hall, passage, tunnel, mine or cavern room has a reading naming its words and terrain, disagreements are listed, and the game draws each room by it"}
topic_plan: "self"
fast_check: "reading file covers every such Moria room id exactly once"
deep_check: "found refresh, bake and a look in a named batch"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
track: "House kit track"
closed: "2026-12-31"
superseded_by: "FEAT.889"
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

## Note 2026-12-24

Branch fix/1407-refix-1224 @ d7ea75b40f: data/overlays/drafts/moria-masonry/cavern-rooms.json reads all 326 CAVERN-terrain Moria rooms with their words: 163 hall (these are the terrain/words disagreements), 50 cavern, 54 mixed (natural plus worked, or rough-cut), 59 silent. Source map nazgum-faine-2026-11-25-541dc62a.xml; each quote checked as a substring of the room's name or description; verdicts are one agent's reading, unreviewed. Not done: the other 921 rooms (INDOORS 386, TUNNEL 313, ROAD 154, others 68); no game code reads the file, so nothing draws differently. Unrun: tests, found refresh, bake, any look. Open for the user: what decides when description and terrain disagree (suggested, not decided: description wins, terrain settles silent rooms), and how rough miner-cut rock is drawn.

## Note 2026-12-24

The user to the verification session, 2026-12-24, on the hall-or-cave question: "This will be heavilly reviewed by again house kit session. Assign it. The question is valid, and i think for moria it is also more valid - i take it as a vast cavern with dwarven buildings." Reading so far: fix/1407-refix-1224 @ d7ea75b40f (326 cavern-terrain rooms; 163 words say hall, 50 cavern, 54 mixed, 59 silent; one unreviewed reading; other 921 rooms unread).

## All 1,247 rooms read, 24 December

mume3d-knowledge readings/moria-hall-or-cavern-2026-12-24/final.jsonl and final.md: two independent readers and a judge. Hall 841, cavern 157, cut rock 129, dwarven works in the open cavern 119, open air 1 (38005). From the room's own words 1,002, from neighbours 143, judged 102; 594 rooms rest on the agreement of A and B alone. Do not build wear from the field state. The draft of 326 rooms on fix/1407-refix-1224 is replaced by this. Nothing draws by it yet; building waits for Moria's turn (the user's order of 24 December). Plan: storage/topics/feat-633/review-43/claude-1221/moria-plan-1224.md.

## Parked 2026-12-24

Parked. The reading is done and is the input: readings/moria-hall-or-cavern-2026-12-24/final.jsonl (1,247 rooms; hall 841, cavern 157, cut 129, works_in_cavern 119, open air 1; two readers agree on 1,076, 171 disputes judged). The 326-room draft on fix/1407-refix-1224 @ d7ea75b40f is out of date: drop it. Nothing in the game reads the data yet. Stage 2: settle the disputed rooms, read the 121 plan rooms left out (lava pools, Silver Lace Alley), then make the reading the room's masonry (masonry_rule.gd, cave_shell/masonry.py). Effect: 81 caverns and 44 cut rooms lose dwarven walls, 67 halls drawn as rock gain them. Needs FIX.1676 landed first. User: "i take it as a vast cavern with dwarven buildings". Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Superseded 2026-12-31 by FEAT.889

Closed, not finished: the user, 2026-12-31, "CLose moria tickets, moria worker is on moria now". Moria's work is with session Moria (FEAT.889). The open points and readings above stay valid as input.
