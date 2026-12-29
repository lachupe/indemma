---
id: "FIX.1642"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Shaders track"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1642 — The painted land draws the path of a secret way the character has not found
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

## Finding 2026-12-24

Request: none from the user; found by reading for PERF.216. Not yet seen in the game. What happens (code): walked_pairs() in bake/surface/surface_corridors.py makes a walk for every compass exit between touching rooms and skips only NO_EXIT. Nothing in bake/paint, src/runtime/map/land_paint.gd or land_paint.gdshaderinc asks whether the exit is secret or found, so the way is painted on the ground from the start. Count (secret_of's rule, recomputed in Python): 185 outdoor room pairs are joined by secret exits only; 170 lie on land that draws the paint. Up to 44 carry a marked trail or road along the line (upper bound: a real road through the same cells can supply the mark, for example 1930/3029). About 89 carry only the faint unmarked walk. Places to look at first: 12764 / 12768 'secret path up the cliff', 13784 / 13789, 13941 / 13942. Rule: ADR 0504, with Discovery on and the way not found there is 'no path through it'; ADR 0011. With Discovery off or the way found, the path is drawn as today. Wanted: DiscoveryPolicy alone answers whether the way is known, and the painted path follows that answer, also when the way is found during play. How the paint learns it is open; PERF.216 rebuilds the same painter, so decide it there first. First step: confirm in the game at the places above, Discovery on, way not found. Evidence: <storage>/topics/shaders-1221/land-painter/faults.md, scripts f1-f4.py beside it.

## Wider count 2026-12-24

PERF.216's contract counts 306 painted pairs with a secret exit (the first count left out pairs with an indoor or cave end); 88 of them also have a plain exit one way. Rule chosen: the bake leaves the pair's own line out; the game lays it when Discovery is off, when a secret exit of the pair is found, or when the room with the plain exit is mapped. Heights keep using walked_pairs() unchanged. <storage>/topics/shaders-1221/land-painter/contract.md, section 5.

## Count corrected 2026-12-24

368 painted pairs have a secret exit (64 pairs whose room has no plate are painted too). Dots and path stubs that exist only because of the secret way are hidden with it.

## Note 2026-12-24

Checked before pickup: the fix is in work under PERF.216, so nothing was built here and the ticket was not picked up. origin/perf/216-land-painter-1224 @ 6caa81fb20 (not on main) has the rule: bake/paint/secret_walks.py leaves each secret pair out of the base paint, src/runtime/world/land_place.gd lays it by DiscoveryPolicy.way_unknown() and follows policy changes. Found by reading that branch only; no Godot, tests, bake or pictures run. origin/perf/216-proof (last commit 12-24 19:00) is still moving; FIX.1642 lands with PERF.216.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
