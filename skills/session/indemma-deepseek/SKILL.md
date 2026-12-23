---
name: indemma-deepseek
disable-model-invocation: true
description: >-
  Start a DeepSeek worker or batch (dsh) only after the peak price check, and offer the caller something else while
  DeepSeek is costly. Use before any dsh run, "use deepseek", a DeepSeek review or reading batch, and for "is deepseek
  cheap now".
---

# DeepSeek

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

1. Before every `dsh` run or batch: `tools/deepseek_price.py`. Chain it so a costly hour cannot be missed:
   `tools/deepseek_price.py && dsh --profile headless "TASK"`.
2. Exit 0: off-peak, go.
3. Exit 3, peak: do not start. Go back to whoever asked and propose, in this order, then take their answer:
   1. a Claude Sonnet worker now;
   2. the same DeepSeek run once the peak ends (the tool prints when), for work that can wait;
   3. DeepSeek now at the peak price.
   Only the third uses `tools/deepseek_price.py --peak-ok`. When the caller cannot be asked (user away, unattended
   job), take 1, or 2 if only DeepSeek will do.
4. Exit 4, the tables below no longer match the official page: tell the caller, correct the tables from the page the
   tool names, commit, and run it again.

A long batch started shortly before a peak keeps running into it: the tool prints how long is left.

## Peak hours

The tool reads these two tables, and once a day compares them with the official page.
All other hours, weekends included, are off-peak. Chinese public holidays are off-peak too; the tool ignores them.

| Days | Peak from (UTC) | Peak to (UTC) |
|---|---|---|
| Mon-Fri | 01:00 | 04:00 |
| Mon-Fri | 06:00 | 10:00 |

## Prices

USD per 1M tokens.

| Tokens | Flash off-peak | Flash peak | Pro off-peak | Pro peak |
|---|---|---|---|---|
| input, cache hit | 0.003 | 0.006 | 0.022 | 0.044 |
| input, cache miss | 0.15 | 0.3 | 0.66 | 1.32 |
| output | 0.6 | 1.2 | 1.98 | 3.96 |

Source: <https://api-docs.deepseek.com/quick_start/pricing>
