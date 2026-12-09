---
name: indemma-context-check
description: >-
  Check how full this session's context is and, past about 35-40 %, write a short state note at a clean point and keep
  working (never wait for a /compact); after any compaction, come back through start-session (rules, settings, skills,
  goals read again). Use when the
  user or the coordinator says "check your context", "context check", "compact", "you are getting long", before starting
  a long new job, after a big tool output, or when replies slow down or the session forgets what it agreed.
---

# Context check

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).
Why: each step re-reads the whole context, so cost and slips grow with it (AGENTS.md principle 4); a long session also
drifts from the rules it read at its start.

1. **Measure, don't guess.** Claude Code: the user's `/context` shows the share; if you cannot see it, ask the user once
   for the number, or count: past ~35-40 % is a session with several long tool outputs, many file reads, or hours of
   turns. Codex: its own context indicator. Under the line: say so in one line and carry on.
2. **Over the line: reach a clean point, do not stop.** Finish or park the current step: commit WIP on your branch with a short
   state note (what is done, what is next, the SHAs, the open hand-overs), push it; never leave an unpushed change or a
   job you started running unwatched.
3. **Write the summary for the user** (in the chat, plain words, game terms; a few lines each):
   - what landed or was handed over (branch @ SHA), what waits for whom;
   - what is running now (jobs, workers, packages) and where its result will appear;
   - the decisions waiting for the user, each standing on its own;
   - the one next step after the reset.
   Put the same into the place the session keeps its state (its handover note, ticket or BLOCKS.md row), so the
   compaction loses nothing. Where the state store is set up, the note also goes to the board:
   `tools/status.py note --topic=TOPIC TEXT` (docs/manual/status-board.md).
4. **Keep working; never wait for a compaction.** The user (2026-12-02): "It's effectively stops session from executing
   further, beause it waits for the user to enter /compact". So after the note, carry on with the next step at once.
   Claude Code compacts by itself when the context fills, and the user may run `/compact` whenever it suits them: at
   most one line saying "a /compact would suit here (note written)", never as a question, never as the end of a turn,
   never holding work, hand-overs or replies for it. Codex: same, a fresh session only when the user starts one.
   Workers you briefed are not compacted; they end and a fresh one continues from the note (principle 4).
5. **Refresh the setup after the compaction** (and whenever the user asks to "check context" or "reload rules", even
   under the line: that ask means this step, not a tidy-up of scripts), in this order, nothing else first:
   - skill indemma-start-session, ALL its steps: goals, roadmap, your role AND your role's pages read in full (step 2),
     where state lives, and step 7, the audit of the rules your summary, memory and handover carried over;
   - AGENTS.md in full (the standing rules) and your own memory/instruction files if the harness has them;
   - the skill list (`.claude/skills/*/SKILL.md` descriptions; Codex `.agents/skills/`), so the right skill is picked;
   - `tools/machine.sh --show` (machine settings: slots, jobs, scratch, CAPTURES, ROLE);
   - your state note from step 3, then `git status` and `git log -1` in your worktree.
   Then tell the user in a few lines what the reload changed: the pages you read, and the carried-over rules you
   corrected or dropped (none is an answer too). Then say in one line what you will do next and for which goal, and do it.
