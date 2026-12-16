#' Check a taichi grid for the problems it cannot show you
#'
#' A taichi plot that draws without an error can still mislead: duplicate
#' rows hidden under one another, a missing value painted like a real one, a
#' pair of colour ramps that are not a fair match, glyphs too small to tell
#' shades apart, or a pattern that is no stronger than noise.
#' `taichi_check()` reads the plot and its data and reports each of these
#' together with the call that fixes it, in the spirit of a linter that is
#' also a fixer (Chen et al. 2022).
#'
#' @section What is checked:
#' The findings fall into four groups:
#' \describe{
#'   \item{Data}{More than one row in a cell (only the last one drawn is
#'     visible), grid cells with no row at all, missing values in one source
#'     or both, and whether a source tends to be missing where the other is
#'     high or low, which would make the visible fish an unfair sample.}
#'   \item{Presentation}{Whether the two continuous ramps are matched in
#'     luminance (see [taichi_check_palette()]); whether an unordered factor
#'     is drawn with a sequential ramp, which suggests an order its levels
#'     do not have; whether a categorical source has more categories than
#'     colours can keep apart; how large each glyph will be on the page; and
#'     whether reordering a categorical axis would expose more structure
#'     (see [taichi_seriate()]).}
#'   \item{Inference}{How many comparisons the grid invites, and whether it is
#'     dense enough to be read as a texture, where the eye finds structure in
#'     noise (see [taichi_lineup()]).}
#'   \item{What the grid cannot show}{A trend along a time axis (or any
#'     evenly spaced numeric one), which the grid
#'     encodes in fill rather than position, and a gap that grows with the
#'     level of the two sources, which only a plot of difference against mean
#'     reveals.}
#' }
#' Each finding is marked `x` (a problem: the plot says something untrue),
#' `!` (worth fixing), `i` (worth knowing) or `v` (checked and fine).
#'
#' @section Glyph size:
#' The size of a glyph depends on the size the figure is drawn at, which the
#' plot does not know. It is estimated from `width` and `height`, allowing
#' room for axes and a legend, so treat it as approximate. Below about a
#' third of a degree of visual angle (about 3 mm at a reading distance of
#' 50 cm) two colours need nearly twice the CIELAB difference to be told apart
#' that they need at two degrees (Stone, Szafir & Setlur 2014), which is the
#' point at which the check suggests binning the fills.
#'
#' @param plot A ggplot holding a taichi layer.
#' @param width,height The size, in inches, the figure will be drawn at, used
#'   to estimate the size of a glyph. They default to the current chunk's
#'   `fig.width` and `fig.height` when called while knitting a document, and
#'   to 7 by 7 inches otherwise.
#'
#' @return An object of class `taichi_check`, whose `print()` method lists
#'   the findings. Its `findings` element is a data frame with one row per
#'   finding: `group`, `status` (`"problem"`, `"caution"`, `"note"` or
#'   `"ok"`), `message` and `fix` (`NA` when there is nothing to change).
#' @references
#' Chen Q, Sun F, Xu X, Chen Z, Wang J, Cao N (2022). VizLinter: a linter and
#' fixer framework for data visualization. *IEEE Transactions on
#' Visualization and Computer Graphics* 28(1), 206-216.
#' \doi{10.1109/TVCG.2021.3114804}
#'
#' Stone M, Szafir DA, Setlur V (2014). An engineering model for color
#' difference as a function of size. *Proceedings of the IS&T Color and
#' Imaging Conference* 22, 253-258.
#' @seealso [taichi_describe()] for a description of the plot in words.
#' @export
#' @examples
#' library(ggplot2)
#'
#' p <- ggplot(cafes_tg, aes(week, neighbourhood)) +
#'   geom_taichi(yin = matcha, yang = espresso)
#' taichi_check(p)
#'
#' # after the fixes it suggests
#' tidy <- taichi_seriate(cafes_tg, week, neighbourhood, matcha, espresso,
#'                        quiet = TRUE)
#' p2 <- ggplot(tidy, aes(week, neighbourhood)) +
#'   geom_taichi(yin = matcha, yang = espresso, palette = "balanced",
#'               shared_limits = TRUE)
#' taichi_check(p2)
taichi_check <- function(plot, width = NULL, height = NULL) {
  size <- figure_size(width, height)
  info <- taichi_plot_info(plot)
  findings <- list()
  add <- function(group, status, message, fix = NA_character_) {
    findings[[length(findings) + 1]] <<- data.frame(
      group = group, status = status, message = message, fix = fix,
      stringsAsFactors = FALSE
    )
  }

  for (f in c(check_cells(info), check_missing(info))) {
    add("Data", f$status, f$message, f$fix)
  }
  for (f in c(check_ramps(info), check_categories(info),
              check_glyph_size(info, size), check_order(info))) {
    add("Presentation", f$status, f$message, f$fix)
  }
  for (f in check_inference(info)) {
    add("Inference", f$status, f$message, f$fix)
  }
  for (f in check_cannot_show(info)) {
    add("What the grid cannot show", f$status, f$message, f$fix)
  }

  findings <- if (length(findings) == 0) {
    data.frame(group = character(), status = character(),
               message = character(), fix = character(),
               stringsAsFactors = FALSE)
  } else {
    do.call(rbind, findings)
  }
  out <- list(
    findings = findings,
    n = info$n,
    labels = info$labels,
    fish = c(if (info$has_yin) "yin", if (info$has_yang) "yang")
  )
  class(out) <- c("taichi_check", "list")
  out
}

