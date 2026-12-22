# Bake code

Before you change code in this folder, a step's row in `recipe.py` or a file the bake writes, read
[the rules of the bake](../docs/contracts/bake-rules.md). They are exact and numbered, and each names what holds it.

`python3 -m bake.tools.step_contract TAG` prints what a step may read and must write.
