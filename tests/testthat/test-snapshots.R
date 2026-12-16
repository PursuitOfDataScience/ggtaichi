# Visual-regression snapshots with vdiffr.
#
# These snapshots guard against silent rendering regressions in the glyph
# geometry, the eyes and the rotation.  They are skipped when vdiffr is not
# installed.
#
# They are also skipped on CRAN and on CI, because a single committed reference
# SVG cannot match every rendering stack.  Two things drift independently of
# ggtaichi: text metrics (the svglite / systemfonts versions and the platform's
# font stack shift every label by a fraction of a point, which moves the panel),
# and the continuous legend colourbar, which `guide_colourbar()` emits as an
# embedded base64 PNG that different R graphics engines encode differently:
# under R 4.3.2, six of the original seven snapshots differed from the R >= 4.4
# references by nothing but those raster bytes.  The references here were generated with
# R 4.4.1, ggplot2 4.0.3 and vdiffr 1.0.9; regenerate them on that stack (or
# whatever the current reference is) rather than on an older R.
#
# Run them locally (`devtools::test()`) to review visual changes; the package
# logic is covered by the non-visual tests.

library(ggplot2)
library(ggtaichi)

# Every test starts with this, naming its reference, rather than the file
# starting with the skips. At the end of a full local run testthat deletes
# every snapshot file that no test announced, and a skipped
# expect_doppelganger() announces nothing, so running the suite without
# vdiffr, or on an older ggplot2, used to wipe _snaps/snapshots/. Announcing
# the file first keeps it, whichever skip then fires.
skip_visual <- function(name) {
  if (exists("announce_snapshot_file", asNamespace("testthat"))) {
    testthat::announce_snapshot_file(name = paste0(name, ".svg"))
  }
  skip_if_not_installed("vdiffr")
  # The references are drawn with ggplot2 4.x, whose theme and legend
  # defaults differ from 3.4 / 3.5 in ways that have nothing to do with
  # ggtaichi; on an older ggplot2 every comparison would fail for that alone.
  skip_if(utils::packageVersion("ggplot2") < "4.0.0",
          "the vdiffr references are drawn with ggplot2 4.x")
  skip_on_ci()
  # vdiffr already passes cran = FALSE to expect_snapshot_file(); this makes
  # the same guarantee explicit and independent of that default.
  skip_on_cran()
}

# A small, deterministic grid used across several snapshots.
snap_data <- data.frame(
  x = rep(1:3, each = 3),
  y = rep(1:3, 3),
  yin = c(1, 5, 2, 8, 3, 7, 4, 6, 9),
  yang = c(9, 4, 6, 2, 7, 3, 8, 1, 5)
)

test_that("basic taichi grid snapshot", {
  skip_visual("basic-taichi")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang) +
    coord_fixed()
  vdiffr::expect_doppelganger("basic-taichi", p)
})

test_that("taichi with eyes snapshot", {
  skip_visual("taichi-eyes")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, eyes = TRUE) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-eyes", p)
})

test_that("taichi with data-driven eyes snapshot", {
  skip_visual("taichi-data-eyes")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, eyes = TRUE,
                yin_eye_size = yang, yang_eye_size = yin) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-data-eyes", p)
})

test_that("taichi with rotation snapshot", {
  skip_visual("taichi-rotated")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, angle = 45) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-rotated", p)
})

test_that("taichi with categorical fills snapshot", {
  skip_visual("taichi-categorical")
  d <- data.frame(
    x = c(1, 2, 1, 2),
    y = c(2, 2, 1, 1),
    yin = factor(c("A", "B", "C", "A")),
    yang = factor(c("win", "loss", "win", "loss"))
  )
  p <- ggplot(d, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-categorical", p)
})

test_that("taichi with theme_taichi snapshot", {
  skip_visual("taichi-themed")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang) +
    coord_fixed() +
    theme_taichi()
  vdiffr::expect_doppelganger("taichi-themed", p)
})

test_that("taichi with a shared legend snapshot", {
  skip_visual("taichi-shared-legend")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, shared_legend = TRUE) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-shared-legend", p)
})

# --- 0.3.0 channels -------------------------------------------------------

test_that("explicit difference as eye size snapshot", {
  skip_visual("taichi-explicit-eye")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, explicit = "difference") +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-explicit-eye", p)
})

test_that("explicit difference as tilt snapshot", {
  skip_visual("taichi-explicit-angle")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, explicit = "difference",
                explicit_channel = "angle") +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-explicit-angle", p)
})

test_that("explicit difference as outline width snapshot", {
  skip_visual("taichi-explicit-border")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, explicit = "difference",
                explicit_channel = "border") +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-explicit-border", p)
})

test_that("explicit difference as glyph radius snapshot", {
  skip_visual("taichi-explicit-radius")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, explicit = "difference",
                explicit_channel = "radius") +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-explicit-radius", p)
})

test_that("balanced palette snapshot", {
  skip_visual("taichi-palette-balanced")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, palette = "balanced",
                shared_limits = TRUE) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-palette-balanced", p)
})

test_that("binned fills snapshot", {
  skip_visual("taichi-binned")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang,
                yin_scale = scale_taichi_yin_binned(n.breaks = 4),
                yang_scale = scale_taichi_yang_binned(n.breaks = 4),
                shared_limits = TRUE) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-binned", p)
})

test_that("taichi legend keys snapshot", {
  skip_visual("taichi-key-glyph")
  d <- data.frame(
    x = c(1, 2, 1, 2),
    y = c(2, 2, 1, 1),
    yin = factor(c("A", "B", "C", "A")),
    yang = factor(c("win", "loss", "win", "loss"))
  )
  p <- ggplot(d, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, eyes = TRUE) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-key-glyph", p)
})

test_that("difference heatmap snapshot", {
  skip_visual("taichi-diff-tiles")
  p <- ggplot(snap_data, aes(x, y)) +
    geom_taichi_diff(yin = yin, yang = yang) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-diff-tiles", p)
})

# One source missing in some cells, the other in others, and both in one:
# the four states of a taichi cell.
na_snap <- snap_data
na_snap$yin[c(2, 6, 9)] <- NA
na_snap$yang[c(4, 9)] <- NA

test_that("na_style = 'omit' snapshot", {
  skip_visual("taichi-na-omit")
  p <- ggplot(na_snap, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, na_style = "omit", eyes = TRUE) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-na-omit", p)
})

test_that("na_style = 'hollow' snapshot", {
  skip_visual("taichi-na-hollow")
  p <- ggplot(na_snap, aes(x, y)) +
    geom_taichi(yin = yin, yang = yang, na_style = "hollow", eyes = TRUE) +
    coord_fixed()
  vdiffr::expect_doppelganger("taichi-na-hollow", p)
})
