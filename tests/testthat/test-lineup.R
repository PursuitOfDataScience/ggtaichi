library(ggplot2)
library(ggtaichi)

small_grid <- function(rows = 5) {
  d <- expand.grid(week = 1:6, place = paste0("p", seq_len(rows)),
                   stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
  d$a <- seq_len(nrow(d))
  d$b <- rev(seq_len(nrow(d))) * 10
  d
}

test_that("a line-up stacks n panels, one of them the real data", {
  set.seed(1)
  d <- small_grid()
  lu <- suppressMessages(taichi_lineup(d, week, place, a, b, n = 7))
  expect_equal(nrow(lu), 7 * nrow(d))
  expect_equal(sort(unique(lu$.sample)), 1:7)
  pos <- attr(lu, "taichi_lineup")$pos
  real <- lu[lu$.sample == pos, names(d)]
  rownames(real) <- NULL
  expect_equal(real, d)
  expect_message(revealed <- taichi_reveal(lu), paste("panel", pos))
  expect_equal(revealed, pos)
})

test_that("the pairing null keeps both fields and breaks only the pairing", {
  set.seed(2)
  d <- small_grid()
  lu <- suppressMessages(taichi_lineup(d, week, place, a, b, n = 6))
  pos <- attr(lu, "taichi_lineup")$pos
  for (i in setdiff(1:6, pos)) {
    panel <- lu[lu$.sample == i, ]
    # yin is exactly as it was
    expect_equal(panel$a, d$a)
    # yang is the same field with whole rows moved: every row of the panel
    # is some other row of the original, intact
    by_row <- split(panel$b, panel$place)
    orig <- split(d$b, d$place)
    matched <- vapply(names(by_row), function(r) {
      hit <- vapply(orig, function(o) isTRUE(all.equal(o, by_row[[r]])),
                    logical(1))
      names(orig)[hit][1]
    }, character(1))
    expect_setequal(matched, names(orig))
    # and no row keeps its own partner
    expect_true(all(matched != names(by_row)))
  }
})

test_that("the cells null moves whole glyphs", {
  set.seed(3)
  d <- small_grid()
  ror <- taichi_rorschach(d, week, place, a, b, n = 3, null = "cells")
  for (i in 1:3) {
    panel <- ror[ror$.sample == i, ]
    expect_setequal(paste(panel$a, panel$b), paste(d$a, d$b))
    expect_equal(panel[c("week", "place")], d[c("week", "place")],
                 ignore_attr = TRUE)
  }
})

test_that("a Rorschach has no real panel to reveal", {
  set.seed(4)
  ror <- taichi_rorschach(small_grid(), week, place, a, b, n = 4)
  expect_true(is.na(attr(ror, "taichi_lineup")$pos))
  expect_message(out <- taichi_reveal(ror), "Rorschach")
  expect_true(is.na(out))
  expect_silent(taichi_rorschach(small_grid(), week, place, a, b, n = 2))
})

test_that("the line-up announces itself, and the RNG makes it reproducible", {
  d <- small_grid()
  expect_message(taichi_lineup(d, week, place, a, b, n = 3), "taichi_reveal")
  set.seed(9)
  one <- suppressMessages(taichi_lineup(d, week, place, a, b, n = 5))
  set.seed(9)
  two <- suppressMessages(taichi_lineup(d, week, place, a, b, n = 5))
  expect_identical(one, two)
})

test_that("the pairing null shuffles the categorical axis, wherever it is", {
  set.seed(5)
  d <- small_grid()
  # place on x, week on y: rows of yang are now the levels of x
  lu <- suppressMessages(taichi_lineup(d, place, week, a, b, n = 3))
  pos <- attr(lu, "taichi_lineup")$pos
  panel <- lu[lu$.sample == setdiff(1:3, pos)[1], ]
  expect_equal(panel$a, d$a)
  as_rows <- function(v, g) unname(vapply(split(v, g), paste, "",
                                          collapse = ","))
  expect_setequal(as_rows(panel$b, panel$place), as_rows(d$b, d$place))
})

test_that("few rows warn that null panels will repeat", {
  d <- small_grid(rows = 3)
  expect_warning(suppressMessages(taichi_lineup(d, week, place, a, b, n = 5)),
                 "only 2 distinct")
  expect_no_warning(suppressMessages(
    taichi_lineup(d, week, place, a, b, n = 5, null = "cells")
  ))
})

test_that("seriate = reorders every panel on its own and relabels by position", {
  set.seed(6)
  d <- small_grid()
  lu <- suppressMessages(taichi_lineup(d, week, place, a, b, n = 4,
                                       seriate = "difference"))
  expect_s3_class(lu$place, "factor")
  expect_equal(levels(lu$place), as.character(1:5))
  expect_true(all(table(lu$.sample, lu$place) == 6))
  # TRUE means "both"; nonsense is refused
  expect_silent(taichi_rorschach(d, week, place, a, b, n = 2, seriate = TRUE))
  expect_error(taichi_lineup(d, week, place, a, b, seriate = "rows"),
               "seriate")
})

test_that("bad input is refused with a clear message", {
  d <- small_grid()
  expect_error(taichi_lineup(1:3, week, place, a, b), "data frame")
  expect_error(taichi_lineup(d, week, place, a, b, n = 1), "`n`")
  expect_error(taichi_lineup(d, week, place, a, b, n = 2.5), "`n`")
  expect_error(taichi_lineup(d, week, place, a, b, null = "rows"), "null")
  expect_error(taichi_lineup(rbind(d, d), week, place, a, b), "one row per cell")
  one_row <- d[d$place == "p1", ]
  expect_error(taichi_lineup(one_row, week, place, a, b), "at least two")
  expect_error(taichi_lineup(d, week, toupper(place), a, b), "expression")
  d$k <- letters[seq_len(nrow(d))]
  expect_error(taichi_lineup(d, week, place, k, b, seriate = TRUE), "numeric")
  expect_error(taichi_reveal(d), "taichi_lineup")
  # a discrete source is fine without seriation
  expect_no_error(suppressMessages(taichi_lineup(d, week, place, k, b, n = 2)))
})

test_that("the line-up draws with facet_wrap()", {
  set.seed(7)
  lu <- suppressMessages(
    taichi_lineup(cafes_tg, week, neighbourhood, matcha, espresso, n = 4)
  )
  p <- ggplot(lu, aes(week, neighbourhood)) +
    geom_taichi(yin = matcha, yang = espresso) +
    facet_wrap(~ .sample)
  b <- ggplot_build(p)
  expect_equal(nrow(b$layout$layout), 4)
})
