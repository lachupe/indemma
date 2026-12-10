"""Code keys for test steps: bake/shared/manifest.py step_code() answered from a table (a step's own row or its dotted prefix's); a step the
table lacks gets its real key with `real`, else UnknownStep."""
from unittest import mock


def codes(table, real=False):
    from bake.shared import manifest
    original = manifest.step_code

    def code(step, root=manifest.ROOTS, project=manifest.PROJECT):
        name = step
        while name:
            if name in table:
                return table[name]
            name = name.rpartition(".")[0]
        if real:
            return original(step, root, project)
        raise manifest.UnknownStep(step)
    return mock.patch("bake.shared.manifest.step_code", side_effect=code)
