# 0298 — Old GPUs and the release: first preset by a launcher table, crash reports asked each time, 20 fps floor and one frame of input delay, dates
Status: superseded by 0465
Date: 2026-12-09   Decided by: the user
Tags: release, render, perf, start-up, launcher   Tickets: FEAT.573, FEAT.567, FEAT.566, FEAT.569, PERF.64, FIX.996

## The user's words
On the open decisions of the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, "Decisions for the user"), by number:

2, the preset on an adapter we do not know:
> "I'd propose forward+, may be a sort of calibration though? Query gpu generation, shaders amount, ram amount and have a very rough table saying - noice, go ultra?
> This should be launchers job to do.
>
> Otherwise as default, it's set to forward+, but in something like usual arch settings. Not everything max, but main nice features enabled."

3, what a crash report may send:
> "Agreed, ask the user always though. If he is ok with a crash report sending. This may go around the consent for the program. Consent for the program may be used to send the report. But no private stuff! No names, any private numbers, files. What else?"

4, the dates:
> "No hard dates, we will align on the go. Aim for 2-17 as feature freeze, till 12-22 as stabilization and heavy testing, 22 as release.
> But we can adjust."

6, the plain land's look (flat class colours with relief light, no ground pictures):
> "Sounds ok"

8, the tester's availability:
> "No idea, what you talking about - align with coordinator. In general "join" bakes, do not interfere too much. This work is prio 2 today"

10, Compatibility on the bar machine:
> "Land shader goes to separate session, i hope we will resolve the 16 limitation there"

11, the frame rate that counts as playable:
> "I see 20 as bare minimum for everything. 30 would be great.
> Very important is the time it takes for the game to process user input and send it and to process game output and show it.
> For real PK back in the day, i'd say 0ms delay is the goal :D
> Nowadays, we just need to be very careful and not add more then a frametime of 30fps"

13, a Mac of our own:
> "Nope, not yet at least"

## Context
The plan left nine decisions to the user after the Mac's start-up crash (FIX.996, ADR 0292). Decisions 1, 5 and 7 were answered
on 2026-12-08 (ADR 0292, ADR 0293, the land study). Decision 9 (a worker from the bake track) is void: the track has its own
session. "2-17" is read as 2026-12-17.

## Decision
1. **First start's preset.** The launcher decides it, before the game starts, from a rough table over what it can ask the
   machine (GPU generation, RAM); a machine the table rates high is offered the top preset. A machine the table does not
   know starts on Forward+ with a middle preset: the main features on, not everything at its maximum. The fragile list
   (`data/render/adapter_rules.json`, FEAT.556) stays and wins over the table. Built as FEAT.573.
2. **Crash reports.** The player is asked every time before a report is sent. The ask does not need the data programme's
   consent, and that consent may be the ground a report is sent on; it never replaces the ask. A report holds nothing private:
   no names, no private numbers, no files. Built as FEAT.567.
3. **Dates.** No hard dates. Aim: feature freeze 2026-12-17, stabilisation and heavy testing to 2026-12-22, release
   2026-12-22; adjusted as we go.
4. **The plain land** for Minimum (flat class colours with relief light) is accepted in principle and judged on pictures
   (FEAT.566).
5. **Compatibility on the bar machine** is not decided here: the land shader has its own session, which is to bring the land
   under the 16 texture inputs of ADR 0293. FEAT.566 and PERF.62 belong to that session.
6. **Frame rate.** 20 frames a second is the bare minimum everywhere, the bar machine included; 30 is the aim.
7. **Delay.** The time from the player's input to the command being sent, and from the game's output arriving to it being
   shown, matters more than the frame rate. The client adds at most one frame of 30 fps (33 ms) to either; the aim is
   none. Measured and guarded by PERF.64.
8. **No Mac of our own** for now. Mac proof rides the releases, through the landing coordinator and the tester.
9. **Priority.** On 2026-12-09 this work is second to the bug hunt and its bake: it joins their bakes and does not compete
   with them for the test machine.

## Why
Not recorded beyond the words above.

## Consequences
- Refines FEAT.556: the adapter rule stays for known fragile adapters; the default for the unknown ones is FEAT.573's table.
- Refines ADR 0292 item 2: "playable" on the bar machine is 20 frames a second.
- FEAT.567's list of what a report must not hold: names (player, character, profile, machine, account), the game's text and
  typed commands, pass phrases, addresses (network, e-mail), paths and file names (they carry the account name), file contents,
  window titles, serial numbers and hardware ids, the install id. Proposed by Fable on the user's "What else?"; the user may add.
- Open: what "shaders amount" in the user's words for the table means (read as: how much the machine has to compile, or its
  shader limits); FEAT.573 decides it with the user.

## Sources
The user's answers of 2026-12-09 to the plan's section 9; docs/plan/hardening-old-gpus-draft.md; FIX.996; ADR 0292, ADR 0293.
