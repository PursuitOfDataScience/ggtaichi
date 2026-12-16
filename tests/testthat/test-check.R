library(ggplot2)
library(ggtaichi)

findings_of <- function(p, ...) taichi_check(p, ...)$findings

has_finding <- function(f, status, pattern) {
  any(f$status == status & grepl(pattern, f$message, fixed = TRUE))
}

cafes_plot <- function(data = cafes_tg, ...) {
  ggplot(data, aes(week, neighbourhood)) +
    geom_taichi(yin = matcha, yang = espresso, ...)
}

test_that("the result lists findings with a group, a status and a fix", {
  chk <- taichi_check(cafes_plot())
  expect_s3_class(chk, "taichi_check")
  f <- chk$findings
  expect_equal(names(f), c("group", "status", "message", "fix"))
  expect_true(all(f$status %in% c("problem", "caution", "note", "ok")))
  expect_true(all(f$group %in% c("Data", "Presentation", "Inference",
                                 "What the grid cannot show")))
})

test_that("duplicate cells are a problem, empty cells a note", {
  f <- findings_of(cafes_plot(rbind(cafes_tg, cafes_tg[1:5, ])))
  expect_true(has_finding(f, "problem", "5 cells hold more than one row"))
  expect_true(has_finding(findings_of(cafes_plot()), "ok", "One row per cell"))
  f <- findings_of(cafes_plot(cafes_tg[-(1:4), ]))
  expect_true(has_finding(f, "note", "4 of 96 cells of the grid have no row"))
  # the same cells in different panels are not duplicates
  p <- ggplot(states_tg, aes(week, category)) +
    geom_taichi(yin = Twitter, yang = Google) + facet_wrap(~ state)
  expect_true(has_finding(findings_of(p), "ok", "One row per cell"))
})

test_that("missing values ask for na_style, and say when it is already set", {
  d <- cafes_tg
  d$espresso[1:4] <- NA
  f <- findings_of(cafes_plot(d))
  expect_true(has_finding(f, "caution", "4 cells have matcha but no espresso"))
  expect_match(f$fix[grepl("but no espresso", f$message)], "na_style",
               fixed = TRUE)
  f <- findings_of(cafes_plot(d, na_style = "omit"))
  expect_true(has_finding(f, "note", "Their fish are left out"))
})

test_that("a source missing where the other is high is flagged", {
  d <- cafes_tg
  d$espresso[order(d$matcha, decreasing = TRUE)[1:10]] <- NA
  f <- findings_of(cafes_plot(d))
  expect_true(has_finding(f, "caution", "Cells missing espresso have higher matcha"))
  # missing at random is not
  set.seed(1)
  d <- cafes_tg
  d$espresso[sample(96, 10)] <- NA
  f <- findings_of(cafes_plot(d))
  expect_false(any(grepl("Cells missing", f$message)))
})

test_that("the colour ramps are measured as drawn", {
  expect_true(has_finding(findings_of(cafes_plot()), "problem",
                          "differ in luminance"))
  expect_true(has_finding(findings_of(cafes_plot(palette = "balanced")), "ok",
                          "matched in luminance"))
  expect_true(has_finding(findings_of(cafes_plot(shared_legend = TRUE)), "ok",
                          "share one ramp"))
  # a supplied scale is read off the built plot
  vir <- cafes_plot(yin_scale = scale_taichi_yin_viridis_c,
                    yang_scale = scale_taichi_yang_viridis_c)
  f <- findings_of(vir)
  expect_true(any(grepl("luminance", f$message)))
})

test_that("an unordered factor on a sequential ramp is flagged", {
  d <- cafes_tg
  d$kind <- factor(rep(c("a", "b", "c", "d"), 24))
  f <- findings_of(ggplot(d, aes(week, neighbourhood)) +
                     geom_taichi(yin = kind, yang = espresso))
  expect_true(has_finding(f, "caution", "unordered factor"))
  d$kind <- factor(d$kind, ordered = TRUE)
  f <- findings_of(ggplot(d, aes(week, neighbourhood)) +
                     geom_taichi(yin = kind, yang = espresso))
  expect_false(any(grepl("unordered", f$message)))
  # chosen colours are the user's call
  d$kind <- factor(d$kind, ordered = FALSE)
  f <- findings_of(ggplot(d, aes(week, neighbourhood)) +
                     geom_taichi(yin = kind, yang = espresso,
                                 yin_colors = grDevices::hcl.colors(4, "Dark 3")))
  expect_false(any(grepl("unordered", f$message)))
})

