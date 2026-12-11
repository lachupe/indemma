STOP = ("bake.needs",)


class StepCode:
    pass


STEP_CODE = {
    "alpha": StepCode(("entry",), STOP),
    "beta": StepCode(("bake.beta",)),
}
TOOL_CODE = {}
