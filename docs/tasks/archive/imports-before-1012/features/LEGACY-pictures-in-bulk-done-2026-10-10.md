---
id: "LEGACY-pictures-in-bulk-done-2026-10-10"
kind: "feature"
status: "done"
priority: "P2"
area: "assets"
legacy_id: "LEGACY-pictures-in-bulk-done-2026-10-10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5982-5986"
---

# Pictures in bulk, done 2026-10-10

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5982–5986

- **Pictures in bulk, done 2026-10-10** (bulk-images 1b06620e; the user: "It turns out openai desktop chatgpt
  application can generate images en-bulk. Adjust pipeline to tell me to generate images based on bulk description
  files."): tools/images/bulk_images.py export/import/status; batches in storage/images/bulk/NAME/ (prompts.md to
  paste, inbox/). Not tried with the app yet: the first real batch tells whether it keeps one picture per block and
  the names.