test_that("too many categories are flagged", {
  d <- cafes_tg
  d$kind <- factor(rep(letters[1:12], 8), ordered = TRUE)
  f <- findings_of(ggplot(d, aes(week, neighbourhood)) +
                     geom_taichi(yin = kind, yang = espresso))
  expect_true(has_finding(f, "caution", "has 12 categories"))
})

test_that("the glyph size follows the figure size", {
  p <- ggplot(states_tg, aes(week, category)) +
    geom_taichi(yin = Twitter, yang = Google) + facet_wrap(~ state)
  expect_true(has_finding(findings_of(p), "caution", "mm across"))
  expect_true(has_finding(findings_of(p, width = 30, height = 30), "ok",
                          "mm across"))
  expect_error(taichi_check(p, width = -1), "width")
  expect_error(taichi_check(p, height = "7"), "height")
})

test_that("a reordering that would help is suggested, and not after it is done", {
  expect_true(has_finding(findings_of(cafes_plot()), "note",
                          "Reordering `neighbourhood`"))
  tidy <- taichi_seriate(cafes_tg, week, neighbourhood, matcha, espresso,
                         quiet = TRUE)
  expect_false(any(grepl("Reordering", findings_of(cafes_plot(tidy))$message)))
})

test_that("inference notes scale with the size of the grid", {
  f <- findings_of(cafes_plot())
  expect_true(has_finding(f, "note", "read as a texture"))
  expect_true(has_finding(f, "note", "96 cells are 96 comparisons"))
  small <- data.frame(x = 1:3, y = 1, a = 1:3, b = 3:1)
  f <- findings_of(ggplot(small, aes(x, y)) + geom_taichi(yin = a, yang = b))
  expect_false(any(f$group == "Inference"))
})

test_that("a time axis and a gap that scales with the level are noted", {
  f <- findings_of(cafes_plot())
  expect_true(has_finding(f, "note", "`week` runs in order, like time"))
  d <- data.frame(x = rep(1:4, 4), y = rep(letters[1:4], each = 4))
  d$a <- seq(10, 160, length.out = 16)
  d$b <- d$a * 0.5
  f <- findings_of(ggplot(d, aes(x, y)) + geom_taichi(yin = a, yang = b))
  expect_true(has_finding(f, "note", "changes with their level"))
  expect_match(f$fix[grepl("changes with", f$message)], "log_ratio",
               fixed = TRUE)
})

test_that("plain fish layers can be checked too", {
  p <- ggplot(cafes_tg, aes(week, neighbourhood)) +
    geom_yin_fish(aes(fill = matcha)) +
    ggnewscale::new_scale_fill() +
    geom_yang_fish(aes(fill = espresso))
  chk <- taichi_check(p)
  expect_equal(chk$labels$yin, "matcha")
  expect_equal(chk$labels$yang, "espresso")
})

test_that("suggested calls use the column names, not the legend titles", {
  f <- findings_of(cafes_plot(yin_name = "Matcha sales",
                              yang_name = "Espresso sales"))
  fixes <- f$fix[!is.na(f$fix)]
  expect_false(any(grepl("sales", fixes, fixed = TRUE)))
  expect_true(any(grepl(
    "taichi_lineup(data, x = week, y = neighbourhood, yin = matcha, yang = espresso)",
    fixes, fixed = TRUE
  )))
  seriate <- fixes[startsWith(fixes, "taichi_seriate(")]
  expect_length(seriate, 1)
  expect_silent(parse(text = seriate))
})

test_that("a plot of one fish is checked as one", {
  p <- ggplot(cafes_tg, aes(week, neighbourhood, fill = matcha)) +
    geom_yin_fish()
  expect_output(print(taichi_check(p)), "96 glyphs: matcha (yin)\n",
                fixed = TRUE)
  # no line-up to suggest with only one source
  f <- findings_of(p)
  expect_true(is.na(f$fix[grepl("texture", f$message, fixed = TRUE)]))
})

test_that("the report prints grouped, with marks and fixes", {
  expect_snapshot(print(taichi_check(cafes_plot())))
})
