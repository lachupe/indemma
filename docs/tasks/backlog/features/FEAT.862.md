---
id: "FEAT.862"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Modern room view keeps MUME's order, folds calm neighbours and marks attacker, target and selection"}
topic_plan: "self"
fast_check: "room_rows_smoke, room_card_smoke"
deep_check: "landing gate"
implementers: ["45f2d195-5477-5db1-b3c6-75aed81989e2", "Room card"]
landed: "0bfb582c071f 2026-12-28"
landed_work: "e49bab88fb02"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.862 — Modern room view: MUME's lines as highlighted syntax, in MUME's order
## Goal and scope

Request, the user, 2026-12-26 to 28: "from all the ideas i like formatting. This should be similat output, no need to draw images. This is
mostly about representing the data." "Order is actually given by the game and it is sometimes important. we should just provide
additional syntax, fonts". "try to take away some of the text part, but without looking the meaning. folding in the same mobs, may be ok
(but not players)". "Some icons may be good, but modest". On the mouse: "We changed the logic for the main view, follow the same logic."
"Implement and push the changes, to be landed after the bake lands".
Outcome: the optional modern room view reads MUME's lines as syntax, in MUME's order. Classic keeps its look and order. The concept and
its review: <storage>/room-card-modern-1226/CONCEPT.md, CODEX-REVIEW.md.
Depends on: none in code. The clicks of ADR 0574 come with FEAT.797; rows run the figure's bindings either way.
Constraints: ADR 0574; HUD v1 section 4 for the classic view.

Fact and owner: room.card_people_rows (docs/contracts/facts.json).

## Acceptance

- With Modern room view ticked in the card's gear, rows keep MUME's order; a name is bold; only "is here", "is standing here", articles
  and the words the arrow, "on" and brackets replace go unsaid. A line without the name stays whole. The tooltip and a held Keypad 5
  show MUME's own sentence.
- Neighbours alike fold as "x3" and say the first one's word. Players, fighters, riders, mounts, keepers and labelled, selected or
  targeted figures never fold. A click on the count unfolds and sends nothing.
- `!`, a red dot and a blue ring mark attacker, target and selection. Attackers scrolled away are counted.
- A press right after another figure slid under the pointer does nothing.
- The classic view's rows, order and clicks are unchanged.

## Validation

room_rows_smoke; room_card_smoke, hud_smoke, wave5_ux_smoke for the classic view. 8,999 distinct room lines of the old play logs read by the
row reader on 2026-12-28: only "is, are, here, standing, stands, lying, a, an, the, fighting, trying to fight, wielding, riding" went missing.
Not proven live: whether MUME sends glowing, hidden and auras in `desc` or `flags`.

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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
