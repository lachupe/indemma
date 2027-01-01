---
id: "FIX.2518"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close the tickets, I will reopen if needed", "day": "2027-01-02", "source": "chat with the Optimization session", "recorded_by": "8378c501-9248-5fc2-ba5e-bacd848d9b91"}
closed: "2027-01-02"
---

# FIX.2518 — On Windows the game takes the most memory the system could ever give for the memory that is free, so its room store never shrinks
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

## Found 2027-01-01 in a player's log

Found with FIX.2517 when the user asked: "75 GB? How comes?" - OS.get_memory_info()['available'] on Windows is CommitLimit (RAM plus page file), a constant; godot source platform/windows/os_windows.cpp get_memory_info(). On a 64 GB PC it says 75138 MB from the first to the last line. 'free' is PhysicalAvailable, the RAM that is really left. - MemoryBudget.available_bytes() uses 'available' wherever /proc/meminfo is missing. So on Windows the 'half of what is available' limit never bites, the low-water mark never comes, and nothing is given back when other programs fill the RAM: the room cache keeps its 50 % share of all RAM. - Same field: StartPick.this_machine(), QuitExit's check, SystemReport and the SHADER lines of the warm-up. ProcessMemory gives -1 for the game's own memory on Windows, so our logs cannot show a shortage there. Read in code and one log; no run on Windows yet. Wanted: one place that tells the free RAM on every system ('free' on Windows; macOS to be looked at), all callers through it, and the game's own memory on Windows in the logs.

## Done on fix/2518-windows-memory-0101 (2027-01-01)

Free RAM is read in one place, MachineMemory.available_in: MemAvailable where there is /proc/meminfo, else the engine's 'free'. Through it now: the room cache and textures (MemoryBudget), the launcher's choice at start (StartPick), QuitExit, the SHADER lines and machine_available_mb of the 10 s records, which was -1 on Windows. macOS, read in Godot's os_unix.cpp: 'free' is RAM less what programs hold, 'available' adds swap, so 'free' is right there too; no macOS release, not run. What changes for players: on Windows the room cache gets smaller when little RAM is free and gives rooms back under the low-water mark; 'prepare the whole world' and the rock faces may start switched off where the player has not chosen them (for example 16 GB with about 8 GB free), the rule Linux has always had. On Linux StartPick, QuitExit and the SHADER lines read MemAvailable instead of free RAM plus free swap, so the launcher's suggestion can change there too. Independent review 2027-01-01: one red (the generated table in where-things-are-decided.md), fixed; a forbid pattern in the facts row stops a new reader of the engine's figure. Not in this change: the game's own memory on Windows, a ticket of its own.

## Seen in Godot's Windows build under Wine (2027-01-01)

The official 4.7.2 Windows build, run under Wine on a machine with 31226 MB RAM and 30719 MB swap: 'available' is 61946 MB (their sum) before and after the program takes 1024 MB; 'free', and so MachineMemory.available_bytes, goes from 7168 to 5669 MB (other programs were running too). No /proc/meminfo there, and machine_available_mb is filled. Wine is not Windows: the last proof is a Windows player's next log, in which machine_available_mb moves. Program: <storage>/perf/radeon-0101/winmem.

## Handed over (2027-01-01)

fix/2518-windows-memory-0101 @ 8a0efa4c59, the user: 'Finish the fix and land?'. Landing gate red only in old_kit_smoke (room 101801, MAPEDIT.1857, red on main) and in test_project_audit for a record another session was writing; its failing classes pass on the same tip since. After landing: needs a Windows player's log in which machine_available_mb moves.

## Note 2027-01-02

Landed on main in 5e33110f7b (2027-01-02). Open until a Windows player's log with the next release shows machine_available_mb moving.

## Closed by the user, 2027-01-02

> Close the tickets, I will reopen if needed

Source: chat with the Optimization session. Recorded by 8378c501-9248-5fc2-ba5e-bacd848d9b91.
