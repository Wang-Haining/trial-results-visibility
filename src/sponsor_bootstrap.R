# Intervals that allow for trials of one sponsor being alike: lead sponsors are drawn with replacement, each
# with all of its trials in both groups, and the percentiles of 2,000 draws give the interval at day 90.
#
#     Rscript src/sponsor_bootstrap.R
#
# Reads data/trials.csv and data/sponsors.csv. Writes results/sponsor_bootstrap.csv.

source("src/common.R")
set.seed(42)

draws <- 2000
trials <- read_trials()
sponsors <- read.csv("data/sponsors.csv")
trials$sponsor <- sponsors$sponsor[match(trials$nct_id, sponsors$nct_id)]
x <- status_on(trials, 90)

# one row per sponsor: trials, formally posted trials and public trials, in each group
flagged <- x$fda_flag == "yes"
counts <- rowsum(
  cbind(
    n_yes = flagged, formal_yes = flagged & x$formal, public_yes = flagged & x$public,
    n_other = !flagged, formal_other = !flagged & x$formal, public_other = !flagged & x$public
  ) + 0,
  x$sponsor
)

measures <- function(total) {
  total <- as.list(total)
  early_yes <- total$public_yes - total$formal_yes
  formal <- total$formal_yes / total$n_yes - total$formal_other / total$n_other
  public <- total$public_yes / total$n_yes - total$public_other / total$n_other
  100 * c(
    "Public only by early release among FDA-flagged trials" = early_yes / total$n_yes,
    "Public among FDA-flagged trials not formally posted" = early_yes / (total$n_yes - total$formal_yes),
    "Group difference by formal posting" = formal,
    "Group difference by first public availability" = public,
    "Change in the group difference" = public - formal
  )
}

resampled <- replicate(draws, measures(colSums(counts[sample(nrow(counts), replace = TRUE), ])))
result <- data.frame(
  measure = rownames(resampled),
  estimate = measures(colSums(counts)),
  low = apply(resampled, 1, quantile, 0.025),
  high = apply(resampled, 1, quantile, 0.975),
  sponsors = nrow(counts)
)
write_table(result, "sponsor_bootstrap.csv")
print(result, digits = 3, row.names = FALSE)
