---
id: "FIX.2189"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2189 — Background jobs that read files leave one small object per file in memory (engine fault): find ours that still do
## Goal and scope

Request: follow-up of FIX.2175, named by its review 114 on 2026-12-28; no words of the user.
Fact, measured by a small reproduction (2175-findings.md): Godot 4.7.2 leaves one RefCounted for each resource a single WorkerThreadPool.add_task job loads from disk; main thread, Thread, add_group_task and files already in memory leave none.
Outcome: no job of ours that runs during play loads uncached resources that way.
To look at: shader_warmup.gd:1060 and 2079 (by name only), small_town, map_filler, sync_map, tile_ring, inspector, minimap and the owners of JobQueue. SoundEngine.read_file reads files, not resources: probably not touched.

## Acceptance

- Every add_task job is listed with what it loads; for each that loads resources during play the leftover objects are counted over a walk of 50 rooms.
- Those that grow are cured as FIX.2175 was (in memory before the job starts), with a test red first.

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

## Decisions and evidence

29 Dec: no job was found that grows by its reads: a windowed walk of 50 rooms had 0 disk loads inside single jobs, 0 inside group tasks, 0 leaked instances at exit (one walk, no positive control for the counter). Review 163 finds this enough to close. The possible hang of many single jobs is FIX.2339.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
