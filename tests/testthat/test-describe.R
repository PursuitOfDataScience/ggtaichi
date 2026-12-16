library(ggplot2)
library(ggtaichi)

cafes_plot <- function(...) {
  ggplot(cafes_tg, aes(week, neighbourhood)) +
    geom_taichi(yin = matcha, yang = espresso, ...)
}

# Two rows that cross over at known places, and one that never does.
crossing <- function() {
  d <- expand.grid(t = 1:9, row = c("early", "late", "never"),
                   stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
  d$a <- d$t
  d$b <- ifelse(d$row == "early", 3.5, ifelse(d$row == "late", 7.5, 20))
  d
}

test_that("level 1 says what the chart is and how it encodes", {
  txt <- taichi_describe(cafes_plot(shared_legend = TRUE), level = 1)
  expect_match(txt, "A grid of 96 taichi (yin-yang) glyphs", fixed = TRUE)
  expect_match(txt, "week from 1 to 12 runs along the x axis", fixed = TRUE)
  expect_match(txt, "neighbourhood, with 8 categories", fixed = TRUE)
  expect_match(txt, "yin fish (the left half, its head in the upper bulb) shows matcha",
               fixed = TRUE)
  expect_match(txt, "a darker fill means a higher value", fixed = TRUE)
  expect_match(txt, "Both share one colour scale, from 22.2 to 76.1",
               fixed = TRUE)
  # level 1 only: no statistics
  expect_no_match(txt, "cells espresso is higher")
})

test_that("level 2 numbers agree with taichi_summary()", {
  s <- taichi_summary(cafes_tg, yin = matcha, yang = espresso)
  txt <- taichi_describe(cafes_plot(), level = 2)
  expect_match(txt, paste0("In ", sum(s$difference < 0), " of 96 cells ",
                           "espresso is higher, and in ",
                           sum(s$difference > 0), " matcha"), fixed = TRUE)
  r <- formatC(cor(cafes_tg$matcha, cafes_tg$espresso), format = "f",
               digits = 2)
  expect_match(txt, paste0("(r = ", r, ")"), fixed = TRUE)
  widest <- which.max(abs(s$difference))
  expect_match(txt, paste0("week ", cafes_tg$week[widest]), fixed = TRUE)
  expect_match(txt, "On average matcha leads by most in", fixed = TRUE)
})

test_that("level 3 finds trends and where one source overtakes the other", {
  p <- ggplot(crossing(), aes(t, row)) + geom_taichi(yin = a, yang = b)
  txt <- taichi_describe(p, level = 3)
  expect_match(txt, "a tends to rise", fixed = TRUE)
  expect_match(txt, "In 2 of 3 rows a overtakes b, earliest in early (t 4) and latest in late (t 8)",
               fixed = TRUE)
  flat <- ggplot(crossing(), aes(t, row)) +
    geom_taichi(yin = b, yang = b)
  expect_match(taichi_describe(flat, level = 3), "Neither source shows",
               fixed = TRUE)
})

test_that("level 3 is silent without an ordered axis", {
  d <- data.frame(x = rep(c("p", "q"), 3), y = rep(c("u", "v", "w"), each = 2),
                  a = 1:6, b = 6:1)
  p <- ggplot(d, aes(x, y)) + geom_taichi(yin = a, yang = b)
  expect_equal(unclass(taichi_describe(p, level = 3)), "")
})

test_that("the extra channels are described", {
  expect_match(taichi_describe(cafes_plot(explicit = "difference"), 1),
               "Eye size shows the gap matcha - espresso: no eye means the two agree",
               fixed = TRUE)
  expect_match(taichi_describe(cafes_plot(explicit = "log_ratio",
                                          explicit_channel = "angle"), 1),
               "a lean to the left means matcha is higher", fixed = TRUE)
  expect_match(taichi_describe(cafes_plot(explicit = "ratio",
                                          explicit_channel = "radius"), 1),
               "Glyph size shows the ratio matcha / espresso", fixed = TRUE)
  expect_match(taichi_describe(cafes_plot(explicit = "z",
                                          explicit_channel = "border"), 1),
               "Outline width shows", fixed = TRUE)
  expect_match(taichi_describe(cafes_plot(angle = week), 1),
               "turned counter-clockwise by week degrees", fixed = TRUE)
  expect_match(taichi_describe(cafes_plot(angle = 45), 1),
               "Every glyph is turned 45 degrees counter-clockwise.",
               fixed = TRUE)
  expect_match(taichi_describe(cafes_plot(eyes = TRUE, yin_eye_size = week), 1),
               "The yin eye's size shows week", fixed = TRUE)
})

test_that("legend titles name the sources, plotmath and empty ones too", {
  p <- cafes_plot(yin_name = "Matcha sales", yang_name = "Espresso sales")
  expect_match(taichi_describe(p, 1), "shows Matcha sales", fixed = TRUE)
  # a plotmath title is a call, which paste() would split into its parts
  p <- cafes_plot(yin_name = bquote(mu * g), yang_name = expression(beta))
  text <- taichi_describe(p)
  expect_length(text, 1)
  expect_match(text, "shows mu * g and", fixed = TRUE)
  expect_match(taichi_describe(cafes_plot(yin_name = ""), 1),
               "shows matcha and", fixed = TRUE)
})

test_that("ties are named as ties, and a zero gap is not the widest", {
  d <- data.frame(x = 1:3, y = "a", u = c(1, 2, 3), v = c(1, 2, 3))
  text <- taichi_describe(ggplot(d, aes(x, y)) + geom_taichi(yin = u, yang = v),
                          2)
  expect_match(text, "The two are equal in all 3 cells.", fixed = TRUE)
  expect_false(grepl("widest", text))
  d$v <- c(0, 0, 3)
  text <- taichi_describe(ggplot(d, aes(x, y)) + geom_taichi(yin = u, yang = v),
                          2)
  expect_match(text, "In 2 of 3 cells u is higher, and in none v; 1 is a tie.",
               fixed = TRUE)
  d$v <- c(0, 0, 0)
  text <- taichi_describe(ggplot(d, aes(x, y)) + geom_taichi(yin = u, yang = v),
                          2)
  expect_match(text, "In all 3 cells u is higher.", fixed = TRUE)
})

test_that("missing values are counted and their drawing named", {
  d <- cafes_tg
  d$espresso[1:3] <- NA
  p <- ggplot(d, aes(week, neighbourhood)) +
    geom_taichi(yin = matcha, yang = espresso, na_style = "omit")
  expect_match(taichi_describe(p, 2),
               paste("Values are missing for espresso in 3 cells;",
                     "their fish are left out"),
               fixed = TRUE)
})

test_that("facets, single glyphs and categorical fills are described", {
  p <- ggplot(states_tg, aes(week, category)) +
    geom_taichi(yin = Twitter, yang = Google) + facet_wrap(~ state)
  expect_match(taichi_describe(p, 1), "in 4 panels, one per state",
               fixed = TRUE)
  one <- data.frame(x = 1, y = 1, a = 3, b = 7)
  txt <- taichi_describe(ggplot(one, aes(x, y)) + geom_taichi(yin = a,
                                                             yang = b))
  expect_match(txt, "A single taichi (yin-yang) glyph", fixed = TRUE)
  expect_match(txt, "Here b is the higher, 7 against 3", fixed = TRUE)
  disc <- data.frame(x = 1:4, y = 1, m = c("A", "B", "A", "C"),
                     o = c("A", "B", "B", "C"))
  txt <- taichi_describe(ggplot(disc, aes(x, y)) + geom_taichi(yin = m,
                                                              yang = o))
  expect_match(txt, "shows the category of m (3 categories: A, B, C)",
               fixed = TRUE)
  expect_match(txt, "the same category in 3 of 4 cells", fixed = TRUE)
})

test_that("the direction of a supplied or default ggplot2 scale is read", {
  vir <- cafes_plot(yin_scale = scale_taichi_yin_viridis_c,
                    yang_scale = scale_taichi_yang_viridis_c)
  expect_match(taichi_describe(vir, 1), "darker fill means a higher",
               fixed = TRUE)
  plain <- ggplot(cafes_tg, aes(week, neighbourhood)) +
    geom_yin_fish(aes(fill = matcha)) +
    ggnewscale::new_scale_fill() +
    geom_yang_fish(aes(fill = espresso))
  expect_match(taichi_describe(plain, 1), "lighter fill means a higher",
               fixed = TRUE)
})

test_that("width wraps the text for captions", {
  txt <- taichi_describe(cafes_plot(), level = 1, width = 50)
  lines <- strsplit(txt, "\n", fixed = TRUE)[[1]]
  expect_gt(length(lines), 3)
  expect_true(all(nchar(lines) <= 50))
})

test_that("taichi_alt() is levels 1 and 2 as plain text", {
  alt <- taichi_alt(cafes_plot())
  expect_type(alt, "character")
  expect_null(attr(alt, "class"))
  expect_equal(alt, unclass(taichi_describe(cafes_plot(), level = 1:2)),
               ignore_attr = TRUE)
  expect_no_match(alt, "overtakes")
})

test_that("labs(alt = taichi_alt) computes the alt text from the plot", {
  skip_if(utils::packageVersion("ggplot2") < "4.0.0",
          "a function as alt text needs ggplot2 4.0.0")
  p <- cafes_plot() + labs(alt = taichi_alt)
  expect_equal(get_alt_text(p), taichi_alt(cafes_plot()))
})

test_that("a description works as a caption", {
  p <- cafes_plot()
  p <- p + labs(caption = taichi_describe(p, level = 1, width = 80))
  expect_silent(forced_scene(p))
})

test_that("printing wraps the text", {
  txt <- taichi_describe(cafes_plot(), level = 1)
  out <- capture.output(print(txt))
  expect_gt(length(out), 1)
  expect_equal(paste(out, collapse = " "), unclass(txt))
})

test_that("bad input is refused with a clear message", {
  expect_error(taichi_describe(cafes_tg), "must be a ggplot")
  expect_error(taichi_describe(ggplot(cafes_tg, aes(week, matcha)) +
                                 geom_point()), "no taichi layer")
  expect_error(taichi_describe(cafes_plot(), level = 4), "level")
  expect_error(taichi_describe(cafes_plot(), level = integer()), "level")
  expect_error(taichi_describe(cafes_plot(), width = 5), "width")
})

test_that("the descriptions of the bundled data read as recorded", {
  expect_snapshot(print(taichi_describe(cafes_plot(shared_legend = TRUE,
                                                   explicit = "difference"))))
  expect_snapshot(print(taichi_describe(
    ggplot(subset(pitts_tg, week <= 6), aes(week, category)) +
      geom_taichi(yin = Twitter, yang = Google)
  )))
  expect_snapshot(print(taichi_describe(
    ggplot(states_tg, aes(week, category)) +
      geom_taichi(yin = Twitter, yang = Google, explicit = "log_ratio",
                  explicit_channel = "angle") +
      facet_wrap(~ state)
  )))
})
