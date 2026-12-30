# Counts, the paired difference between the two dates, the change in the group difference, and their bounds.
#
#     Rscript src/estimates.R
#
# Reads data/trials.csv. Writes results/by_group.csv, results/group_difference.csv and
# results/early_to_formal.csv. All intervals are 95% intervals; the bounds are ranges under assumptions about
# missing early release dates, without statistical uncertainty.

source("src/common.R")

trials <- read_trials()
days <- c(30, 90, 180, 365)
flags <- list(
  "All trials" = c("yes", "no", "missing"),
  "Yes" = "yes",
  "No or missing" = c("no", "missing"),
  "No" = "no",
  "Missing" = "missing"
)

# One group on one day. The paired difference is the share of trials public only by early release, so it is a
# proportion, with a normal-approximation (Wald) interval. The shares among subsets have Wilson intervals.
summarize_group <- function(group, day) {
  x <- status_on(trials[trials$fda_flag %in% flags[[group]], ], day)
  n <- nrow(x)
  early_only <- sum(x$early_only)
  p <- early_only / n
  margin <- 1.96 * sqrt(p * (1 - p) / n)
  among_public <- wilson(early_only, sum(x$public))
  among_not_formal <- wilson(early_only, sum(!x$formal))
  data.frame(
    fda_flag = group,
    day = day,
    trials = n,
    formal = sum(x$formal),
    early_only = early_only,
    public = sum(x$public),
    not_formal = sum(!x$formal),
    formal_pct = 100 * mean(x$formal),
    public_pct = 100 * mean(x$public),
    paired_difference = 100 * p,
    paired_low = 100 * (p - margin),
    paired_high = 100 * (p + margin),
    marked_undated = sum(x$status == "pending" & x$marked == 1),
    pending = sum(x$status == "pending"),
    paired_if_marked = 100 * mean(x$public_if_marked & !x$formal),
    paired_if_pending = 100 * mean(x$public_if_pending & !x$formal),
    missed_pct = 100 * early_only / sum(x$public),
    missed_low = among_public[1],
    missed_high = among_public[2],
    public_among_not_formal_pct = 100 * early_only / sum(!x$formal),
    public_among_not_formal_low = among_not_formal[1],
    public_among_not_formal_high = among_not_formal[2]
  )
}

# Mean of an outcome in each submission year, weighted by `weights`, and its variance.
weighted_share <- function(outcome, year, weights) {
  share <- tapply(outcome, year, mean)
  count <- tapply(outcome, year, length)
  c(share = sum(weights * share), variance = sum(weights^2 * share * (1 - share) / count))
}

# FDA-flagged trials minus others on one day. Standardized, the others take the submission years of the
# flagged trials; otherwise all trials form one stratum.
compare_groups <- function(others, day, standardized) {
  x <- status_on(trials, day)
  x$year <- if (standardized) substr(x$first_submitted, 1, 4) else "all"
  a <- x[x$fda_flag == "yes", ]
  b <- x[x$fda_flag %in% flags[[others]], ]
  weights <- as.numeric(prop.table(table(a$year)))
  share <- function(group, outcome) weighted_share(outcome(group), group$year, weights)
  difference <- function(outcome) {
    first <- share(a, outcome)
    second <- share(b, outcome)
    estimate <- first[["share"]] - second[["share"]]
    margin <- 1.96 * sqrt(first[["variance"]] + second[["variance"]])
    100 * c(estimate, estimate - margin, estimate + margin)
  }
  gain <- function(group, outcome) share(group, function(g) g[[outcome]] & !g$formal)[["share"]]
  formal <- difference(function(g) g$formal)
  public <- difference(function(g) g$public)
  change <- difference(function(g) g$early_only)
  data.frame(
    others = others,
    day = day,
    standardized_by_year = standardized,
    formal_difference = formal[1],
    formal_low = formal[2],
    formal_high = formal[3],
    public_difference = public[1],
    public_low = public[2],
    public_high = public[3],
    change = change[1],
    change_low = change[2],
    change_high = change[3],
    marked_bound_low = 100 * (gain(a, "public") - gain(b, "public_if_marked")),
    marked_bound_high = 100 * (gain(a, "public_if_marked") - gain(b, "public")),
    pending_bound_low = 100 * (gain(a, "public") - gain(b, "public_if_pending")),
    pending_bound_high = 100 * (gain(a, "public_if_pending") - gain(b, "public"))
  )
}

over_grid <- function(grid, f) do.call(rbind, do.call(Map, c(f = f, unname(as.list(grid)))))

by_group <- over_grid(
  expand.grid(day = days, group = names(flags), stringsAsFactors = FALSE)[, 2:1],
  summarize_group
)
write_table(by_group, "by_group.csv")

group_difference <- over_grid(
  expand.grid(
    standardized = c(FALSE, TRUE), day = days, others = c("No or missing", "No"), stringsAsFactors = FALSE
  )[, 3:1],
  compare_groups
)
write_table(group_difference, "group_difference.csv")

# Days from early release to formal posting, from the dates as recorded, among trials with both dates. The
# second row leaves out trials with formal posting before first submission or on the day of early release.
both <- trials[!is.na(trials$days_formal_recorded) & !is.na(trials$days_early), ]
wait <- both$days_formal_recorded - both$days_early
regular <- both$days_formal_recorded >= 0 & wait != 0
describe_wait <- function(set, x) {
  q <- quantile(x, c(0.25, 0.5, 0.75), names = FALSE)
  data.frame(set = set, trials = length(x), q1 = q[1], median = q[2], q3 = q[3])
}
write_table(
  rbind(describe_wait("Both dates", wait), describe_wait("Without irregular dates", wait[regular])),
  "early_to_formal.csv"
)

shown <- c("fda_flag", "trials", "formal", "early_only", "public", "paired_difference")
print(by_group[by_group$day == 90, shown], digits = 3, row.names = FALSE)
shown <- c("others", "standardized_by_year", "formal_difference", "public_difference", "change")
print(group_difference[group_difference$day == 90, shown], digits = 3, row.names = FALSE)
