# Agent efficiency: rules as scripts, not memory

Written 2026-10-22 by mume-00 (the desktop mountain session) after a day whose token use the user called "insane". The
user: "It seems agents keep forgetting what is good, what is bad, what is required and what is not. We likely need more
scripts, where stuff is programmed instead of just some instructions and memory." Another agent builds this; agree A, B
and F with the ThinkPad coordinator first (they touch shared tools: quick_gate.sh, run_all.sh).

**Agreed 2026-10-23** (the ThinkPad coordinator, and the user: "land the efficiency plan with your additions (H, the two
traps), then start a session to build G, A, B, F and H"). Built in that order by one session; D, E and C after.

## What the logs showed (measured, 2026-10-22)

Measured from the session's transcripts (~/.claude/projects/<project>/<session>/subagents/*.jsonl, the `usage` field of
each assistant event).

1. **A job's cost grows with its length squared.** Each step re-sends the whole context (read from the prompt cache at
   ~0.1x the input price). Fix-3 (the pits fix) ran 243 tool steps / ~400 model turns, its context grew to ~420k
   tokens, ~97M cache-read tokens in all. Its context was NOT logs: command outputs ~84k tokens (none over 8k), images
   ~37k (25 captures), its own thinking ~86k, code it wrote ~46k, the rest instructions and code reads. Most steps were
   reading bake/* in pieces to find which bake stage dug the pits.
2. **Workers use the 5-minute prompt cache; the main session the 1-hour one.** Of 62 worker turns after a pause of
   5-60 min, 61 rebuilt the whole cache (~18M tokens written at 1.25x). About 20% of the day's worker cost. The setting
   exists (`subagentPromptCacheTtl: "1h"` / CLAUDE_CODE_SUBAGENT_PROMPT_CACHE_TTL=1h) but writes cost 2x then; on the
   day's numbers it saves ~5%. The user: not yet. Keeping a big worker idle is the thing to avoid.
3. **Test runs set the pace.** Trial bake (world_bake.py, release.sh step 5): 635 s (surface 77 s, fine grid 155 s,
   planes and faces 229 s). Full suite (tests/run_all.sh, 370 tests): 1519 s, of which 1152 s summed over the tests was
   waiting for slots. A bake round = ~35-40 min, two thirds of it tests.
4. **The wrong tests ran.** A bake change only changes data/world; the 230 fast-tier tests never load the map and cannot
   see it, yet bake workers were told to run the full suite. Earlier workers ran ~10 hand-picked tests instead of the
   map tier, and three map-tier reds (entrances, redhorn_pass, camera_keep_out) reached main.
5. **Nothing says where in the bake a fault appears.** world_bake.py runs surface -> fine grid -> mountains -> planes and
   faces -> pits -> doors -> story passes with nothing kept between stages, so a worker reads the whole pipeline.
6. **Numbers and rules from memory were wrong** ("a bake takes an hour", "run the full suite"). Rules in memory notes and
   briefs drift; a script does the same thing every time.

## What to build (in this order)

**G. quick_gate.sh: never run a gate on a stale base (first: small, every agent hits it).** Another agent, 2026-10-22:
"The gate compared against a moved origin/main and ended up running tests for 979 changed files." quick_gate.sh takes
`git merge-base origin/main HEAD` with origin/main "as last fetched" (line ~62); a branch that merged a newer main than the
local ref, or one started before the H1 history rewrite, gets an old base and counts main's changes as its own. Fix:
fetch origin main before taking the base (skip with --no-fetch, offline); and above a limit (~150 changed files) refuse
with "base looks stale or rewritten: N files against X; git fetch origin main or give --base=REV" instead of running.
A test of the gate: a branch that merged a main newer than the local ref reports only its own files.

**A. `tools/quick_gate.sh --auto` (choose tests from the diff).** From `git diff origin/main...HEAD --name-only`:
- bake/*, tools/world_bake.py, tools/planes_faces_stage.py, data/world inputs -> a trial bake into the scratch folder
  (release.sh --out), `world_bake.py --verify`, then `tests/run_all.sh --tier=map` against the trial bake, compared with
  main's result (F). Report: reds new on the branch, reds shared with main.
- src/** or tests/** only -> the fast tier plus the map tests that name the changed files (a mapping file, or grep of
  preload/class names), no bake.
- docs only -> nothing.
Prints what it chose and why; `--dry-run` prints only that.

**B. `tools/handover_check.sh` (refuse a bad hand-over).** Fails unless: origin/main merged within N commits; `tools/store.sh
check` passes; `./run.sh --headless --import` done after that merge; A's result file exists for HEAD and has no reds beyond
main's; no claim of this session left open (tools/claim.sh). On success prints the paste-ready line for
docs/tasks/thinkpad-queue/TASK.md under "Done": branch, SHA, gate line, reds shared with main, what's left.

**F. Main's map-tier result per main SHA.** A stores main's map-tier result keyed by the main commit and trial-bake input
hash (storage, not the repo), so a branch comparison never reruns main.

**D. A fixed worker type `.claude/agents/bake-worker.md`.** model: sonnet. Its instructions: the rules below, the bake map
(next item), A and B as its only test/hand-over path. Briefs then carry only the task.

**E. `tools/agent_cost.py`.** The measurement above as a script: per worker, context size now, turns, cache read/write,
rebuilds after pauses; warns when a worker passes 250k context. Run at each status update.

**H. `tools/remote_gate.sh BRANCH [TESTS | --auto]` (the coordinator's gate on the desktop; added 2026-10-23).** The
ThinkPad lands but runs no Godot (thermal; its checkouts have no import cache), so every gate runs on the desktop
(`ssh arch`) in `~/mume/indemma-tests`, a detached test checkout. On 2026-10-22/23 the coordinator typed the same steps by
hand for each of nine branches and got them wrong twice. One command from the ThinkPad: refuse when that checkout is
dirty or mid-merge/bisect; `git fetch` and `git checkout --detach origin/BRANCH`; refuse when the branch does not
contain origin/main (say: merge main on the branch and push; never merge in the test checkout); `tools/store.sh pull`
and `check`; `./run.sh --headless --import`; `tools/quick_gate.sh` with the names given, or A's choice with `--auto`; clean
up the untracked `.uid` files the import leaves (they block the next checkout); print the gate line, the reds, and
whether each red is red on main too (F). Exit as quick_gate does (75: no slot). The test checkout is the only one it
touches.

Two traps that cost the coordinator time on 2026-10-22/23, for whoever builds G:
- **quick_gate.sh must refuse a tree with conflict markers or an unmerged index** (`git diff --check`, `git ls-files -u`):
  a gate ran 160 tests on a merge that had conflicted (three tests did not parse) and printed a near-pass.
- **An unknown test name fails the whole gate** with only "no test tests/NAME.gd" among the passing lines: say it first,
  and stop before running anything.
And two in tools/meshy_kit/install.py (not G's, but the same kind of silent damage; a small fix of its own):
- `record_provenance()` lists only the catalogue's files present in the worktree: run where the packs are not pulled
  (a fresh worktree), it drops every other item's files from data/asset-provenance.json. It must keep the recorded
  entries of files it cannot see (or refuse while the pack is not pulled).
- A `--only` run rewrites data/props/imported_pieces.json sorted (3370 changed lines for one new piece): keep the file's
  order and add the new pieces in place.

**C. Bake stage snapshots (biggest; pairs with test timing).** world_bake.py writes, per stage, the height field (npz)
and a short summary into the run folder; `--from-stage=NAME` reruns from a saved snapshot; the checks (check_pits, the
water banks, doors under land, verify's land parts) run on any snapshot. A fault is bisected ("appears after the
mountains") in one command, and a fix loop becomes 1-4 min instead of 10.5. Coordinate with docs/tasks/optimize/PLAN.md
(B6/B7 split the bake).

Also, small: a one-page **bake map** (docs/current/bake-pipeline.md may hold most of it): stage -> file -> what it writes
-> which check covers it. Attach it to D.

## Rules the scripts encode (for reference)

- One problem per worker; keep it for follow-ups on the same problem; a new problem gets a fresh worker.
- No big worker idles on a long run: start the run, end the turn, resume when it finishes.
- Logs go to files; the worker reads summaries and failing lines. At most 2 captures per round.
- Sonnet by default; Opus for real design or diagnosis.
- Bake changes: own checks while iterating (--self-check, --verify, check_pits, 2-3 tests of the subject); the map tier
  once at hand-over. Never the fast tier for a bake-only change. The ThinkPad's gate covers the rest.
- Measure, don't quote from memory.

## Test timing (the next track after A/B)

1. Per-test times from the last runs (suite-a3: storage/tmp/pits-fix3/suite-a3), the slowest 20, where the time goes
   (map load, bake read, render), the slot waits. The map tier's share of the 25 min.
2. Then: load the map once for many map tests (as the fast tier's shared runner does), cut or fix slow tests that guard
   little, a short bake tier under 5 min.
Check docs/tasks/optimize/PLAN.md first: parts may be planned there.
