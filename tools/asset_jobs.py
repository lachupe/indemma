#!/usr/bin/env python3
"""What the Meshy and Tripo tools share (ARCH.21): a job's folder, its task record and the picture library.

A job is a folder under a store (store_paths.store("meshy") or ("tripo")); its `tasks.jsonl` holds one line per task
sent. Both tools keep their own `job_dir(job)`, `log(job, entry)`, `last_task(...)` and `library()` names and call these
with their store, so what a record looks like and where it lives is written once. No network and no credits here.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def job_dir(store, job):
    """The job's folder under `store`, made when missing."""
    path = os.path.join(store, job)
    os.makedirs(path, exist_ok=True)
    return path


def log(store, job, entry):
    """Appends one task record to the job's tasks.jsonl."""
    with open(os.path.join(job_dir(store, job), "tasks.jsonl"), "a", encoding="utf-8") as out:
        out.write(json.dumps(entry, ensure_ascii=False) + "\n")


def last_task(store, job, steps, succeeded, tool, label=None):
    """The newest task of the job whose step is in `steps` and whose status is `succeeded`; exits naming `tool` when
    there is none (`label`: how the steps are named in that message, default them joined by " or ")."""
    path = os.path.join(job_dir(store, job), "tasks.jsonl")
    found = None
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            for line in handle:
                entry = json.loads(line)
                if entry.get("step") in steps and entry.get("status") == succeeded:
                    found = entry
    if found is None:
        sys.exit("%s: job %s has no successful %s step yet" % (tool, job, label if label is not None else " or ".join(steps)))
    return found


def library():
    """tools/images/img.py: the picture library every picture is filed in."""
    sys.path.insert(0, os.path.join(HERE, "images"))
    import img
    return img