#' @export
print.taichi_check <- function(x, ...) {
  lab <- x$labels
  fish <- x$fish %||% c("yin", "yang")
  shows <- paste0(vapply(fish, function(f) lab[[f]], character(1)), " (",
                  fish, ")", collapse = " and ")
  cat("<ggtaichi check> ", x$n, if (x$n == 1) " glyph: " else " glyphs: ",
      shows, "\n", sep = "")
  marks <- c(problem = "x", caution = "!", note = "i", ok = "v")
  width <- max(40, getOption("width", 80) - 6)
  f <- x$findings
  for (g in unique(f$group)) {
    cat("\n", g, "\n", sep = "")
    for (i in which(f$group == g)) {
      text <- strwrap(f$message[i], width = width)
      cat("  ", marks[[f$status[i]]], " ", text[1], "\n", sep = "")
      if (length(text) > 1) cat(paste0("    ", text[-1], "\n"), sep = "")
      if (!is.na(f$fix[i])) {
        fix <- strwrap(f$fix[i], width = width - 5)
        cat("    fix: ", fix[1], "\n", sep = "")
        if (length(fix) > 1) cat(paste0("         ", fix[-1], "\n"), sep = "")
      }
    }
  }
  invisible(x)
}


# The figure size the glyph estimate assumes, in inches.
figure_size <- function(width, height, call = rlang::caller_env()) {
  check_dim <- function(v, arg) {
    if (!is.null(v) && (!is.numeric(v) || length(v) != 1 || !is.finite(v) ||
                        v <= 0)) {
      rlang::abort(paste0("`", arg, "` must be a single positive number of ",
                          "inches, or NULL."), call = call)
    }
  }
  check_dim(width, "width")
  check_dim(height, "height")
  knitting <- isTRUE(getOption("knitr.in.progress")) &&
    requireNamespace("knitr", quietly = TRUE)
  chunk <- function(opt) {
    if (!knitting) return(NULL)
    v <- knitr::opts_current$get(opt)
    if (is.numeric(v) && length(v) == 1 && is.finite(v) && v > 0) v else NULL
  }
  c(width = width %||% chunk("fig.width") %||% 7,
    height = height %||% chunk("fig.height") %||% 7)
}

finding <- function(status, message, fix = NA_character_) {
  list(list(status = status, message = message, fix = fix))
}

# A call to suggest, written with the plot's own column names (not the
# legend titles, which need not be names at all). NULL when the plot does
# not show both sources, since a line-up compares the two.
grid_call <- function(info, fun) {
  if (is.null(info$yin) || is.null(info$yang)) return(NULL)
  col <- info$columns
  paste0(fun, "(data, x = ", col$x, ", y = ", col$y, ", yin = ", col$yin,
         ", yang = ", col$yang, ")")
}


# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

