---
id: "BAKE.171"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.171 — A merged repair runs the whole preflight again: parts whose inputs did not change are asked once more, 121 of the 300 minutes of the 13:00 package on 22 December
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

## Goal and acceptance

Outcome: when a repair is merged into a stopped package, the preflight asks again only the parts whose inputs moved. Measured in bake1300 (<storage>/packages/bake1300/steps.log): five preflights, four of them whole, 33 to 35 minutes each. bake1300 merged its last repair (three files: step_folders.py, release.sh, one test) at 16:53 and asked 697 Python modules, the side probe, the rehearsal bake and 26 map edit files again. Today only the rehearsal bake knows a tree that passed. In scope: the parts of tools/preflight.sh (Python modules, map-bound files, map edit files, input guards, side probe) and the phases sync, specs, found, bands of tools/land_package.sh, which all start again when the merge brings a commit. Acceptance: a part is left out only on a proof that nothing it read has moved, never by a list kept by hand; a red or cut-off part is always asked again; the log says for every part 'asked' or 'held from HH:MM'; a repair that touches no map edit file and no layout code asks for no layout; a changed test module or a file it read asks that module again. Tests with a made-up tree for each. BAKE.158 makes one map question of the many; this ticket leaves out the repeats.
