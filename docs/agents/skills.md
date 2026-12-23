# Skills by group

Skills are procedures, loaded only when a job needs them (ADR 0412). AGENTS.md names the groups; this page names
each skill in one line. A skill's one body is `skills/<group>/<name>/SKILL.md`, the group folder named after its
section here (session, tickets, landing, map, models, play, research, knowledge). Claude Code keeps individual
shortcuts through `.claude/skills/<name>`. Codex discovers only `.agents/skills/indemma-index` and reads the selected
body on demand. Run `tools/agent_types.py` to update links and `tools/agent_types.py --check` to verify them.

## Session and board

Starting, keeping and ending a session; the board, reports and the plan.

- indemma-index — find the procedure for a task in this catalogue.
- indemma-start-session — start or reset a session: goals, roadmap, role, where state lives.
- indemma-context-check — context past 35-40 %: state note at a clean point, keep working.
- indemma-channel — board messages, questions, acks, waiters, PLEASE LAND and LANDED.
- indemma-deepseek — peak price check before a DeepSeek run; offer something else while it is costly.
- indemma-report — the user's standing status report in its fixed format.
- indemma-track-check — hold the discussion to the track goal at resume, steering, dispatch, landing and review.
- indemma-goals — goals and progress from tickets and landings.
- indemma-roadmap — the now / next / later roadmap and where an idea belongs.
- indemma-overnight — run the project as coordinator while the user is away.
- indemma-cleanup — free disk; remove landed worktrees, scratch and stopped jobs.

## Tickets and review

Records, priorities, refinement, review and the user's acceptance.

- indemma-take-ticket — pick a ticket, claim it, leave it in its true state (never plain open).
- indemma-task-records — create, find, update and stage tickets; record decisions as ADRs.
- indemma-refine — clarify a topic or ticket before implementation; observable acceptance.
- indemma-review — independent review of new tickets before closure.
- indemma-prioritize — priority and goal of tickets by one set of rules.
- indemma-intake-requests — pull players' requests from the requests Worker and file them.
- indemma-verify-tickets — check landed tickets by off-screen pictures before the user.
- indemma-acceptance — the user's acceptance round: collect, show, apply verdicts.

## Branches, landing and release

Finishing a branch, the coordinator's batch and bake, the store and shipping.

- indemma-gate-and-hand-over — a worker finishes a branch: tests, gate, push, PLEASE LAND.
- indemma-run-batch — the coordinator's landing batch: package, bake, resume, land.
- indemma-found-and-bake — the found layer and release bake; does a branch need a bake.
- indemma-gdscript — write or review GDScript: the style page, engine API lookup, the diff scan, the gate.
- indemma-store-and-machine — the store, packs, keep/ and storage/, machine.conf and slots.
- indemma-where-files-go — repo, knowledge, store, keep/ or storage/ for a file.
- indemma-profiling — fps, frame time and stutters: perf_quick, Tracy, perf tours.
- indemma-release — ship to players: promote, build, sign, publish, roll back.

## Map and places

Rooms, layouts and the look of places.

- indemma-map-edits — move, size or house rooms by hand (MAPEDIT tickets, hand specs).
- indemma-new-map-intake — take a new MMapper map export in (rekey, found, stamps).
- indemma-curate-rooms — dress a zone room by room: props, murals, ceilings, floors.
- indemma-looksmaxing — a place from its words, terrain, routes and buildings, verified on screen across scales.
- indemma-place-assets — make a room or entrance draw a model; hand specs, wall kits.

## Models and assets

Asking for, making, fixing, rigging and cataloguing models.

- indemma-request-model — the model request list: is it wanted or built, add a row.
- indemma-create-models — a new model from wish to kept file (Meshy, picture batch).
- indemma-picture-batches — write, render and judge a picture batch for models.
- indemma-body-pictures — four Tripo multi-view pictures of a player body: A-pose, five open fingers, measured proportions.
- indemma-fix-models — the allowed edits on a generated model; triangle caps.
- indemma-import-meshy-kit — split a Meshy kit GLB into props.
- indemma-tripo-bodies — Tripo downloads in as creature bodies; pin them on mobs.
- indemma-rig-and-animate — rig a body, check its skeleton, give it clips.
- indemma-manage-assets — keep the catalogues true: placed, wanted, unplaced, released.
- indemma-blender — run Blender headless; the allowed Blender jobs.

## Play and pictures

The live game, the picture machine and what players' clients learn.

- indemma-live-play — whole-session tests: the stand-in MUME, or online with the user there.
- indemma-take-pictures — the laptop's picture job from the coordinator's views lists.
- indemma-apply-finds — apply players' play updates (items, exits, mobs) to the data.

## Research

- indemma-research — a study from question to recorded finding: rooms' words, web, engineering.

## Knowledge

The knowledge repo: what goes there, its folders, finding and filing studies, publishing.

- indemma-knowledge — what the knowledge repo holds and how to find what is known before new research.
- indemma-file-knowledge — file and commit a study, reading or prompt, then publish it with tools/knowledge_push.sh.
