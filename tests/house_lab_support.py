"""The house lab's answers, worked out once a process for the tests that ask again: the town, a house's plan and its faults."""
import functools
import pickle
import unittest
from unittest import mock

from tools.house_lab import checks, far, plan, town

HEADINGS = (0, 90, 180, 270)
TURNED = ("origin", "yaw", "foot", "pivot")


def _unturned(rows: list[dict]) -> list[dict]:
    return [{k: v for k, v in row.items() if k not in TURNED} for row in rows]


def _far_at_home(model: dict) -> dict:
    near = model["near"]
    return {"placements": _unturned(model["placements"]),
            "near": {"rooms": near["rooms"], "roof": near["roof"], "doors": _unturned(near["doors"]),
                     "placements": _unturned(near["placements"])}}


def hold() -> None:
    run_all, far_faults = checks.run_all, far.far_faults
    faults_at = functools.cache(lambda fixture, heading: pickle.dumps(run_all(fixture, (heading,))))
    far_of = functools.cache(lambda model: tuple(far_faults(pickle.loads(model))))
    plan_of = functools.cache(lambda fixture: pickle.dumps(plan.build(fixture, 0)))

    def held_faults(fixture, headings=HEADINGS):
        return {name: rows for heading in headings for name, rows in pickle.loads(faults_at(fixture, heading)).items()}

    def held_plan(house):
        return pickle.loads(plan_of(house.fixture)) if house.fixture is not None else None

    for module, name, held in ((town, "build_town", functools.cache(town.build_town)), (town, "built", held_plan),
                               (checks, "run_all", held_faults), (checks, "coverage", functools.cache(checks.coverage)),
                               (far, "far_faults", lambda model: list(far_of(pickle.dumps(_far_at_home(model)))))):
        patch = mock.patch.object(module, name, held)
        patch.start()
        unittest.addModuleCleanup(patch.stop)
