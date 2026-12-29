---
id: "FEAT.883"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "The new pieces and the placements are proved against main's data", "visual": "Pictures of the eight places from the shots script"}
worker_size: "medium"
topic_plan: "self"
landed: "130838d0d079 2026-12-29"
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FEAT.883 — Small camps, first group: the outsides of two outposts and six room camps drawn from their words
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Goal, acceptance, validation and handoff 2026-12-28

### Goal and scope Request (the user, on the small places lot): "Can you cover the rest of the small huts and villages all over the map?" Outcome: six camp rooms (mume ids 116681, 15104, 15105, 8954, 4597, 112281) and the outside of the Hidden Orkish Outpost show what their words say, from pieces we already own. The Blackened Outpost keeps the user's orc war camp (data/overlays/gems_hand.json, MAPEDIT.1089); the ring first built for it was never drawn and is removed. The insides of both outposts are unchanged. Constraints: a thing the words name is never hidden without a replacement; hand lines stand in the corners and along the edges, clear of the ways; camp kinds are never filled from words. Fact and owner: the room lines are exact hand lines in data/overlays/layout_hand.json; the outpost ring is in data/render/camp_outsides.json. Neither file has a row in docs/contracts/facts.json. ### Acceptance - Each of the six rooms shows its camp after a bake, with the ways open. - 116681: only the baked tent is replaced; the barrel and the clothesline stay. - 15104: the burned hall stands to the south. - The Hidden Orkish Outpost is a small walled camp from outside; the Blackened Outpost still shows the war camp. - No item line of another room changes. ### Validation Fast: tests/test_camp_outsides.py (the words-named things of 116681 are not suppressed; no outpost with a fronting gem has a ring row). Deeper: a bake and the pictures from camps-shots.sh in the house-kit-1228 topic. Visual check NOT done: no engine run. Heads: the words put them "in a great pit". No piece we own is a dug pit (the fire pit and cooking pit pieces are fires, the Fornost fighting pit is a timber rail ring), and a real pit needs a terrain cut and a bake. The heads stay as a heap on the ground. The huge building the words place to the south is already drawn as the Huge Wooden Building (space:house-15120). The burned shell stands for one of the smashed burnt huts and was moved south too. ### Handoff / resume Commit: integration/small-places-1228 @ ae6023be87 Implemented: review fixes (ring of the Blackened Outpost removed, 116681 suppresses only the tent, 15104 hall to the south, evidence quotes verbatim). Validation: the two new tests and the related Python modules pass on the committed tree, except test_overlay_check's shipped layout step (house_model values in rows this work did not touch); tools/text_check.py clean; quick_gate not run. Next action: bake, then pictures. Blockers / unverified: every visual; whether the baked barrel and clothesline of 116681 overlap the hand pieces.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
