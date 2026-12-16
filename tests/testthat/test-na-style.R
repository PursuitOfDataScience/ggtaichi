library(ggplot2)
library(ggtaichi)

# na_style: how a fish whose value is missing is drawn. The cell has four
# states (both, yin only, yang only, neither), and "omit" / "hollow" are the
# two styles that show all four.

na_data <- data.frame(
  x = rep(1:3, 2), y = rep(1:2, each = 3),
  a = c(1, NA, 3, 4, 5, NA),
  b = c(NA, 2, 3, NA, 5, 6)
)

fish_polygons <- function(p) {
  polys <- collect_grobs(forced_scene(p), "polygon")
  vapply(polys, function(g) length(unique(g$id)), integer(1))
}

test_that("the default paints a missing fish, exactly as before", {
  p <- ggplot(na_data, aes(x, y)) + geom_taichi(yin = a, yang = b)
  expect_equal(fish_polygons(p), c(6L, 6L))
})

test_that("na_style = 'omit' leaves out the missing fish and its eye", {
  p <- ggplot(na_data, aes(x, y)) +
    geom_taichi(yin = a, yang = b, na_style = "omit", eyes = TRUE)
  scene <- forced_scene(p)
  polys <- collect_grobs(scene, "polygon")
  expect_equal(vapply(polys, function(g) length(unique(g$id)), integer(1)),
               c(4L, 4L))
  expect_equal(count_circles(scene), 8L)
})

test_that("na_style = 'hollow' keeps the outline and drops fill and eye", {
  p <- ggplot(na_data, aes(x, y)) +
    geom_taichi(yin = a, yang = b, na_style = "hollow", eyes = TRUE)
  scene <- forced_scene(p)
  polys <- collect_grobs(scene, "polygon")
  expect_equal(vapply(polys, function(g) length(unique(g$id)), integer(1)),
               c(6L, 6L))
  yin <- polys[[1]]$gp
  expect_true(all(is.na(yin$fill[is.na(na_data$a)])))
  expect_true(all(!is.na(yin$fill[!is.na(na_data$a)])))
  # an outline the reader can see, where the layer itself has none
  expect_true(all(yin$col[is.na(na_data$a)] == "grey50"))
  expect_true(all(is.na(yin$col[!is.na(na_data$a)])))
  expect_equal(count_circles(scene), 8L)
})

test_that("hollow keeps the layer's own outline colour when it has one", {
  p <- ggplot(na_data, aes(x, y)) +
    geom_taichi(yin = a, yang = b, na_style = "hollow", colour = "navy")
  polys <- collect_grobs(forced_scene(p), "polygon")
  expect_true(all(polys[[1]]$gp$col == "navy"))
})

test_that("missingness is found after ggnewscale renames the fill", {
  # geom_taichi() puts a new_scale_fill() break between the fish, which
  # renames the yin layer's fill to fill_ggnewscale_1 until just before
  # drawing; the fish geoms used by hand go through the same renaming.
  p <- ggplot(na_data, aes(x, y)) +
    geom_yin_fish(aes(fill = a), na_style = "omit") +
    ggnewscale::new_scale_fill() +
    geom_yang_fish(aes(fill = b), na_style = "omit")
  expect_equal(fish_polygons(p), c(4L, 4L))
})

test_that("a value dropped for falling outside the limits still counts as data", {
  p <- ggplot(na_data, aes(x, y)) +
    geom_taichi(yin = a, yang = b, na_style = "omit", limits = c(0, 4))
  # yin: two NAs omitted, the 5 is out of range but present, so drawn
  expect_equal(fish_polygons(p), c(4L, 4L))
})

test_that("omit and hollow keep the NA key out of an automatic discrete legend", {
  d <- na_data
  d$k <- factor(c("u", NA, "v", "u", "v", NA))
  na_translate <- function(style) {
    p <- ggplot(d, aes(x, y)) + geom_taichi(yin = k, yang = b, na_style = style)
    b <- ggplot_build(p)
    fills <- Filter(function(s) any(grepl("^fill", s$aesthetics)),
                    b$plot$scales$scales)
    fills[[1]]$na.translate
  }
  expect_true(na_translate("na_value"))
  expect_false(na_translate("omit"))
  expect_false(na_translate("hollow"))
  # an explicit choice through ... still wins (... reaches both scales, so
  # both fish are discrete here)
  d$j <- factor(c("p", "q", NA, "p", "q", "q"))
  p <- ggplot(d, aes(x, y)) +
    geom_taichi(yin = k, yang = j, na_style = "omit", na.translate = TRUE)
  b <- ggplot_build(p)
  fills <- Filter(function(s) any(grepl("^fill", s$aesthetics)),
                  b$plot$scales$scales)
  expect_true(fills[[1]]$na.translate)
})

test_that("na_style is validated, in geom_taichi() and in the fish geoms", {
  expect_error(geom_taichi(yin = a, yang = b, na_style = "drop"), "na_style")
  expect_error(geom_yin_fish(na_style = "drop"), "na_style")
  expect_error(geom_yang_fish(na_style = TRUE), "na_style")
})

test_that("interactive omit drops the missing fish's attributes with it", {
  skip_if_not_installed("ggiraph")
  p <- ggplot(na_data, aes(x, y)) +
    geom_taichi(yin = a, yang = b, na_style = "omit", interactive = TRUE)
  html <- ggiraph::girafe(ggobj = p)$x$html
  # four drawn fish per layer, each carrying a tooltip
  expect_equal(lengths(regmatches(html, gregexpr("<polygon[^>]*title=", html))),
               8L)
})

test_that("na_style composes with explicit encoding and facets", {
  d <- rbind(transform(na_data, g = "p"), transform(na_data, g = "q"))
  p <- ggplot(d, aes(x, y)) +
    geom_taichi(yin = a, yang = b, na_style = "omit",
                explicit = "difference") +
    facet_wrap(~ g)
  expect_silent(forced_scene(p))
  expect_equal(fish_polygons(p), c(4L, 4L, 4L, 4L))
})
