# The study sample and the measures shared by the analysis scripts. Run from the root of the repository.

# Days to first public availability: the earlier of early release and formal posting. One trial has a formal
# posting date before its recorded first submission and counts as public from day 0.
read_trials <- function() {
  trials <- read.csv("data/trials.csv")
  trials$days_formal_recorded <- trials$days_formal
  trials$days_formal <- pmax(trials$days_formal, 0)
  trials$days_public <- pmin(trials$days_formal, trials$days_early, na.rm = TRUE)
  trials
}

# Whether an event with this many days from first submission had happened by a given day; no date means no.
by_day <- function(days, day) !is.na(days) & days <= day

# Status of each trial on a day, among trials followed that long. The last two columns say which trials would
# be public under the assumptions of the bounds: a pending trial with a marked early release is public from
# the day that submission was returned, or any pending trial may be public.
status_on <- function(trials, day) {
  x <- trials[trials$days_followed >= day, ]
  x$formal <- by_day(x$days_formal, day)
  x$public <- by_day(x$days_public, day)
  x$early_only <- x$public & !x$formal
  x$public_if_marked <- x$public | (x$status == "pending" & by_day(x$days_returned, day))
  x$public_if_pending <- x$public | x$status == "pending"
  x
}

# Wilson interval for a proportion, in percent.
wilson <- function(count, n, z = qnorm(0.975)) {
  p <- count / n
  center <- (p + z^2 / (2 * n)) / (1 + z^2 / n)
  half <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / (1 + z^2 / n)
  100 * cbind(low = center - half, high = center + half)
}

write_table <- function(table, name) {
  write.csv(table, file.path("results", name), row.names = FALSE, quote = FALSE)
}
