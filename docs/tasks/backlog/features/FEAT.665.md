---
id: "FEAT.665"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_agent_skills.py and tests/test_knowledge_push.py pass: every skill linked from both paths with no stale link, and the knowledge push fast-forwards only"}
topic_plan: "self"
fast_check: "tests/test_agent_skills.py tests/test_knowledge_push.py"
deep_check: "none (tools and docs only, no bake)"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "463dedd3-6e37-4dea-8700-09130f7a0ea1", "Board and orga", "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485"]
landed: "a192d224716b 2026-12-20"
proven: "a192d224716b 2026-12-20 test_agent_skills.py,test_agent_types.py,test_doc_tool_paths.py,test_knowledge_push.py,test_session_brief.py,test_workspace_links.py"
proof_landing: "a192d224716b 2026-12-20"
review: {"reviewer": "01a29301-1467-75b3-ab45-eb687a032232", "model": "GPT-6", "day": "2026-12-20", "scope": "533b6e3c4a84fe4f9cfb4dbe004b6f841fd3a08b08de6c8f7ba8fdeb212d456b", "topic": {}, "checks": {"ticket-1": ["pass", "At a192d224716b git ls-files lists all 43 SKILL.md bodies under skills in the eight groups in docs/agents/skills.md. OnDemand checks index coverage."], "ticket-2": ["pass", "python3 tools/agent_types.py --check exited 0. tests/test_agent_skills.py exercises missing, stale and moved links, duplicate groups and preservation of real folders. ADR 0442 and FEAT.694 supersede the individual Codex shortcuts in merged main."], "ticket-3": ["pass", "Verified all 43 .claude/skills paths resolve through the workspace. The Codex workspace now exposes indemma-index as decided in ADR 0442."], "ticket-4": ["pass", "tools/knowledge_push.sh fetches and rebases before checking ancestry and merging with --ff-only. Seven bare-origin tests verify rebase history, branch forwarding, concurrent commits, unchanged origin after divergence, conflict or dirty tracked files, and a no-op."], "ticket-5": ["pass", "docs/agents/skills.md lists indemma-knowledge and indemma-file-knowledge in Knowledge. Their grouped bodies cover discovery, layout, exclusions, prompts, study write-ups and branch publication."], "fast_check": ["pass", "Independent rerun at a192d224716b through tools/godot_slot.sh passed all 18 tests in tests.test_agent_skills and tests.test_knowledge_push."], "deep_check": ["pass", "Only the publisher and its regression test changed in a192d224716b. No bake or game data changed."], "test": ["pass", "AgentSkills follows every relative link in both trees at the reviewed SHA. KnowledgePush compares bare origin refs after success and refusal. Both suites passed."], "regression": ["pass", "The prior race is fixed at tools/knowledge_push.sh line 71. It now pushes the captured commit to refs/heads/main without force. test_concurrent_local_commit_stays_local injects a new commit before push and confirmed it remained local while the bare origin received only the inspected commit. No caller or landing sequence changes in the fix."]}}
closed: "2026-12-20"
---

# FEAT.665 — Skills in folders by group, a knowledge push tool and knowledge skills
## Goal and scope

Request: the user, 2026-12-18: "Move them around in folders, Add the tool you mentioned, add skills for handling knowledge."
"Them" are the indemma-* skills, flat in .claude/skills/<name>/SKILL.md; the user wants them in folders by expertise area, to
reduce context. "The tool" is a script that publishes the knowledge repo to its main branch, because Claude Code's auto-mode
guard refuses a bare `git push` to a repo's main.
Outcome: (1) each skill's one body lives in `skills/<group>/<name>/SKILL.md`, the groups those of docs/agents/skills.md (ADR
0412); `.claude/skills/<name>` (Claude Code) and `.agents/skills/<name>` (Codex) are relative links made by one tool;
(2) `tools/knowledge_push.sh [BRANCH]` fetches, rebases local commits onto origin/main, fast-forwards main (optionally to BRANCH)
and pushes main, refusing anything not a fast-forward; a workspace script (not in the repo) adds the allow rule for it;
(3) one or two skills in a knowledge group on what goes into the knowledge repo, its layout, filing, publishing and finding.
Depends on: FEAT.656 (landed: tools/workspace_links.py, tools/agent_types.py).
Constraints: ADR 0412 (skills on demand, the index names each once under a group), ADR 0418 (one neutral source, generated
native forms), ADR 0094/0096 (knowledge only in indemma-knowledge); no copies of a skill body; no comments in code.

Fact and owner: skill discovery links have no fact row; their owner is tools/agent_types.py (the generated harness forms; the source tree `skills/` is the truth).

## Acceptance

- Every skill body is at `skills/<group>/<name>/SKILL.md`, one group folder per group of docs/agents/skills.md, and nowhere else.
- `.claude/skills/<name>` and `.agents/skills/<name>` are relative links to it, made by `tools/agent_types.py`; its `--check`
  and tests/test_agent_skills.py fail on a missing, wrong or stale link.
- `/indemma-<name>` still resolves: `.claude/skills/<name>/SKILL.md` reads through the link, also through the workspace links.
- `tools/knowledge_push.sh` pushes the knowledge checkout's main by fast-forward only, rebases local commits onto origin/main
  first, takes an optional branch to fast-forward main to, and refuses a branch that is not a fast-forward; tested on a temp
  bare repo (tests/test_knowledge_push.py).
