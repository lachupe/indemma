---
id: "FEAT.688"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Turnkey ChatGPT review wrapper, clipboard fix, three-dot diff, download/paste watcher and confirm-apply pass unit tests"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_chatgpt_review tests.test_ext_review"
deep_check: "tools/quick_gate.sh --landing covering tool, convention, doc-path and audit tests"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga", "d2ec6d74-4c43-445e-aa12-aaa7b5768832"]
landed: "9e2582cb8c92 2026-12-20"
proven: "5d272b7b70d3 2026-12-20 test_chatgpt_review.py,test_doc_tool_paths.py,test_ext_review.py,test_file_sizes.py,test_project_audit.py,test_tools_conventions.py"
proof_landing: "9e2582cb8c92 2026-12-20"
stage: "live"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.688"
---

# FEAT.688 — Turnkey interactive ChatGPT review wrapper with pasteable prompt, working clipboard and download watcher
## Goal and scope

Request: The user, 2026-12-20: "I want a script which makes all the manual work for me, Preferably just gives me something to copy and paste here" (after hitting `Clipboard: unavailable (copy file manually)` when running `ext_review.py --copy`).
Outcome: Add `tools/chatgpt_review.py` as a turnkey one-command wrapper on top of `tools/ext_review.py` (FEAT.685, ADR 0437), fix `wl-copy` pipe hangs in `copy_to_clipboard` with an OSC 52 `/dev/tty` fallback, and change `pack_diff` to use three-dot merge-base diffs (`base...head`) so newer commits on `main` never produce reverse diffs.
Depends on: FEAT.685
Constraints: ADR 0371 (independent review per new ticket, exact criteria/scope checks), ADR 0400 (records on `ledger`), ADR 0437 (third-party reviews ask first, never block, `--apply` confirmation), Principle 0 (no comments in code), Principle 7 (no literal absolute home or temp paths in committed files).

Fact and owner: none (tooling and docs only; touches no `docs/contracts/facts.json` fact).

## Acceptance

- `tools/ext_review.py:copy_to_clipboard` passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` so `wl-copy` returns immediately instead of hanging on its forked daemon, and falls back to OSC 52 on `/dev/tty` when local clipboard binaries are unavailable.
- `tools/ext_review.py:pack_diff` computes `git merge-base` and diffs `merge_base..head` so newer commits on `main` never show up as reverse diffs, handling 0 commits ahead cleanly.
- `tools/chatgpt_review.py` provides an interactive 1-key menu (bare Enter picks the recommended default) and direct target flags/args (`TICKET_ID`, `--diff`, `--branch`, `--adr`, `--logs`).
- Builds both full `bundle.md` and a compact pasteable `prompt.md` with pinned GitHub links (inlining small bundles <= `--inline-kb`, summarizing larger diffs/tickets/ADRs with `bundle.md` fallback path), copies to clipboard immediately, and prints the prompt framed.
- Automatically watches download folders for a newly downloaded marked `.md` matching `<run_id>` (ignoring `.crdownload`/`.part`/`.tmp`/`.download` and requiring both BEGIN and END markers) OR accepts a pasted reply or file path on stdin (auto-completing on `INDEMMA-REVIEW-END:<run_id>`).
- Validates and saves results under `<storage>/reports/ext-review/<run_id>/`, prints findings/verdicts, and prompts `[y/N]` before calling `ticket_review.apply` on formal ticket runs (never mutating on `N` or advisory runs).
- Supports `--prompt-only`, `--no-wait`, and `--resume=<run_id>`, documented in `docs/manual/external-review.md` and `docs/manual/README.md`.

## Validation

test_chatgpt_review.py
test_ext_review.py
test_doc_tool_paths.py
test_project_audit.py
test_tools_conventions.py
test_file_sizes.py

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
