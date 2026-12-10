"""Static code keys for test steps: bake/shared/manifest.py static_code() (what no run records: a mixed step's Godot reach) answered from a
table (a step's own row or its dotted prefix's); a step the table lacks gets its real key with `real`, else UnknownStep. A table entry that
changes between runs is a code change of the step: its kept state is no longer current."""
from unittest import mock


def codes(table, real=False):
    from bake.shared import manifest
    original = manifest.static_code

    def code(step, project=manifest.PROJECT):
        name = step
        while name:
            if name in table:
                return table[name]
            name = name.rpartition(".")[0]
        if real:
            return original(step, project)
        raise manifest.UnknownStep(step)
    return mock.patch("bake.shared.manifest.static_code", side_effect=code)