check_cells <- function(info) {
  if (is.null(info$x) || is.null(info$y)) return(list())
  cell <- paste(as.character(info$panel), as.character(info$x),
                as.character(info$y), sep = "\r")
  dup <- sum(duplicated(cell))
  out <- if (dup > 0) {
    cells <- length(unique(cell[duplicated(cell)]))
    finding("problem", paste0(
      cells, if (cells == 1) " cell holds" else " cells hold",
      " more than one row (", dup, " extra). Each row draws its own glyph on ",
      "top of the last, so only one of them is visible."
    ), paste("aggregate to one row per cell first, for example with",
             "stats::aggregate() or dplyr::summarise()"))
  } else {
    finding("ok", "One row per cell.")
  }
  # Empty cells: positions the grid spans in each panel with no row.
  per_panel <- split(seq_along(cell), info$panel)
  expected <- sum(vapply(per_panel, function(idx) {
    axis_positions(info$x[idx]) * axis_positions(info$y[idx])
  }, numeric(1)))
  present <- length(unique(cell))
  if (expected > present && expected < 1e7) {
    out <- c(out, finding("note", paste0(
      expected - present, " of ", expected, " cells of the grid have no row, ",
      "and are left empty."
    )))
  }
  out
}

check_missing <- function(info) {
  yin <- info$yin
  yang <- info$yang
  if (is.null(yin) || is.null(yang)) return(list())
  lab <- info$labels
  a <- sum(is.na(yin) & !is.na(yang))
  b <- sum(!is.na(yin) & is.na(yang))
  both <- sum(is.na(yin) & is.na(yang))
  if (a + b + both == 0) return(finding("ok", "No missing values."))
  bits <- c(
    if (a > 0) paste0(a, if (a == 1) " cell has " else " cells have ",
                      lab$yang, " but no ", lab$yin),
    if (b > 0) paste0(b, if (b == 1) " cell has " else " cells have ",
                      lab$yin, " but no ", lab$yang),
    if (both > 0) paste0(both, if (both == 1) " cell has" else " cells have",
                         " neither")
  )
  text <- paste0(paste(bits, collapse = ", "), ".")
  out <- if (identical(info$na_style, "na_value")) {
    finding("caution", paste0(
      text, " A missing fish is painted in the scale's na.value colour, ",
      "which can pass for a value."
    ), paste("geom_taichi(..., na_style = \"omit\") leaves it out, so a",
             "half-glyph means one source is missing"))
  } else {
    finding("note", paste0(text, if (info$na_style == "omit") {
      " Their fish are left out."
    } else {
      " Their fish are drawn as outlines."
    }))
  }
  # Is one source missing where the other is unusually high or low?
  informative <- function(miss, other, miss_lab, other_lab) {
    if (!is.numeric(other)) return(list())
    keep <- is.finite(other)
    m <- miss[keep]
    v <- other[keep]
    if (sum(m) < 5 || sum(!m) < 5) return(list())
    r <- suppressWarnings(stats::cor(as.numeric(m), v))
    if (!is.finite(r) || abs(r) < 0.3) return(list())
    finding("caution", paste0(
      "Cells missing ", miss_lab, " have ", if (r > 0) "higher" else "lower",
      " ", other_lab, " on average (", format_number(mean(v[m])), " against ",
      format_number(mean(v[!m])), "). The missingness may depend on the ",
      "values, so the fish you can see are not a fair sample of the grid."
    ), if (identical(info$na_style, "omit")) NA_character_ else
      paste("geom_taichi(..., na_style = \"omit\") makes the pattern",
            "visible in the grid"))
  }
  c(out,
    informative(is.na(yin), yang, lab$yin, lab$yang),
    informative(is.na(yang), yin, lab$yang, lab$yin))
}


# ---------------------------------------------------------------------------
# Presentation
# ---------------------------------------------------------------------------

check_ramps <- function(info) {
  if (!is.numeric(info$yin) || !is.numeric(info$yang)) return(list())
  if (isTRUE(info$meta$shared_legend)) {
    return(finding("ok", paste0(
      "Both fish share one ramp, so equal values are equal ink."
    )))
  }
  yin <- fish_ramp(info, "yin")
  yang <- fish_ramp(info, "yang")
  if (is.null(yin) || is.null(yang)) return(list())
  chk <- taichi_check_palette(yin, yang)
  if (chk$verdict == "pass") {
    return(finding("ok", paste0(
      "The two colour ramps are matched in luminance (largest mismatch ",
      format_number(chk$max_luminance_diff), " L*)."
    )))
  }
  finding(if (chk$verdict == "fail") "problem" else "caution", paste0(
    "The two colour ramps differ in luminance by up to ",
    format_number(chk$max_luminance_diff), " L*, so equal values do not ",
    "read as equal ink and one fish looks heavier wherever the two are level."
  ), paste("geom_taichi(..., palette = \"balanced\"), or",
           "shared_legend = TRUE when the two sources share units"))
}