- A knowledge skill (group "Knowledge" in docs/agents/skills.md) covers what goes there, the layout, filing a study, reading
  or prompt, publishing with the tool, and finding existing knowledge first.

## Validation

Fast: tests/test_agent_skills.py, tests/test_knowledge_push.py, tests/test_workspace_links.py,
tests/test_agent_types.py, tests/test_doc_tool_paths.py, tests/test_session_brief.py; tools/project_audit.py links.
Deep: none needed (tools and docs only, no bake).

## Decisions and evidence

Folder names (decided by the fixer, 2026-12-18): session, tickets, landing, map, models, play, research, knowledge.
The source tree is top-level `skills/`, three folders deep like `.claude/skills/<name>/`, so a skill's `../../../docs/...`
links read the same from both paths; the only links between skills (`../indemma-review` and the like) stay inside the
tickets group, so they resolve from both too. The links went into tools/agent_types.py rather than tools/workspace_links.py:
it already writes and checks each harness's generated form, while workspace_links.py links the workspace to a checkout.
Publishing the knowledge repo: the allow rule `Bash(tools/knowledge_push.sh:*)` is added by the user's own workspace
script, not by the branch.

## Handoff / resume

Updated: 2026-12-18
Commit: see branch feat/skill-folders-1218
Implemented: see acceptance
Validation: see the hand-over
Next action: land, then refresh the workspace links
Blockers / unverified: none

## Independent review 2026-12-20 · 8ca66573fafb 2026-12-20 · GPT-6 · 01a29301-1467-75b3-ab45-eb687a032232

- ticket-1 pass · git ls-files at 8ca66573fafb lists all 43 SKILL.md bodies under skills in the eight groups in docs/agents/skills.md. OnDemand checks index coverage.
- ticket-2 pass · python3 tools/agent_types.py --check exited 0. tests/test_agent_skills.py exercises missing, stale and moved links, duplicate groups and preservation of real folders.
- ticket-3 pass · Compared all 43 workspace .claude/skills and 43 .agents/skills SKILL.md files byte for byte with their grouped bodies. All matched. FEAT.694 owns the later Codex index change under ADR 0442.
- ticket-4 pass · tools/knowledge_push.sh fetches and rebases before checking ancestry and merging with --ff-only. The six bare-origin tests verify rebase history, branch forwarding, unchanged origin after divergence, conflict or dirty tracked files, and a no-op.
- ticket-5 pass · docs/agents/skills.md lists indemma-knowledge and indemma-file-knowledge in Knowledge. Their grouped bodies cover discovery, layout, exclusions, prompts, study write-ups and branch publication.
- fast_check pass · Gate indemma-gate-2993628/python logs show test_agent_skills.py 11 OK and test_knowledge_push.py 6 OK. Both are in the landing proof for 8ca66573fafb.
- deep_check pass · Diff from 90b2ea087e changes workflow files, docs, tools and tests only. No bake or game data changed.
- test pass · AgentSkills follows every relative link in both trees. KnowledgePush compares bare origin refs after success and refusal. Both suites passed.
- regression fail · tools/knowledge_push.sh lines 65–73 reads target but pushes mutable main:main. In the temporary bare KnowledgePush fixture I injected a concurrent empty commit immediately before git push. Origin received 9912ea9d5 instead of approved 4ea1d10b2, then the script exited 1 after publishing the other commit. Push the captured target to refs/heads/main without force and test this interleaving. The skill moves preserve the landing test list and order, and project_audit and doc tests now scan skills/.

## Independent review 2026-12-20 · a192d224716b 2026-12-20 · GPT-6 · 01a29301-1467-75b3-ab45-eb687a032232

- ticket-1 pass · At a192d224716b git ls-files lists all 43 SKILL.md bodies under skills in the eight groups in docs/agents/skills.md. OnDemand checks index coverage.
- ticket-2 pass · python3 tools/agent_types.py --check exited 0. tests/test_agent_skills.py exercises missing, stale and moved links, duplicate groups and preservation of real folders. ADR 0442 and FEAT.694 supersede the individual Codex shortcuts in merged main.
- ticket-3 pass · Verified all 43 .claude/skills paths resolve through the workspace. The Codex workspace now exposes indemma-index as decided in ADR 0442.
- ticket-4 pass · tools/knowledge_push.sh fetches and rebases before checking ancestry and merging with --ff-only. Seven bare-origin tests verify rebase history, branch forwarding, concurrent commits, unchanged origin after divergence, conflict or dirty tracked files, and a no-op.
- ticket-5 pass · docs/agents/skills.md lists indemma-knowledge and indemma-file-knowledge in Knowledge. Their grouped bodies cover discovery, layout, exclusions, prompts, study write-ups and branch publication.
- fast_check pass · Independent rerun at a192d224716b through tools/godot_slot.sh passed all 18 tests in tests.test_agent_skills and tests.test_knowledge_push.
- deep_check pass · Only the publisher and its regression test changed in a192d224716b. No bake or game data changed.
- test pass · AgentSkills follows every relative link in both trees at the reviewed SHA. KnowledgePush compares bare origin refs after success and refusal. Both suites passed.
- regression pass · The prior race is fixed at tools/knowledge_push.sh line 71. It now pushes the captured commit to refs/heads/main without force. test_concurrent_local_commit_stays_local injects a new commit before push and confirmed it remained local while the bare origin received only the inspected commit. No caller or landing sequence changes in the fix.
