# Stats cheat sheet

## 1. Which test? Ask: what type of data, and how many groups?

| Data you are comparing | Two separate groups | Same items measured twice (paired) |
|---|---|---|
| Ratings / ordinal (1-5 stars, sizes S/M/L) | **Mann-Whitney U** (= Wilcoxon rank-sum) | **Wilcoxon signed-rank** |
| Numbers, roughly normal or large sample (money, time) | **Welch's t-test** | **Paired t-test** |
| A yes/no rate (bad review yes/no, late yes/no) | **Two-proportion z-test** + CI for the difference | McNemar test |
| Counts across several categories (state x late) | **Chi-square test** | n/a |

Paired = each item has two scores (two models on the SAME questions). Independent = each item is in only one group (an order is late OR on time).

## 2. Data levels (decides what you may calculate)

| Level | Can sort? | Equal gaps? | True zero? | Examples | Summaries |
|---|---|---|---|---|---|
| Nominal | no | no | no | state, order_status | counts, % |
| Ordinal | yes | no | no | review_score, late_bucket | + median, ranks |
| Interval | yes | yes | no | dates, temperature °C | + mean |
| Ratio | yes | yes | yes | order_value, delivery_days | + "twice as much" |

## 3. The code pattern (almost every test)

```python
from scipy.stats import mannwhitneyu        # 1. import the function
result = mannwhitneyu(group_a, group_b)     # 2. give it the groups
print(result.statistic, result.pvalue)      # 3. read the answer
```
Look up the exact function name in the docs; nobody memorizes them.

## 4. Reading the output

- **p-value**: how surprising the difference would be if there were really no difference. Small (< 0.05) = unlikely to be chance. Says NOTHING about size. Report tiny values as "p < 0.001", never "p = 0".
- **Effect size**: how BIG the difference is. This is what matters to the business.
  - Rank-biserial (Mann-Whitney): 0.1 small, 0.3 medium, 0.5+ large
  - Cohen's d (t-test): 0.2 small, 0.5 medium, 0.8+ large
  - Rates: difference in percentage points, and ratio ("6.7x higher")
- **95% confidence interval (CI)**: a range for the true value. Narrow = precise. If a CI for a difference does not include 0, the difference is unlikely to be chance.

## 5. Reporting template

> [Group A] had [higher/lower] [metric] than [Group B]: [value A] vs [value B] ([difference], 95% CI [low, high]; [effect size]; [test], p < 0.001; n = [A] vs [B]). Observational data: "associated with", not "causes".

## 6. Traps to avoid

- Big sample = almost everything is "significant". Always give the effect size.
- Don't run test after test until one looks good ("test shopping"). Choose the test from the data type and question first.
- Observational data cannot prove cause. Say "associated with" / "linked to".
- Show counts next to every rate; small groups can swing by chance.