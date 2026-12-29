---
id: "FIX.1673"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the ground under a web tunnel is named and drawn as its room says"}
topic_plan: "self"
fast_check: "landing gate"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1673 — 107107 and 108048: blue-black stepped ground under the web tunnels
## Goal and scope

Request: seen in the pictures after the bake nb1233, 2026-12-24 (House kit); see Origin below.
Outcome: The ground under the web tunnels at 107107 and 108048 is no blue-black stepped void.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause at 107107 and 108048 is proven, and the other rooms with the same cause are counted.
- The ground there is drawn with the floor its room should have; the web floor the user said to keep stays as it is.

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

## Origin, 2026-12-24

Seen after the bake nb1233, w107107-play.png and w108048-play.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/. Cause unknown. Triage: storage/topics/feat-633/review-43/claude-1221/after-bake-triage-1224.md

## Note 2026-12-24

Parked 2026-12-24 by the Bugfixing session; branch fix/1673-web-tunnel-ground-1224 @ a627530687 is kept, NOT to land (on top of fix/bugfixing-bake-b-1224). Cause, from the baked data and code: bake/side_pieces/shell_rock.py nearer() gives every point nearer a shell room than another room to the shell rock, without a distance limit; the client skips those faces, but the rock mesh is drawn only about 2.5 units out, so the empty background shows. Why it does not simply become land: 107107 and 108048 are tunnels up in the trees, and every kept room of their storey (107089, 107121, 108050) stands aloft (FIX.1367's fact), so land at the tunnel's height is wrong, as in the spider city inside-a-dark-trunk. With the aloft rule the branch changes one frame only, valley-floor (256 points), whose rock edge is not proven to cover the seam. Open question for the user: what is seen beside a web tunnel up in the trees? Proposal: the forest floor below, at its true depth, as FIX.1367 does round rooms aloft. Then the claim's limit for frames on the ground can come with it. The tunnel's bark floor stays (the user). Findings: storage/topics/bugfixing-1223/b6-1673-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Open question: what shows beside a web tunnel up in the trees.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
