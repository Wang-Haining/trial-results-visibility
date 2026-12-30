# The figure: what the two dates say about one trial (A), the share of trials with public results by each date
# (B), and the difference between FDA-flagged and other trials (C).
#
#     Rscript src/figure.R
#
# Reads data/trials.csv. Writes results/curves.csv, results/figure.pdf and results/figure.png. Color stands
# for the date definition only: blue is first public availability and orange is formal posting.

source("src/common.R")

blue <- "#0072B2"
orange <- "#D55E00"
gray <- "#8C8C8C"
marks <- c(30, 90, 180, 365)

trials <- read_trials()
curves <- do.call(rbind, lapply(0:365, function(day) {
  x <- status_on(trials, day)
  flagged <- x$fda_flag == "yes"
  data.frame(
    day = day,
    flagged_formal = 100 * mean(x$formal[flagged]),
    flagged_public = 100 * mean(x$public[flagged]),
    other_formal = 100 * mean(x$formal[!flagged]),
    other_public = 100 * mean(x$public[!flagged])
  )
}))
write_table(curves, "curves.csv")

panel_title <- function(letter, title, at, line) {
  mtext(c(letter, title), side = 3, line = line, at = at, adj = 0, font = 2)
}

day_axis <- function() {
  axis(1, c(0, marks), labels = FALSE, lwd = 0.75)
  mtext(c(0, marks), side = 1, line = 0.35, at = c(0, marks))
}

draw_example <- function() {
  par(mar = c(0.2, 3.6, 1.9, 0.8))
  plot(NA, xlim = c(0, 240), ylim = c(0, 10), axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  panel_title(
    "A", "Two date definitions can classify the same trial differently (illustrative example)",
    at = c(-18, -8), line = 0.7
  )
  segments(0, 4.2, 175, 4.2, lwd = 1, col = "#444444")
  rect(25, 3.75, 175, 4.65, col = "#0072B233", border = NA)
  segments(90, 3.4, 90, 8.6, lty = 3, col = gray)
  points(
    c(0, 25, 140), rep(4.2, 3),
    pch = 21, bg = c("white", blue, orange), col = c("#444444", blue, orange), cex = 1.5
  )
  text(0, 1.7, "Day 0\nResults submitted", adj = c(0, 0.5))
  text(
    c(25, 140), 6.9,
    c("Day 25\nEarly release, with quality\ncontrol comments", "Day 140\nFormally posted"),
    adj = c(0, 0.5)
  )
  text(90, 9.4, "Day 90: are results public?", adj = 0.5)
  text(100, 2.1, "Anyone can read the results from day 25 on", adj = 0.5)
  text(182, 8.6, "Answer at day 90", adj = 0, font = 2)
  points(c(184, 184), c(5.9, 2.3), pch = 21, bg = c(blue, orange), col = c(blue, orange), cex = 1.5)
  text(189, 5.9, "First public availability: yes", adj = 0)
  text(189, 2.3, "Formal posting: no", adj = 0)
}

draw_shares <- function() {
  par(mar = c(3, 3.6, 3.7, 0.8))
  plot(
    NA,
    xlim = c(0, 365), ylim = c(0, 100), xaxs = "i", yaxs = "i", xaxt = "n",
    xlab = "Days since first submission", ylab = "Trials with public results, %"
  )
  day_axis()
  panel_title("B", "Early release was concentrated among FDA-flagged trials", at = c(-52, -30), line = 1.9)
  segments(90, 0, 90, 100, lty = 3, col = gray)
  # the two curves of the other trials nearly coincide: a thin line on a thick one shows both
  lines(curves$day, curves$other_formal, col = orange, lwd = 3.4)
  lines(curves$day, curves$other_public, col = blue, lwd = 1)
  lines(curves$day, curves$flagged_public, col = blue, lwd = 2)
  lines(curves$day, curves$flagged_formal, col = orange, lwd = 2)
  at_90 <- unlist(curves[curves$day == 90, c("flagged_public", "flagged_formal", "other_public")])
  points(rep(90, 3), at_90, pch = 21, bg = c(blue, orange, blue), col = "white", cex = 1.1)
  text(97, at_90 - c(5.5, 4.5, 5), sprintf("%.1f%%", at_90), adj = 0)
  text(362, 96.5, "FDA-flagged trials (upper 2 curves)", adj = 1)
  text(362, 42, "Other trials\n(2 dates nearly identical)", adj = 1)
  legend(
    -14, 120, c("First public availability", "Formal posting"),
    col = c(blue, orange), lwd = 2, bty = "n", horiz = TRUE, seg.len = 1.4, x.intersp = 0.5,
    text.width = c(150, 80)
  )
}

draw_difference <- function() {
  public <- curves$flagged_public - curves$other_public
  formal <- curves$flagged_formal - curves$other_formal
  plot(
    NA,
    xlim = c(0, 365), ylim = c(0, 80), xaxs = "i", yaxs = "i", xaxt = "n",
    xlab = "Days since first submission", ylab = "FDA-flagged minus other trials,\npercentage points"
  )
  day_axis()
  panel_title("C", "Date choice changes the group difference", at = c(-52, -30), line = 1.9)
  polygon(c(curves$day, rev(curves$day)), c(public, rev(formal)), col = "#EEEEEE", border = NA)
  lines(curves$day, public, col = blue, lwd = 2)
  lines(curves$day, formal, col = orange, lwd = 2)
  low <- formal[curves$day == 90]
  high <- public[curves$day == 90]
  arrows(90, low + 1.2, 90, high - 1.2, length = 0.05, code = 3, lwd = 1.2)
  text(97, 35.6, sprintf("+%.1f points", high - low), adj = 0, font = 2)
  text(97, high + 3, sprintf("By first public availability: %.1f", high), adj = 0)
  text(97, low - 6.5, sprintf("By formal posting: %.1f", low), adj = 0)
}

draw_figure <- function() {
  layout(matrix(c(1, 1, 2, 3), 2, byrow = TRUE), heights = c(1.42, 2.75))
  par(
    ps = 8, cex = 1, lwd = 0.75, tcl = -0.2, mgp = c(1.7, 0.35, 0), las = 1, bty = "l",
    family = "Helvetica", xpd = NA
  )
  draw_example()
  draw_shares()
  draw_difference()
}

# Both devices embed the fonts and keep hyphens as hyphens, which pdf() does not.
width <- 7.2
height <- 4.5
if (capabilities("aqua")) {
  quartz(
    file = "results/figure.pdf", type = "pdf",
    width = width, height = height, family = "Helvetica", bg = "white"
  )
} else {
  cairo_pdf("results/figure.pdf", width, height, family = "Helvetica")
}
draw_figure()
invisible(dev.off())
png(
  "results/figure.png", width, height,
  units = "in", res = 600, type = if (capabilities("aqua")) "quartz" else "cairo"
)
draw_figure()
invisible(dev.off())
