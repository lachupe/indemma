"""A release step's own record (PERF.91 B4, ADR 0314): what one run of the step read and ran, written for bake/step_folders.py.

    python3 -m bake.shared.step_record ENTRY ARGS...     the step's Python entry run in this fresh process, its record begun before its imports

The launcher pins the string hash seed, turns numpy's wish for huge pages off for the step and every process it starts (HUGE_PAGES, read when
numpy is imported; it decides no output, so it is no knob), begins the record and runs ENTRY (a module name, a tools/
script by its name) as __main__ with ARGS, the module kept as sys.modules["__main__"] to the end so the record closes the values it reads
(code_ran.run_main()).
Without MUME_STEP_RECORD (any run but the release's) it only runs ENTRY. With it, the run records its data reads (bake/shared/reads.py, the
process's own recording, so the entry's imports count), the code it ran (bake/shared/code_ran.py, a span: the files of every step run inside it)
and the piece kinds it read and wrote (bake/shared/store.py), and at exit writes them as JSON to the file the variable names.
MUME_STEP_NAMES (JSON, {path: name}) names the paths the run was handed, so a read of a file of the release's scratch folder is by name, not by
where the folder is. A Python process the step starts goes through the same launcher (command()): it appends its own record to the file's
CHILDREN twin, and the step merges them into its record when it ends: their reads (less what the step wrote for them), the files they wrote
(what the step reads of them is no input), their code and their kinds. The step's last line in its log is seconds_line().
A process started by asked() is a question the step asks: its answer is one file and all the step takes from it. Its reads, data and kinds join
the step's record as any child's; its code stands apart in the record's `asked` rows ({entry, args, code, answer: the file's sum}), so a change of
that code alone lets bake/step_asks.py ask again and compare the answer before the step runs. A kind it read that the step wrote after it asked, or
an answer it did not write, makes it an ordinary child: its code is the step's.
The wrapper keeps the file only for a run that ended well."""
from __future__ import annotations

import atexit
import json
import os
import resource
import sys
import types

ENV = "MUME_STEP_RECORD"
NAMES = "MUME_STEP_NAMES"
INPUT_SUMS = "MUME_STEP_INPUT_SUMS"
PARENT = "MUME_STEP_PARENT"
CHILDREN = ".children"
SEED = "PYTHONHASHSEED"
HUGE_PAGES = "NUMPY_MADVISE_HUGEPAGE"
ASK = "--ask"
_BEGUN = []
_ASK = []


def input_sums():
    """Linked file names and producer digests for this step, or None outside a recorded handoff."""
    payload = os.environ.get(INPUT_SUMS)
    return json.loads(payload) if payload else None


def command(entry, *args):
    """The argv of a Python process a step starts: ENTRY through this launcher, so that its reads and code join the step's record."""
    return [sys.executable, "-m", "bake.shared.step_record", entry] + [str(arg) for arg in args]


def asked(entry, answer, *args):
    """The argv of a question the step asks (module doc): ENTRY run as command() runs it, with the file `answer` it writes as its first argument."""
    return [sys.executable, "-m", "bake.shared.step_record", ASK, entry, str(answer)] + [str(arg) for arg in args]


def _append(path, line):
    handle = os.open(path, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o644)
    try:
        os.write(handle, (line + "\n").encode())
    finally:
        os.close(handle)


def _children(path):
    try:
        with open(path + CHILDREN) as handle:
            return [json.loads(line) for line in handle if line.strip()]
    except OSError:
        return []


def _merged_code(code, other):
    from bake.shared import code_ran
    for name, held in other.items():
        if name in code and code[name] != held:
            code[name] = code_ran.CHANGED
        else:
            code.setdefault(name, held)
    return code


def _seqs(kinds):
    from bake.shared import paths, store
    if not os.path.isfile(paths.bake_store()):
        return {}
    handle = store.Store(paths.bake_store(), create=False)
    try:
        return handle.reader().seqs(sorted(kinds))
    finally:
        handle.close()


def _ask_row(kinds):
    """What a child started by asked() says of itself beside its record, or None: a child of the ordinary kind, or no answer written."""
    from bake.shared import reads
    if not _ASK or not os.path.isfile(_ASK[0][1]):
        return None
    entry, answer, args = _ASK[0]
    return {"entry": entry, "args": args, "answer": reads.file_sha(answer), "seqs": _seqs(kinds)}


def seconds_line():
    """The user and system seconds this process and its ended descendants took; a child counts once its parent has waited for it."""
    used = [resource.getrusage(who) for who in (resource.RUSAGE_SELF, resource.RUSAGE_CHILDREN)]
    return "step seconds, child processes included: user %.1f, system %.1f" % (sum(one.ru_utime for one in used), sum(one.ru_stime for one in used))


