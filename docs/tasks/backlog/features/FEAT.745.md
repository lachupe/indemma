---
id: "FEAT.745"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.745 — Wide gates for the Numenorean, ruined elven and ruined mannish walls, so no built wall there wears the cave arch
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

## Request and facts 2026-12-23

Asked for by the session House kit (2026-12-23 20:50, its decision, not the user's word): 'one ticket for the three missing wide gates (numenorean, ruined elven, ruined mannish)'; House kit plans it with FEAT.743. Origin: the user said of the pictures of 96684 and 37881 'the two archways are quite broken' (FIX.1566); House kit's rule from it: a gate in a built wall comes from its wall's own kit, its wide one where the way is wider than the narrow gate, no passage gets narrower, nothing is stretched, nothing stays open round the frame. Six gates cannot follow the rule because their kit has no gate as wide as the rock's arch (2.64 to 2.7 clear): Numenorean (own gate 1.1 clear) 11668 north, 4598 north; ruined elven house (1.9) 13387 west, 13400 north; ruined mannish (1.3) 101144 east, 120747 west. They keep the cave arch until then. Measure for a wide gate, taken from the dwarven and elven ones that fit: outer 4.4 x 4.15 x 1.4, clear at least 2.76 x 3.45, for a gap of 4.0 x 4.15. When a kit gets its gate_hewn piece, bake/edges/kit_face.py from_its_wall() (FIX.1566) takes it by itself. No model is ordered and no credit spent by this ticket: that needs the user's yes. Done when: the six gates are drawn with their own kit's gate, checked by the edge records and one picture per kit.

## Note 2026-12-23

The review of FIX.1608 (2026-12-23) names two more built faces that keep the cave arch because their kit, numenorean_ruined, has no gate as wide as the rocks: 4598 north and 11492 east, both with a door. Count them when the wide gates are ordered.

## Closing review 2026-12-25

Room 119734 south: a narrow arched leaf standing in a wide open gap, daylight and sky either side. Moved here from FIX.1608, which is held until this is done. Picture: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md (a119734-side-south).
