library(ggplot2)
library(ggtaichi)

# A grid with an obvious block structure, scrambled: rows r1..r6 come in two
# kinds (high yin / low yang, and the reverse), stored alternating.
block_grid <- function() {
  rows <- paste0("r", 1:6)
  kind <- c(1, 2, 1, 2, 1, 2)
  d <- expand.grid(week = 1:8, row = rows, stringsAsFactors = FALSE)
  k <- kind[match(d$row, rows)]
  d$a <- ifelse(k == 1, 10, 2) + d$week * 0.1
  d$b <- ifelse(k == 1, 2, 10) - d$week * 0.1
  d
}

# All orders a tree allows: each merge can be flipped.
tree_orders <- function(merge, k) {
  if (k < 0) return(list(-k))
  a <- tree_orders(merge, merge[k, 1])
  b <- tree_orders(merge, merge[k, 2])
  out <- list()
  for (x in a) for (y in b) out <- c(out, list(c(x, y), c(y, x)))
  out
}

test_that("optimal leaf ordering finds the best order the tree allows", {
  set.seed(42)
  for (trial in 1:60) {
    n <- sample(3:7, 1)
    d <- as.matrix(dist(matrix(rnorm(n * 3), n)))
    tree <- hclust(as.dist(d), "average")
    best <- min(vapply(tree_orders(tree$merge, n - 1), function(o) {
      ggtaichi:::neighbour_stress(d, o)
    }, numeric(1)))
    got <- ggtaichi:::olo_order(d)
    expect_setequal(got, seq_len(n))
    expect_equal(ggtaichi:::neighbour_stress(d, got), best)
  }
})

test_that("seriation puts rows that behave alike next to each other", {
  d <- block_grid()
  for (m in c("olo", "pca", "mean")) {
    s <- taichi_seriate(d, week, row, a, b, method = m, quiet = TRUE)
    expect_s3_class(s$row, "factor")
    kinds <- c(r1 = 1, r2 = 2, r3 = 1, r4 = 2, r5 = 1, r6 = 2)[levels(s$row)]
    # one change of kind along the new order: two clean blocks
    expect_equal(sum(diff(kinds) != 0), 1, info = m)
    rep <- attr(s, "taichi_seriation")
    expect_lt(rep$after, rep$before)
  }
})

test_that("the data is otherwise untouched", {
  d <- block_grid()
  s <- taichi_seriate(d, week, row, a, b, quiet = TRUE)
  expect_equal(as.character(s$row), d$row)
  expect_equal(s[c("week", "a", "b")], d[c("week", "a", "b")])
})

test_that("the gain is reported, and quiet = TRUE silences it", {
  d <- block_grid()
  expect_message(taichi_seriate(d, week, row, a, b), "neighbour stress")
  expect_silent(taichi_seriate(d, week, row, a, b, quiet = TRUE))
  rep <- attr(taichi_seriate(d, week, row, a, b, quiet = TRUE),
              "taichi_seriation")
  expect_equal(names(rep), c("axis", "column", "method", "on", "before",
                             "after"))
  expect_equal(rep$axis, "y")
  expect_equal(rep$column, "row")
})

test_that("a time axis is never reordered", {
  d <- block_grid()
  # auto skips the numeric week axis and reorders only the rows
  s <- taichi_seriate(d, week, row, a, b, quiet = TRUE)
  expect_equal(attr(s, "taichi_seriation")$axis, "y")
  expect_identical(s$week, d$week)
  # asked for explicitly, it is refused
  expect_error(taichi_seriate(d, week, row, a, b, axis = "x"), "numeric")
  d$date <- as.Date("2026-01-04") + 7 * (d$week - 1)
  expect_error(taichi_seriate(d, date, row, a, b, axis = "x"), "date")
  d$ord <- factor(d$row, ordered = TRUE)
  expect_error(taichi_seriate(d, week, ord, a, b, axis = "y"), "ordered")
  expect_error(taichi_seriate(d, week, ord, a, b), "Neither axis")
})

test_that("both categorical axes can be reordered", {
  d <- block_grid()
  d$col <- paste0("c", d$week)
  s <- taichi_seriate(d, col, row, a, b, quiet = TRUE)
  expect_equal(attr(s, "taichi_seriation")$axis, c("y", "x"))
  expect_s3_class(s$col, "factor")
  expect_setequal(levels(s$col), unique(d$col))
})