def begin():
    path = os.environ.get(ENV)
    if not path or _BEGUN:
        return None
    from bake.shared import reads
    reading = reads.start_process()
    from bake.shared import code_ran, paths, store
    parent = os.environ.get(PARENT)
    child = bool(parent) and parent != str(os.getpid())
    os.environ[PARENT] = parent if child else str(os.getpid())
    recording = store.recording()
    collector = recording.__enter__()
    run = code_ran.span("release step", release=True)
    run.__enter__()
    _BEGUN.append(run)

    def write():
        reads.stop(reading)
        code = run.code()
        data = run.tables()
        layers = set(run.layers())
        code[code_ran.INTERPRETER] = code_ran.interpreter()
        run.__exit__(None, None, None)
        recording.__exit__(None, None, None)
        kinds = set(collector.read | collector.written)
        wrote = set(collector.written)
        ran = set(collector.steps)
        if child:
            rows = [[kind, name, list(stamp) if stamp is not None else None] for (kind, name), stamp in reading.reads.items()
                    if not reads.ignored(name, kind)]
            _append(path + CHILDREN, json.dumps({"reads": rows, "created": sorted(reading.created), "code": code, "data": data, "layers": sorted(layers), "kinds": sorted(kinds), "written": sorted(wrote), "transformers": sorted(ran), "ask": _ask_row(kinds)}))
            return
        questions = []
        for record in _children(path):
            reading.adopt([(kind, name, tuple(stamp) if stamp is not None else None) for kind, name, stamp in record["reads"]], record["created"])
            if record.get("ask"):
                questions.append((record["ask"], record["code"]))
            else:
                _merged_code(code, record["code"])
            _merged_code(data, record["data"])
            layers.update(record["layers"])
            kinds.update(record["kinds"])
            wrote.update(record.get("written", ()))
            ran.update(record.get("transformers", ()))
        names = json.loads(os.environ.get(NAMES) or "{}")
        scratch = os.path.abspath(paths.scratch(create=False))
        fingerprint = [row for row in reading.fingerprint(names) if not (os.path.isabs(row[1]) and (row[1] + os.sep).startswith(scratch + os.sep))]
        seqs = _seqs(kinds)
        rows = []
        for ask, ran_code in questions:
            if any(seqs.get(kind) != seq for kind, seq in ask.pop("seqs").items()):
                _merged_code(code, ran_code)
            else:
                rows.append(dict(ask, code=ran_code))
        record = {"reads": fingerprint, "code": code, "data": data, "layers": sorted(layers), "kinds": seqs, "written": sorted(wrote), "transformers": sorted(ran),
                  "rewritten": sorted({row[1] for row in fingerprint if row[2] == reads.REWRITTEN})}
        if rows:
            record["asked"] = rows
        with open(path + ".part", "w") as handle:
            json.dump(record, handle, sort_keys=True)
        os.replace(path + ".part", path)
        print(seconds_line(), flush=True)

    atexit.register(write)
    return run


def tool_file(entry):
    from bake.shared import code_ran
    path = os.path.join(code_ran.ROOTS[0], entry + ".py")
    if not os.path.isfile(path):
        raise SystemExit("step_record: no tool %s in %s" % (entry, code_ran.ROOTS[0]))
    return path


def entry_file(entry):
    """The file of module `entry` as `python -m` finds it on sys.path: its .py, or a package's __main__.py."""
    parts = entry.split(".")
    for base in sys.path:
        path = os.path.join(base or os.getcwd(), *parts)
        for candidate in (path + ".py", os.path.join(path, "__main__.py")):
            if os.path.isfile(candidate):
                return os.path.abspath(candidate)
    raise SystemExit("step_record: no module %s on sys.path" % entry)


def main(argv=None):
    words = sys.argv[1:] if argv is None else argv
    if not words:
        raise SystemExit("usage: python3 -m bake.shared.step_record ENTRY ARGS...")
    if os.environ.get(SEED) != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, **{SEED: "0"}))
    os.environ[HUGE_PAGES] = "0"
    if words[0] == ASK:
        words = words[1:]
        _ASK.append((words[0], words[1], words[2:]))
    entry, args = words[0], words[1:]
    from bake.shared import code_ran
    if "." in entry:
        code_ran.run_as_entry(entry)
    begin()
    if "." in entry:
        path = entry_file(entry)
        sys.argv = [entry] + args
    else:
        path = tool_file(entry)
        sys.argv = [path] + args
        sys.path.insert(0, os.path.dirname(path))
    with open(path, "rb") as handle:
        source = handle.read()
    module = types.ModuleType("__main__")
    module.__file__ = path
    module.__package__ = "" if "." not in entry else entry if path.endswith("__main__.py") else entry.rpartition(".")[0]
    sys.modules["__main__"] = module
    code_ran.run_main(path)
    exec(compile(source, path, "exec", dont_inherit=True), module.__dict__)

if __name__ == "__main__":
    main()
