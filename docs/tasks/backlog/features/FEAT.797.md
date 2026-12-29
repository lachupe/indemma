---
id: "FEAT.797"
kind: "feature"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Left click examines and opens the actions with a blue marker, right click sets the red target, double click labels with a new random word, and the fight line has Label ff"}
topic_plan: "self"
fast_check: "thing_card_smoke, exact_target_smoke"
deep_check: "landing gate"
implementers: ["005b2e50-c771-5afe-acc0-00004e09fa6d", "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "4226e0d4-e9a4-5923-8a10-2806cc46daec", "Hardening tickets", "Live-session-bugs", "UX & UI", "indemma-fixer-s56"]
landed: "ae905d2e84ba 2026-12-28"
landed_work: "45d88ad5db21"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-28", "sha": "45d88ad5db21", "verdict": "land", "check": ["thing_card_smoke", "test_export_filters.py"], "remaining": "Group frames keep their old clicks until the user decides; the guide picture shows the old look; MUME's live answer to label not tried.", "source": "storage/topics/ux-ui/review-ui-reports-1228.md", "topic": {}, "recorded_by": "005b2e50-c771-5afe-acc0-00004e09fa6d", "landed": "ae905d2e84ba 2026-12-28"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Group frames keep their old clicks until the user decides; the guide picture shows the old look; MUME's live answer to label not tried. \u00b7 planned: scenario \u00b7 Left click examines and opens the actions with a blue marker, right click sets the red target, double click labels with a new random word, and the fight line has Label ff"
---

# FEAT.797 — Define clean left-click action vs right-click examine semantics in the world
## Goal and scope

Request: The user (2026-12-26, reviewing the `click_on_anyone` guide slide):
> "We dont have clean definition of what happens on a normal left click, do we?
> Right click examines - this is good. May differm but this is the definition.
> Left click is some action. Select, open inn card, open dialog, may be even hit in a fight.
> Place a ticket to redefine this"

Outcome: Define and implement a clear, consistent contract for left-click vs right-click on world entities (players, NPCs, keepers/innkeepers/teachers, enemies in combat, loot, doors). Right-click is consistently "examine" (with context-appropriate details where it may differ). Left-click performs the primary contextual action (select, open inn/shop/teacher card, open dialog, or even hit/attack in a fight — to be decided cleanly per entity kind and state). Update the `click_on_anyone` guide slide once the new contract lands.
Depends on: none
Constraints: Preserve right-click examine semantics; coordinate with `FIX.1889` / guide slides once implemented.

Fact and owner: UX & UI track (`src/runtime/world/`, `src/runtime/hud/`).

## Acceptance

- A written, unambiguous table defines what normal left-click and right-click do on every clickable world object (mobs, players, keepers/innkeepers/teachers, loot, doors) in calm and combat states.
- Right-click consistently examines.
- Left-click performs the primary contextual action per the definition (no confusing split between "select" and "open card" vs double-click).
- `data/guide/pages.json` (`click_on_anyone`) and `tools/guide_render.py` are updated to match.

## Validation

- Relevant interaction smoke tests and a live/visual check of clicking NPCs, keepers, doors, loot, and combat targets.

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

## Note 2026-12-27

Stage 1 done: today's clicks and a proposed table in <storage>/readings/hardening-five-1227/FEAT.797.md. Waits for the user on two questions: may a left click hit in a fight, and doors (left menu, right examine). Build after FIX.2123 has landed.

## Discussion 2026-12-27

User, asked whether a left click on an enemy in a fight should also hit: "Misclicking may be VERY bad. So I do not want to hit by clicking automatically, I think. We also probably move the mobs around way too fast and too much. Clicking on a head of an orc to find out that he was quickly replaced by your friend and you insta hit in a closeable - bad outcome." And: "right click examines and offers actions. This is good, i think. Universal." Still open: "Left click - quick exam and consider and options? or left click select as a target?" Read in the code at 62c075e103: a target is kept by the creature's id (TargetState.selected) and is lost, not passed on, when it leaves; every arrival, departure and change of opponent lays the whole crowd out again (RoomOccupants.relayout).

## Decision 2026-12-28

User: "We missed double click, indeed. Let double click label with a new label. Something creative, easy to notice, random. Then left reverse right and left click. Left click examines, opens the menu, sort of selects for the "positive" actions. Right click sets the target. Left click may highlight the selection as blue circle or some marker, target selects as red. Also add "label ff" to the fight panel, where the fight prompt is displayed. your hp, enemy hp, some short actions. Do this now". Supersedes the click tables proposed before, and for figures: FEAT.366 (Double Left = target), FEAT.58 (right = examine) and the small card at a left click (MAPEDIT.1442). A click never hits (user, 2026-12-27). Items and doors stay as they are.

## Independent review 2026-12-28 · b5b889a40e75 · indemma-reviewer-opus-797

- reviewer: indemma-reviewer-opus-797
- day: 2026-12-28
- sha: b5b889a40e75
- verdict: land
- check: thing_card_smoke, exact_target_smoke, keeper_card_smoke
- remaining: group frames keep their old clicks until the user decides; guide picture click_on_anyone.webp; MUME's answers to label not tried live
- source: storage/readings/hardening-five-1227/review-797-12424e5b.md
- recorded_by: 4226e0d4-e9a4-5923-8a10-2806cc46daec

## Independent review 2026-12-28 · 45d88ad5db21 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-28
- sha: 45d88ad5db21
- verdict: land
- check: thing_card_smoke, test_export_filters.py
- remaining: Group frames keep their old clicks until the user decides; the guide picture shows the old look; MUME's live answer to label not tried.
- source: storage/topics/ux-ui/review-ui-reports-1228.md
- recorded_by: 005b2e50-c771-5afe-acc0-00004e09fa6d

## Note 2026-12-29

Live test 2026-12-29 by the session Live testing (board bcedd6746b5f; client 146bda4fbd, libs adbec8f392), on Barliman and a barman: left click sent only "examine butterbur" / "examine barman" and opened the actions; right click sent nothing and set the target; "label barliman kazoo" and "label barman widget" were answered Ok. and stood over the right figures. Not tested: the real double click (its command #label was run instead) and two figures of one name.
