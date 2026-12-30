# Results

| Item | File | Written by |
|---|---|---|
| Table; counts and shares by group; the paired difference between the two dates, with its interval and bounds | `by_group.csv` | `src/estimates.R` |
| Differences between FDA-flagged and other trials by each date, and the change between the two, with intervals and bounds | `group_difference.csv` | `src/estimates.R` |
| Intervals clustered by sponsor | `sponsor_bootstrap.csv` | `src/sponsor_bootstrap.R` |
| Days from early release to formal posting | `early_to_formal.csv` | `src/estimates.R` |
| Figure | `figure.pdf`, `figure.png`, and the curves in `curves.csv` | `src/figure.R` |
| Records left after each step of the selection | `sample.csv` | `src/build_trials.py` |

Shares and differences are in percent and percentage points.

## Names in the tables

| Column | Meaning |
|---|---|
| `formal`, `public`, `early_only` | Trials formally posted by the day, trials public by the earlier of the two dates, and trials public only by early release |
| `not_formal` | Trials not formally posted by the day, whether or not they were public by early release |
| `paired_difference` | `early_only` as a share of all trials: the difference between the shares public by the two dates |
| `missed_pct` | `early_only` as a share of `public`: public results that formal posting misses |
| `public_among_not_formal_pct` | `early_only` as a share of `not_formal` |
| `change` | The difference between the groups by first public availability minus the difference by formal posting |
| `_low`, `_high` | Limits of the 95% interval: statistical uncertainty, with the recorded dates taken as complete |
| `paired_if_marked`, `marked_bound_low`, `marked_bound_high` | Bounds for missing dates if a pending trial with a marked submission was public from the day that submission was returned |
| `paired_if_pending`, `pending_bound_low`, `pending_bound_high` | Bounds if any pending trial could have been public |

The bounds are ranges under assumptions about missing dates. They are not intervals and hold no statistical uncertainty.
The lower bound of the paired difference is the estimate itself.