test_that("on = picks the field the order is computed from", {
  d <- block_grid()
  for (on in c("both", "difference", "yin", "yang")) {
    s <- taichi_seriate(d, week, row, a, b, on = on, quiet = TRUE)
    expect_equal(attr(s, "taichi_seriation")$on, on)
  }
  # ordering by the mean gap sorts rows by their average difference
  s <- taichi_seriate(d, week, row, a, b, on = "difference", method = "mean",
                      quiet = TRUE)
  gaps <- tapply(d$a - d$b, d$row, mean)[levels(s$row)]
  expect_false(is.unsorted(gaps))
})

test_that("faceted data gets one order, from the cells averaged over panels", {
  s <- taichi_seriate(states_tg, week, category, Twitter, Google, quiet = TRUE)
  expect_setequal(levels(s$category), unique(states_tg$category))
  expect_equal(nrow(s), nrow(states_tg))
})

test_that("missing cells and levels without data are handled", {
  d <- block_grid()
  d$a[c(3, 10, 20)] <- NA
  d <- d[-c(5, 6), ]
  d$row <- factor(d$row, levels = c(paste0("r", 1:6), "empty"))
  s <- taichi_seriate(d, week, row, a, b, quiet = TRUE)
  expect_equal(levels(s$row)[7], "empty")
  expect_setequal(levels(s$row), c(paste0("r", 1:6), "empty"))
})

test_that("two levels or fewer leave the order as it is", {
  d <- data.frame(x = rep(1:3, 2), y = rep(c("q", "p"), each = 3),
                  a = 1:6, b = 6:1)
  s <- taichi_seriate(d, x, y, a, b, quiet = TRUE)
  expect_equal(levels(s$y), c("p", "q"))
  # ... apart from a level with no data, which goes last as always
  d$y <- factor(d$y, levels = c("p", "empty", "q"))
  s <- taichi_seriate(d, x, y, a, b, quiet = TRUE)
  expect_equal(levels(s$y), c("p", "q", "empty"))
})

test_that("an order no better than the current one is kept", {
  # every order of an all-equal field ties, so nothing should move
  d <- data.frame(x = rep(1:4, 4), y = rep(c("d", "b", "a", "c"), each = 4),
                  a = 1, b = 1)
  d$y <- factor(d$y, levels = c("d", "b", "a", "c"))
  expect_message(s <- taichi_seriate(d, x, y, a, b), "Kept the order of `y`")
  expect_equal(levels(s$y), c("d", "b", "a", "c"))
})

test_that("of an order and its reverse, the one nearer the current is used", {
  set.seed(7)
  for (trial in 1:10) {
    d <- expand.grid(x = 1:6, y = paste0("r", 1:7), stringsAsFactors = FALSE)
    d$a <- rnorm(nrow(d))
    d$b <- rnorm(nrow(d))
    s <- taichi_seriate(d, x, y, a, b, quiet = TRUE)
    pos <- match(levels(s$y), paste0("r", 1:7))
    expect_gte(cor(pos, 1:7), 0)
  }
})

test_that("bad input is refused with a clear message", {
  d <- block_grid()
  expect_error(taichi_seriate(1:3, week, row, a, b), "data frame")
  expect_error(taichi_seriate(d, week, row, a), "`yang` is required")
  expect_error(taichi_seriate(d, week, row, nope, b), "not found")
  d$k <- letters[1:6]
  expect_error(taichi_seriate(d, week, row, k, b), "numeric")
  expect_error(taichi_seriate(d, week, toupper(row), a, b), "expression")
  expect_error(taichi_seriate(d, week, row, a, b, method = "tsp"), "method")
  expect_error(taichi_seriate(d, week, row, a, b, quiet = "yes"), "quiet")
})

test_that("the result draws as an ordinary taichi plot", {
  s <- taichi_seriate(cafes_tg, week, neighbourhood, matcha, espresso,
                      quiet = TRUE)
  p <- ggplot(s, aes(week, neighbourhood)) +
    geom_taichi(yin = matcha, yang = espresso)
  b <- ggplot_build(p)
  expect_equal(levels(s$neighbourhood),
               b$layout$panel_params[[1]]$y$get_labels())
})
