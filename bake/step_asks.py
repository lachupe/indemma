"""A question a release step asks (bake/shared/step_record.py asked()): a process it starts whose one answer file is all it takes from it.

done.json holds each question in `asked` ({entry, args, code, answer: the sum of the answer}), its code apart from the step's own. When that code
alone moved, bake/step_folders.py asks the question again before the step would run, over the store the step left and with the call cache off, and
the step stays done when nothing it took from the process differs: difference() is "" only for the same answer, no store write, and no read, data
row or piece kind that done.json does not already watch. Any doubt runs the step."""
from __future__ import annotations

from bake.shared import code_ran, step_record


def moved(rows, machine=True):
    """The files of the code the questions `rows` ran whose sum moved, by name."""
    return sorted({name for row in rows or () for name in code_ran.changed_files(row["code"], machine=machine)})


def command(row, answer):
    return step_record.asked(row["entry"], answer, *row["args"])


def difference(tag, held, row, answer, record, layers, reads):
    """"" when the question `row` of step `tag`'s done.json `held`, asked again, gave what the step took from it then, else what differs. `answer`:
    the new answer's sum; `record`: the new process's own record; `layers`, `reads`: what of it done.json would hold."""
    if answer != row["answer"]:
        return "its answer differs"
    for part in ("written", "transformers", "rewritten", "asked"):
        if record.get(part):
            return "it has %s now: %s" % (part, str(record[part][0]))
    inside = "work/%s/in/" % tag
    work = [name for _kind, name, _sum in record["reads"] if name.startswith("work/") and not name.startswith(inside)]
    if work:
        return "it read %s of the step's folder" % work[0]
    watched = {name: seq for part in ("written", "kinds") for name, seq in held[part].items()}
    known = {tuple(one) for one in held["reads"]}
    new = sorted(set(layers) - set(held["layers"])) + sorted(set(record["kinds"]) - set(watched))
    new += [one[1] for one in reads if tuple(one) not in known]
    new += sorted(name for name, value in record["data"].items() if held["data"].get(name) != value)
    return "it read %s, which it did not before" % new[0] if new else ""
