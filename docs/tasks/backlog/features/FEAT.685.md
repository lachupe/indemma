---
id: "FEAT.685"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "External review pack, ingest, apply, propose and ticket_review external reviewer checks pass in unit tests"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_ext_review tests.test_verification_routes"
deep_check: "tools/quick_gate.sh --landing covering tool, doc-path, skill and verification-route tests"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga", "d2ec6d74-4c43-445e-aa12-aaa7b5768832"]
landed: "9e2582cb8c92 2026-12-20"
proven: "66a7f0dbec10 2026-12-20 test_adr_index.py,test_agent_skills.py,test_doc_tool_paths.py,test_ext_review.py,test_tools_outputs_not_in_docs.py,test_verification_routes.py"
proof_landing: "9e2582cb8c92 2026-12-20"
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "e287772f462b175dafa778424ce62ce569703f9ebf0b21bd5bd1919923345f37", "topic": {}, "checks": {"ticket-1": ["pass", "tools/ext_review.py write_bundle stores bundle.md and manifest.json under a run directory outside docs. tests/test_ext_review.py covers all four pack modes, marked templates, ledger and code link pinning."], "ticket-2": ["pass", "cmd_ingest resolves explicit and latest files. extract_marked_payload and validate_formal check matching IDs, JSON, scope and exact criteria before saving. Default CLI ingest leaves records untouched."], "ticket-3": ["pass", "tools/ticket_review.py apply checks the external slug pattern and includes caller, harness session and reviewer in self-review checks. tests/test_verification_routes.py covers spoofing and author exclusion."], "ticket-4": ["pass", "cmd_propose lists candidates and invokes status ask only with --ask. tests/test_ext_review.py covers nonvisual selection and nonblocking asks without mutation."], "ticket-5": ["pass", "docs/manual/README.md indexes external-review.md. Its ask-first rule agrees with docs/agent-workflow.md, the linked review skill and ADR 0437."], "fast_check": ["pass", "66a7f0dbec10 proof records passing test_ext_review.py and test_verification_routes.py."], "deep_check": ["pass", "66a7f0dbec10 proof includes ADR index, skills, doc paths, output location, external review and verification routes."], "test": ["pass", "tests/test_ext_review.py exercises bundle creation, marker validation, explicit apply, failed review reopening and nonblocking proposals. test_verification_routes.py checks reviewer identity."], "regression": ["pass", "Inspected shared ingest and apply. Direct ingest rejects advisory apply, and ticket_review.apply rechecks current records, identity, scope and criteria. The separate wrapper confirmation issue is tracked under FEAT.688."]}}
closed: "2026-12-20"
---

# FEAT.685 — External review bundle and ingest tool for third-party reviewers
## Goal and scope

Request: The user, 2026-12-19: "Ok, build it and propose and third party reviewer for some changes? Ask me first though, as I might be not there" (following the proposal to use ChatGPT Instant as a paste-and-download reviewer via self-contained Markdown bundles with public GitHub links and downloadable marked `.md` results).
Outcome: Add `tools/ext_review.py` supporting both advisory review bundles (`diff`, `logs`, `adr-audit`, and `--advisory` ticket bundles) and formal `ticket_review.py` ticket bundles (validated against `prepare` fingerprints and only written to ticket records when the user confirms with `--apply`), add explicit `external:<name>` reviewer support to `tools/ticket_review.py`, record ADR 0437, and document the ask-first, never-blocking `propose` workflow. Excludes automated browser/API scraping, private-channel messaging, and blocking queues when the user is away.
Depends on: none
Constraints: ADR 0371 (independent review per new ticket, exact criteria and scope fingerprints, no implementer self-review), ADR 0160 (reviewer selection), ADR 0400 (records live on `ledger`, never on a code branch), Principle 0 (no comments in code), Principle 7 (no literal absolute home or temp paths in committed files).
Constraints: ADR 0371 (independent review per new ticket, exact criteria and scope fingerprints, no implementer self-review), ADR 0160 (reviewer selection), ADR 0400 (records live on `ledger`, never on a code branch), Principle 0 (no comments in code), Principle 7 (no absolute home or temp paths in committed files).

Fact and owner: none (tooling and process only; touches no `docs/contracts/facts.json` fact).

## Acceptance

- `tools/ext_review.py pack ticket|diff|logs|adr-audit` writes bundles under `<storage>/reports/ext-review/<run_id>/bundle.md` (never `docs/`), includes `INDEMMA-REVIEW-BEGIN:<run_id>` / `END` output instructions, pins GitHub blob links to `ledger` for record paths and `main`/commit SHA for code paths, and saves `manifest.json`.
- `tools/ext_review.py ingest` locates a given file or the newest marked `.md` in download folders, validates run ID, markers, JSON, and formal criteria/scope fingerprints, saves reports under `<storage>/reports/ext-review/<run_id>/`, and never mutates ticket records unless `--apply` is explicitly passed.
- `tools/ticket_review.py apply --reviewer=external:<slug>` accepts external reviewers matching `^external:[A-Za-z0-9._-]{2,40}$`, rejects arbitrary unprefixed spoofing, and preserves all existing session, self-review, scope, and criteria checks.
- `tools/ext_review.py propose` lists suitable non-visual review candidates without mutating tickets and optionally sends a non-blocking `status.py ask --to=user` prompt when `--ask` is passed.
- `docs/manual/external-review.md`, `docs/manual/README.md`, `.claude/skills/indemma-review/SKILL.md`, `docs/agent-workflow.md`, and ADR 0437 record the workflow and the ask-first, never-block rule.

## Validation

test_ext_review.py
test_verification_routes.py
test_doc_tool_paths.py
test_agent_skills.py
test_adr_index.py
test_tools_outputs_not_in_docs.py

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

## Independent review 2026-12-20 · 9e2582cb8c92 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · tools/ext_review.py write_bundle stores bundle.md and manifest.json under a run directory outside docs. tests/test_ext_review.py covers all four pack modes, marked templates, ledger and code link pinning.
- ticket-2 pass · cmd_ingest resolves explicit and latest files. extract_marked_payload and validate_formal check matching IDs, JSON, scope and exact criteria before saving. Default CLI ingest leaves records untouched.
- ticket-3 pass · tools/ticket_review.py apply checks the external slug pattern and includes caller, harness session and reviewer in self-review checks. tests/test_verification_routes.py covers spoofing and author exclusion.
- ticket-4 pass · cmd_propose lists candidates and invokes status ask only with --ask. tests/test_ext_review.py covers nonvisual selection and nonblocking asks without mutation.
- ticket-5 pass · docs/manual/README.md indexes external-review.md. Its ask-first rule agrees with docs/agent-workflow.md, the linked review skill and ADR 0437.
- fast_check pass · 66a7f0dbec10 proof records passing test_ext_review.py and test_verification_routes.py.
- deep_check pass · 66a7f0dbec10 proof includes ADR index, skills, doc paths, output location, external review and verification routes.
- test pass · tests/test_ext_review.py exercises bundle creation, marker validation, explicit apply, failed review reopening and nonblocking proposals. test_verification_routes.py checks reviewer identity.
- regression pass · Inspected shared ingest and apply. Direct ingest rejects advisory apply, and ticket_review.apply rechecks current records, identity, scope and criteria. The separate wrapper confirmation issue is tracked under FEAT.688.