check_categories <- function(info) {
  out <- list()
  meta <- info$meta
  for (fish in c("yin", "yang")) {
    v <- info[[fish]]
    if (is.null(v) || !is_discrete_values(v)) next
    lab <- info$columns[[fish]]
    k <- length(unique(v[!is.na(v)]))
    auto_ramp <- !is.null(meta) &&
      !isTRUE(meta[[paste0("custom_", fish, "_scale")]]) &&
      !isTRUE(meta[[paste0(fish, "_colors_user")]])
    if ((is.factor(v) || is.character(v)) && !is.ordered(v) && k >= 3 &&
        auto_ramp) {
      out <- c(out, finding("caution", paste0(
        "`", lab, "` is an unordered factor drawn with a sequential ramp, ",
        "which suggests an order its ", k, " levels do not have."
      ), paste0(fish, "_colors = grDevices::hcl.colors(", k, ", \"",
                if (fish == "yin") "Dark 3" else "Set 2",
                "\"), or make it an ordered factor if the order is real")))
    }
    if (k > 7) {
      out <- c(out, finding("caution", paste0(
        "`", lab, "` has ", k, " categories. Past about seven, colours stop ",
        "being easy to tell apart, and a taichi glyph asks the reader to keep ",
        "two such sets in mind at once."
      ), "combine the rarer categories, or facet by them"))
    }
  }
  out
}

check_glyph_size <- function(info, size) {
  if (is.null(info$x) || is.null(info$y)) return(list())
  n_panels <- nlevels(info$panel)
  facet <- info$plot$facet
  grid_dims <- if (inherits(facet, "FacetGrid")) {
    p <- facet$params
    rows <- if (length(p$rows)) nlevels(interaction(info$facet[names(p$rows)],
                                                    drop = TRUE)) else 1
    cols <- if (length(p$cols)) nlevels(interaction(info$facet[names(p$cols)],
                                                    drop = TRUE)) else 1
    c(rows, cols)
  } else {
    # facet_wrap()'s own layout: the ncol / nrow asked for, otherwise as
    # square as the panel count allows.
    p <- facet$params
    cols <- p$ncol %||% if (!is.null(p$nrow)) ceiling(n_panels / p$nrow) else
      ceiling(sqrt(n_panels))
    rows <- p$nrow %||% ceiling(n_panels / cols)
    c(rows, cols)
  }
  # Allow for axis labels, a title and a legend: panels get about 80% of
  # the width and 70% of the height.
  panel_w <- size[["width"]] * 0.8 / grid_dims[2]
  panel_h <- size[["height"]] * 0.7 / grid_dims[1]
  nx <- max(1, axis_positions(info$x))
  ny <- max(1, axis_positions(info$y))
  mm <- min(panel_w / nx, panel_h / ny) * 25.4
  degrees <- 2 * atan(mm / 2 / 500) * 180 / pi
  at <- paste0(format_number(size[["width"]]), " x ",
               format_number(size[["height"]]), " in")
  if (degrees < 1 / 3) {
    return(finding("caution", paste0(
      "At ", at, " each glyph is about ", format_number(mm), " mm across ",
      "(", format_number(degrees), " degrees at 50 cm). Marks that small ",
      "need nearly twice the colour difference to tell apart, so the subtler ",
      "shades will be lost."
    ), paste("bin both fills: yin_scale = scale_taichi_yin_binned(),",
             "yang_scale = scale_taichi_yang_binned(), with",
             "shared_limits = TRUE; or draw the figure larger")))
  }
  finding("ok", paste0("Glyphs are about ", format_number(mm),
                       " mm across at ", at, "."))
}

