---
id: "FIX.685"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 7492da090 (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.685 — Prompts that ask for low-poly or Kenney-like art are refused where they leave the tools
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Problem

The user's look rule (2026-11-19): models are stylised, detailed and hand-painted, never low-poly, faceted or Kenney-like.
26 picture batches of 2026-11-06 to 11-19 in indemma-knowledge (generations/image-batches) and the 2026-11-23 models batch on the
laptop channel asked for "Hand-painted low-poly game art ... like a Kenney or Quaternius kit piece". Nothing stopped a session
copying such a preamble into a new prompt and buying the wrong look.

## Fix (2026-11-28, Orga reshape)

- `tools/look_rule.py`: one check, `faults(text)`; a banned word (low-poly, low poly, faceted, Kenney, Quaternius) is allowed only
  as a refusal in its clause ("not low-poly", "never Kenney") or in a negative prompt key. One exception by the user's word
  (2026-11-21): the light versions ("a very light low-poly version", the `light:*` far/laptop stand-ins); Kenney/Quaternius never.
- Called where prompts leave the tools: `tools/meshy/meshy.py` `call()` (every Meshy request, so `tools/images/img.py` too),
  `tools/tripo/tripo.py` `call()`, and `tools/images/bulk_images.py` when it writes a ChatGPT batch block. The error names the rule.
- The 26 knowledge batches and the channel batch carry a header "SUPERSEDED preamble ... do not copy" (knowledge 3123597; its
  message says FIX.684, the id this ticket was meant to take).
- Test: `tests/test_look_rule.py` (the old preamble refused and the rule named; family.json's preambles pass; the light-version
  wording passes; negative prompts and Tripo's `smart_low_poly` setting pass; Meshy refuses before any request, network stubbed).
