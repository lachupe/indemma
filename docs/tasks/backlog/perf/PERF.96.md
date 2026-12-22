---
id: "PERF.96"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# PERF.96 — code_ran import rule misses class values, re-exports and import-time call chains
## Goal and scope

The import rule of bake/shared/code_ran.py (imported_owners(), close()) adds to a record the modules whose values a recorded file reads. Three
shapes of value escape it, so an edit of the file that holds the value keeps a result that read it (a stale read-back, ADR 0314's worst case).
Owned path: bake/shared/code_ran.py; tests in tests/test_code_ran.py. Found by the PERF.91 final review (S5), filed by its fix round.

Fact and owner: the code a kept result ran, bake/shared/code_ran.py (ADR 0314).

## Acceptance

- (a) A class read only for its values (class constants, an Enum, a dataclass's defaults; its generated `__init__` is `<string>`) holds the
  file of its `__module__`.
- (b) A value re-exported (`from consts import TABLE` in B, read as `B.TABLE`) holds consts, not only B.
- (c) A function called at import by a module-level value's maker (`BUILT = third.make()`, make() calls fourth.deep()) holds fourth.
- Each with a fixture test in tests/test_code_ran.py: the file edited, the record's set no longer current.

## Validation

`python3 -m unittest tests.test_code_ran tests.test_code_one_rule`; tools/quick_gate.sh before hand-over.

## Decisions and evidence

Reproduction (the review's fixture shapes): in a fixture package, (a) `kinds.py: class Kind(enum.Enum): A = 1`, a step function returns
`kinds.Kind.A.value`: kinds.py is not in the record (`_is_code` skips classes read outside import time). (b) `consts.py: TABLE = {...}`,
`b.py: from .consts import TABLE`, a step reads `b.TABLE`: the record holds b.py, not consts.py. (c) `third.py: def make(): return
fourth.deep()`, `user.py: BUILT = third.make()`, a step reads `user.BUILT`: fourth.py is not held (module bodies are skipped, the import rule
follows one level). In bake/ today: cave_shell/field.py Finish, cave_shell/rooms.py Size, cave_shell/formations.py Kind,
land/landform_field.py Land, planes/abrupt_face.py Face are such classes, in files whose functions normally run too (low exposure).
Evidence: `<storage>/bake-model/switch/perf91/FABLE-REVIEW-FINAL.md` S5.

## Handoff / resume

Updated: 2026-12-12
Commit: perf/96-code-ran-imports
Implemented: three fixture tests in tests/test_code_ran.py (red first), imported_owners() holds a class read at run time, follows re-exports (_re_exported()) and a same-module function a booted function calls
Validation: tests.test_code_ran tests.test_code_one_rule green
Next action: coordinator lands it
Blockers / unverified: none