check_order <- function(info) {
  if (!is.numeric(info$yin) || !is.numeric(info$yang)) return(list())
  out <- list()
  field <- seriation_field(info$yin, info$yang, "both")
  for (ax in c("y", "x")) {
    v <- info[[ax]]
    if (is.null(v) || !is.null(not_seriable(v, info$labels[[ax]]))) next
    if (length(unique(v[!is.na(v)])) < 3) next
    other <- if (ax == "y") info$x else info$y
    if (is.null(other)) next
    res <- tryCatch(seriate_axis(v, other, field, "olo"),
                    error = function(e) NULL)
    if (is.null(res) || res$before <= 0) next
    gain <- 1 - res$after / res$before
    if (gain < 0.25) next
    out <- c(out, finding("note", paste0(
      "Reordering `", info$columns[[ax]], "` would make neighbouring ",
      if (ax == "y") "rows" else "columns", " ", round(100 * gain),
      "% less different (neighbour stress), putting levels that behave ",
      "alike side by side."
    ), grid_call(info, "taichi_seriate")))
  }
  out
}


# ---------------------------------------------------------------------------
# Inference
# ---------------------------------------------------------------------------

check_inference <- function(info) {
  n <- info$n
  out <- list()
  if (n >= 50) {
    lineup <- grid_call(info, "taichi_lineup")
    out <- c(out, finding("note", paste0(
      "With ", n, " glyphs the grid is read as a texture, and the eye finds ",
      "blocks and bands in noise as readily as in data."
    ), if (is.null(lineup)) NA_character_ else {
      paste0(lineup, " hides the real grid among null ones; if you cannot ",
             "pick it out, the pattern may be noise")
    }))
  }
  if (n >= 20 && is.numeric(info$yin) && is.numeric(info$yang)) {
    out <- c(out, finding("note", paste0(
      n, " cells are ", n, " comparisons. The widest gap in a grid this size ",
      "is often its largest noise, so treat the extreme cells as places to ",
      "look rather than as findings."
    )))
  }
  out
}


# ---------------------------------------------------------------------------
# What the grid cannot show
# ---------------------------------------------------------------------------

check_cannot_show <- function(info) {
  out <- list()
  lab <- info$columns
  for (ax in c("x", "y")) {
    v <- info[[ax]]
    if (is.null(v) || !looks_like_time(v)) next
    other <- if (ax == "x") "y" else "x"
    rows <- info[[other]]
    facet_by <- if (!is.null(rows) && is_discrete_values(rows)) {
      paste0(" + facet_wrap(~ ", lab[[other]], ")")
    } else {
      ""
    }
    # A line needs a numeric source; a categorical one has no trend to draw.
    series <- if (is.numeric(info$yin)) "yin" else if (is.numeric(info$yang))
      "yang" else NULL
    out <- c(out, finding("note", paste0(
      "`", lab[[ax]], "` runs in order, like time. Within a ",
      if (ax == "x") "row" else "column",
      " the series is carried by fill rather than position, so a trend has ",
      "to be read off neighbouring shades, which the eye does poorly."
    ), if (is.null(series)) NA_character_ else {
      paste0("show the trend beside the grid: ggplot(data, aes(", lab[[ax]],
             ", ", lab[[series]], ")) + geom_line()", facet_by)
    }))
    break
  }
  yin <- info$yin
  yang <- info$yang
  if (is.numeric(yin) && is.numeric(yang)) {
    ok <- is.finite(yin) & is.finite(yang)
    if (sum(ok) >= 10) {
      d <- yin[ok] - yang[ok]
      m <- (yin[ok] + yang[ok]) / 2
      r <- suppressWarnings(stats::cor(d, m))
      if (is.finite(r) && abs(r) >= 0.5) {
        positive <- all(yin[ok] > 0) && all(yang[ok] > 0)
        out <- c(out, finding("note", paste0(
          "The gap between the sources changes with their level (r = ",
          formatC(r, format = "f", digits = 2), " between difference and ",
          "mean). The grid shows where they differ, not that the difference ",
          "scales with size."
        ), if (positive) {
          paste("compare them as a ratio: geom_taichi(...,",
                "explicit = \"log_ratio\"), or plot taichi_summary()'s",
                "difference against mean")
        } else {
          paste("plot taichi_summary()'s difference against its mean",
                "(a Bland-Altman plot)")
        }))
      }
    }
  }
  out
}

# Dates and times, or a numeric axis of evenly spaced values with enough of
# them to be a series.
looks_like_time <- function(v) {
  if (inherits(v, c("Date", "POSIXt"))) return(TRUE)
  if (!is.numeric(v)) return(FALSE)
  u <- sort(unique(v[is.finite(v)]))
  if (length(u) < 6) return(FALSE)
  steps <- diff(u)
  all(abs(steps - steps[1]) < 1e-8 * max(1, abs(steps[1])))
}
