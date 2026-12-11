"""What makes a crease a face on the fine grid: the step between two points 2 units apart, how far it stands over the steps beside it, and the run of a cell's whole side."""
from bake.shared.grid import STEP_MAX

SHEER = STEP_MAX
KINK = 1.5
RUN_FAIL = 8
