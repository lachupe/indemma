---
id: "FEAT.688"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Turnkey ChatGPT review wrapper, clipboard fix, three-dot diff, download/paste watcher and confirm-apply pass unit tests"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_chatgpt_review tests.test_ext_review"
deep_check: "tools/quick_gate.sh --landing covering tool, convention, doc-path and audit tests"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga", "d2ec6d74-4c43-445e-aa12-aaa7b5768832"]
landed: "8a929889978f 2026-12-20"
proven: "8a929889978f 2026-12-20 test_chatgpt_review.py,test_doc_tool_paths.py,test_ext_review.py,test_file_sizes.py,test_project_audit.py,test_tools_conventions.py"
proof_landing: "8a929889978f 2026-12-20"
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "0c11e7a73f809811843cdf2fdc08d07e0be5656be345faffab7dec42839aee2e", "topic": {}, "checks": {"ticket-1": ["pass", "tools/ext_review.py redirects clipboard output and errors to DEVNULL. test_copy_to_clipboard_avoids_capture_output_and_falls_back_to_osc52 exercises /dev/tty fallback."], "ticket-2": ["pass", "pack_diff uses merge-base for log, stat, file list, patch and manifest. A zero-ahead branch emits an empty diff. Diverged branch test passed."], "ticket-3": ["pass", "Verified selection for ticket ID, --diff, --branch, --adr and --logs locally. test_cli_prompt_only_resume_and_default_menu covers Enter."], "ticket-4": ["pass", "build_paste_prompt inlines small bundles or summarizes larger targets with pinned links and local bundle paths. main copies and frames the prompt. Inline and compact tests passed."], "ticket-5": ["pass", "scan_downloads returns the validated text and rejects temporary files and invalid markers. Pipe replay retained confirmation input for both download and paste. Path retry test passed."], "ticket-6": ["pass", "Both fresh and resumed runs call finish_ingest. Formal results are saved and summarized before [y/N]. Tests show negative and advisory runs leave records alone, an independent affirmative review applies, and --yes fails with exit 2."], "ticket-7": ["pass", "docs/manual/README.md:21 and docs/manual/external-review.md:30-32 now cover --prompt-only, --no-wait and --resume. The CLI test confirms no-wait prints resume instructions without entering the watcher."], "fast_check": ["pass", "8a929889978f proof includes passing test_chatgpt_review.py and test_ext_review.py."], "deep_check": ["pass", "8a929889978f landing proof includes project audit, file sizes, tool conventions and doc tool paths alongside both review suites."], "test": ["pass", "tests/test_chatgpt_review.py covers the clipboard, divergent branch diff, marker handling, confirmation, no-wait and resume paths on the corrected landing."], "regression": ["pass", "Inspected both callers of finish_ingest and the shared ext_review.ingest_review path. No wrapper auto-apply option remains. Explicit manual ingestion and self-review checks are preserved."]}}
closed: "2026-12-20"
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

## Independent review 2026-12-20 · 9e2582cb8c92 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · copy_to_clipboard sends both subprocess outputs to DEVNULL. tests/test_chatgpt_review.py exercises OSC 52 fallback on the terminal.
- ticket-2 pass · pack_diff uses merge-base for log, stat, names and diff, handling identical tips with an empty diff. Diverged branches covered by test_pack_diff_uses_merge_base_no_reverse_diff.
- ticket-3 pass · choose_target handles default Enter and direct choices. _selection_from_args covers tickets, diff, branch, ADR and logs. CLI default menu test passed.
- ticket-4 pass · build_paste_prompt inlines small bundles or compacts larger targets. main copies and frames the result with a full bundle path. Compact and inline tests passed.
- ticket-5 pass · scan_downloads returns the exact validated marked text. Pipe replay retained confirmation input after paste and download, and removing the validated file before return preserved its contents.
- ticket-6 fail · tools/chatgpt_review.py finish_ingest.confirm returns true immediately with auto_apply. Both normal and resume paths forward the undocumented --yes flag, skipping the required [y/N] prompt for an unseen formal result. Remove this shortcut and test that formal runs require review confirmation. Advisory and default negative paths correctly save without applying.
- ticket-7 fail · tools/chatgpt_review.py implements all three options, but docs/manual/external-review.md:26-31 omits --no-wait. docs/manual/README.md:21 links to that page without listing the switches. Document the framed prompt and resume command for --no-wait alongside --prompt-only and --resume.
- fast_check pass · 5d272b7b70d3 proof records passing test_chatgpt_review.py and test_ext_review.py.
- deep_check pass · 5d272b7b70d3 proof includes doc paths, file sizes, tool conventions and project audit after the citation repair.
- test pass · test_chatgpt_review.py passes clipboard, merge-base, download, paste, resume and normal affirmative and negative checks. The bypass lacks coverage as recorded in ticket-6.
- regression pass · wait_for_review no longer leaves a background reader consuming confirmation input. Replayed both input sources. The remaining confirmation and documentation issues are recorded separately.

## Independent review 2026-12-20 · 8a929889978f 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · tools/ext_review.py redirects clipboard output and errors to DEVNULL. test_copy_to_clipboard_avoids_capture_output_and_falls_back_to_osc52 exercises /dev/tty fallback.
- ticket-2 pass · pack_diff uses merge-base for log, stat, file list, patch and manifest. A zero-ahead branch emits an empty diff. Diverged branch test passed.
- ticket-3 pass · Verified selection for ticket ID, --diff, --branch, --adr and --logs locally. test_cli_prompt_only_resume_and_default_menu covers Enter.
- ticket-4 pass · build_paste_prompt inlines small bundles or summarizes larger targets with pinned links and local bundle paths. main copies and frames the prompt. Inline and compact tests passed.
- ticket-5 pass · scan_downloads returns the validated text and rejects temporary files and invalid markers. Pipe replay retained confirmation input for both download and paste. Path retry test passed.
- ticket-6 pass · Both fresh and resumed runs call finish_ingest. Formal results are saved and summarized before [y/N]. Tests show negative and advisory runs leave records alone, an independent affirmative review applies, and --yes fails with exit 2.
- ticket-7 pass · docs/manual/README.md:21 and docs/manual/external-review.md:30-32 now cover --prompt-only, --no-wait and --resume. The CLI test confirms no-wait prints resume instructions without entering the watcher.
- fast_check pass · 8a929889978f proof includes passing test_chatgpt_review.py and test_ext_review.py.
- deep_check pass · 8a929889978f landing proof includes project audit, file sizes, tool conventions and doc tool paths alongside both review suites.
- test pass · tests/test_chatgpt_review.py covers the clipboard, divergent branch diff, marker handling, confirmation, no-wait and resume paths on the corrected landing.
- regression pass · Inspected both callers of finish_ingest and the shared ext_review.ingest_review path. No wrapper auto-apply option remains. Explicit manual ingestion and self-review checks are preserved.
