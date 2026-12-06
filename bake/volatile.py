"""What of a bake's JSON is the run's and not the bake's: wall time, the day, the conjugate-gradient solver's iteration counts and the
paths of a run (the map's and the dump's are where this run put them, not what was baked). One list for the planes stage's key of
the land (tools/side_kinds.py) and for the compare of two bakes (bake/tools/compare.py). A PATH_KEYS key is dropped only where its
value is a string (a path): a `path` that is a list of cells is the bake's."""
import json

VOLATILE_KEYS = {"timings", "timing", "seconds", "tile_seconds_sum", "made", "kernel", "kernel_why"}
VOLATILE_PREFIXES = ("cg_",)
VOLATILE_SUFFIXES = ("_seconds",)
PATH_KEYS = {"path", "dump", "out", "inputs", "map_path", "spaces_from"}


def volatile(key, value=None):
    return key in VOLATILE_KEYS or key.startswith(VOLATILE_PREFIXES) or key.endswith(VOLATILE_SUFFIXES) or (key in PATH_KEYS and isinstance(value, str))


def normalise(value, roots):
    """The value with the volatile keys dropped at every depth and the dirs' names replaced by <OUT>."""
    if isinstance(value, dict):
        return {k: normalise(v, roots) for k, v in value.items() if not volatile(str(k), v)}
    if isinstance(value, list):
        return [normalise(v, roots) for v in value]
    if isinstance(value, str):
        for root in roots:
            if root in value:
                value = value.replace(root, "<OUT>")
        return value
    return value


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
