"""Static code keys for test steps: bake/shared/manifest.py static_code() (what no run records: a mixed step's Godot reach) answered from a
table (a step's own row or its dotted prefix's); a step the table lacks gets its real key with `real`, else UnknownStep. A table entry that
changes between runs is a code change of the step: its kept state is no longer current. A step of the table reads no tables
(manifest.step_data() is {})."""
from unittest import mock


class Codes:
    """Both patches as one: a context manager, or start() and stop()."""

    def __init__(self, patches):
        self.patches = patches

    def start(self):
        return [patch.start() for patch in self.patches]

    def stop(self):
        for patch in reversed(self.patches):
            patch.stop()

    def __enter__(self):
        return self.start()

    def __exit__(self, *exc):
        self.stop()
        return False


def codes(table, real=False):
    from bake.shared import manifest
    original, original_data = manifest.static_code, manifest.step_data

    def held(step):
        name = step
        while name:
            if name in table:
                return name
            name = name.rpartition(".")[0]
        return None

    def code(step, project=manifest.PROJECT):
        if held(step) is not None:
            return table[held(step)]
        if real:
            return original(step, project)
        raise manifest.UnknownStep(step)

    def data(step, project=manifest.PROJECT):
        if held(step) is not None:
            return {}
        if real:
            return original_data(step, project)
        raise manifest.UnknownStep(step)
    return Codes([mock.patch("bake.shared.manifest.static_code", side_effect=code),
                  mock.patch("bake.shared.manifest.step_data", side_effect=data)])
