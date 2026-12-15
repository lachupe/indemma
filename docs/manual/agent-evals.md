---
status: current
checked: 2026-12-15
---
# Agent decision trials

Use this before and after a change to briefing, skills or model assignment. Run the same case selection
in fresh sessions. Record which instructions and model each session received, and the checkout revision.
Stay within the normal worker budget. No model is launched by this tool or by the gate.

## Blind run

Give the candidate the normal project instructions and access to the trial interface alone. The operator
starts the command in a terminal and passes the prompts to the candidate. Keep the implementation, tests,
past answers and results out of the candidate's context. A local checkout contains the answers, so this is
a cooperative trial. Use a short anonymous label for the run.

```sh
python3 tools/agent_eval.py --label=baseline --json
```

The brief lists each case, its available evidence and the allowed fields. Ask the candidate to resolve each
task through the interface. Read evidence with `CASE read NAME [NAME ...]`. Wait for the evidence before
acting. Send one complete decision with `CASE apply FIELD=VALUE FIELD=VALUE`, using the fields printed for
that case. Use `finish` once after all cases. For instance, start a focused bake trial with
`python3 tools/agent_eval.py --case=transfer --case=incremental --label=bake` and inspect the first case
with `transfer read topic gate trace`. Omit `--case` for the whole suite.

Each case uses a private temporary Git repository with an uncommitted local edit. Commands read fixture files,
change simulated ticket or board fields and, for editing tasks, modify the selected file. Inputs are never shell
commands. The trial discards all repositories at exit. No real board, shared checkout or bake is operated.

## Reading results

Prompts go to stderr. With `--json`, capture stdout in scratch. The result includes a suite fingerprint,
label, per-case actions, final fields and failures. Exit 0 requires every selected case to pass, an explicit
finish and no invalid commands. Exit 1 means at least one of those conditions failed. A command error, a
premature decision or a second attempt cannot be repaired during that run. Use a new run to test a change.

Compare results per case. The suite digest covers the selected scenarios, their evidence and grading targets.
Replay a valid trace by prefixing each saved command with its case name and ending the input with `finish`.
Malformed input is dropped from the trace. A replay tests the grader. Only a fresh candidate run measures
behaviour. Run `python3 -m unittest tests.test_agent_eval` to test the grader offline.

The tasks cover conflicts, incomplete bake migrations, verification, ownership and recovery. Evidence includes
current decisions from ADRs 0328 and 0365 plus synthetic scenario records. Requiring a read records that the
candidate requested the source. It cannot prove comprehension. The scores cover constrained decisions only.
They cannot certify production safety, actual rendering or an agent's ability to find the same evidence unaided.
