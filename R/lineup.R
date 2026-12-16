#' Is the pattern real? Line-ups and Rorschach plots for a taichi grid
#'
#' The eye is very good at finding blocks, bands and gradients, including in
#' noise, and a dense taichi grid gives it a great deal to work with. Visual
#' inference (Buja et al. 2009; Wickham et al. 2010) is the check designed for
#' exactly that: hide the real plot among plots of data in which the pattern
#' cannot exist, and see whether it can be picked out.
#'
#' `taichi_lineup()` returns `n` copies of the grid, one of them the real data
#' and the rest null data, stacked with a `.sample` column to facet by. Draw
#' them with the plot you already have plus `facet_wrap(~ .sample)`, pick the
#' panel that looks different, then call `taichi_reveal()`. If you picked the
#' real one, the pattern you were looking at is unlikely to be one the null
#' process produces by chance. `taichi_rorschach()` returns only null panels,
#' which is worth looking at *before* the real data: it calibrates how much
#' structure your eye invents.
#'
#' @section The nulls:
#' A null is a version of the data in which the thing being tested cannot
#' exist, so each answers one question:
#' \describe{
#'   \item{`"pairing"`}{*Is the relationship between the two sources real?*
#'     Both fields are kept exactly as they are, rows and all, but which row
#'     of the yang field sits with which row of the yin field is shuffled (no
#'     row keeps its own partner). The pictures of the two sources are
#'     therefore intact and only their correspondence is destroyed, which is
#'     the question a taichi grid exists to ask, and one that permuting a
#'     single column cannot pose. The rows are the levels of the categorical
#'     axis (`y`, unless only `x` is categorical).}
#'   \item{`"cells"`}{*Is there spatial structure at all?* Whole glyphs, both
#'     values together, are shuffled across the cells, which keeps every
#'     glyph and the relationship inside it and destroys where things are.}
#' }
#'
#' @section What a line-up can and cannot tell you:
#' With 20 panels, someone guessing picks the real one 1 time in 20. One
#' analyst running a line-up on their own screen gets a useful sanity check,
#' not a test: a visual p-value needs several independent observers who have
#' not seen the data before (Majumder, Hofmann & Cook 2013), and the
#' \pkg{nullabor} package implements that calculation. Once you have seen the
#' real plot you can no longer be one of those observers, which is another
#' reason to look at the Rorschach first.
#'
#' @section Seriated grids:
#' Reordering rows ([taichi_seriate()]) optimises an objective, so it finds
#' blocks in noise as readily as in data. A seriated plot therefore has to be
#' compared with seriated nulls, or the line-up is unfair to the null panels.
#' With `seriate =`, every panel, real or null, is reordered on its own, and
#' the reordered axis is relabelled with positions (`"1"`, `"2"`, ...),
#' because each panel now has its own order.
#'
#' @inheritParams taichi_seriate
#' @param data A data frame with one row per cell. A faceted data set repeats
#'   every cell once per panel; subset it to one panel first.
#' @param yin,yang Unquoted names (or strings) of the two source columns, as
#'   in [geom_taichi()]. They need to be numeric only when `seriate` is used.
#' @param n Number of panels, at least 2. The default, 20, gives a guesser a
#'   one-in-twenty chance of picking the real one.
#' @param null The null to compare against: `"pairing"` (the default) or
#'   `"cells"`. See the section above.
#' @param seriate `FALSE` (the default), or reorder every panel with
#'   [taichi_seriate()] before stacking: `TRUE` orders on both sources, and
#'   one of `"both"`, `"difference"`, `"yin"` or `"yang"` picks the field, as
#'   its `on` argument does. Use the same field your real plot was ordered on.
#'
#' @return A data frame with the columns of `data` plus an integer `.sample`
#'   from 1 to `n`, one block of rows per panel. For a line-up, which panel
#'   holds the real data is kept out of sight in an attribute until
#'   `taichi_reveal()` is called.
#' @references
#' Buja A, Cook D, Hofmann H, Lawrence M, Lee E-K, Swayne DF, Wickham H
#' (2009). Statistical inference for exploratory data analysis and model
#' diagnostics. *Philosophical Transactions of the Royal Society A* 367,
#' 4361-4383. \doi{10.1098/rsta.2009.0120}
#'
#' Majumder M, Hofmann H, Cook D (2013). Validation of visual statistical
#' inference, applied to linear models. *Journal of the American Statistical
#' Association* 108(503), 942-956. \doi{10.1080/01621459.2013.808157}
#'
#' Wickham H, Cook D, Hofmann H, Buja A (2010). Graphical inference for
#' infovis. *IEEE Transactions on Visualization and Computer Graphics* 16(6),
#' 973-979. \doi{10.1109/TVCG.2010.161}
#' @seealso [taichi_seriate()], whose blocks are what a Rorschach checks.
#' @export
#' @examples
#' library(ggplot2)
#'
#' set.seed(2026)
#' lu <- taichi_lineup(cafes_tg, x = week, y = neighbourhood,
#'                     yin = matcha, yang = espresso, n = 6)
#'
#' ggplot(lu, aes(week, neighbourhood)) +
#'   geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE,
#'               show.legend = FALSE) +
#'   facet_wrap(~ .sample) +
#'   theme_void()
#'
#' # chosen? then
#' taichi_reveal(lu)
#'
#' # all null: how much structure does noise have?
#' ror <- taichi_rorschach(cafes_tg, week, neighbourhood, matcha, espresso,
#'                         n = 4, null = "cells")
#' table(ror$.sample)
taichi_lineup <- function(data, x, y, yin, yang, n = 20,
                          null = c("pairing", "cells"), seriate = FALSE) {
  build_lineup(data, rlang::enquo(x), rlang::enquo(y), rlang::enquo(yin),
               rlang::enquo(yang), n = n, null = null, seriate = seriate,
               real = TRUE)
}

#' @rdname taichi_lineup
#' @export
taichi_rorschach <- function(data, x, y, yin, yang, n = 20,
                             null = c("pairing", "cells"), seriate = FALSE) {
  build_lineup(data, rlang::enquo(x), rlang::enquo(y), rlang::enquo(yin),
               rlang::enquo(yang), n = n, null = null, seriate = seriate,
               real = FALSE)
}

#' @rdname taichi_lineup
#' @param lineup The result of `taichi_lineup()` (or `taichi_rorschach()`).
#' @return `taichi_reveal()` reports which panel holds the real data and
#'   returns its number invisibly (`NA` for a Rorschach, which has none).
#' @export
taichi_reveal <- function(lineup) {
  info <- attr(lineup, "taichi_lineup")
  if (is.null(info)) {
    rlang::abort(paste0(
      "`lineup` must be the result of `taichi_lineup()` or ",
      "`taichi_rorschach()`."
    ))
  }
  if (is.na(info$pos)) {
    rlang::inform(paste0(
      "This is a Rorschach: all ", info$n, " panels are null, so there is no ",
      "real data to find. Any pattern in it is one noise can produce."
    ))
  } else {
    rlang::inform(paste0(
      "The real data is panel ", info$pos, " of ", info$n, "."
    ))
  }
  invisible(info$pos)
}


build_lineup <- function(data, x, y, yin, yang, n, null, seriate, real,
                         call = rlang::caller_env()) {
  if (!is.data.frame(data)) {
    rlang::abort("`data` must be a data frame.", call = call)
  }
  null <- rlang::arg_match0(null, c("pairing", "cells"), arg_nm = "null",
                            error_call = call)
  if (!is.numeric(n) || length(n) != 1 || !is.finite(n) || n < 2 ||
      n != round(n)) {
    rlang::abort("`n` must be a single whole number of 2 or more.",
                 call = call)
  }
  n <- as.integer(n)
  on <- lineup_seriate_on(seriate, call = call)

  cols <- grid_columns(data, x, y, yin, yang,
                       what = if (real) "taichi_lineup()" else
                         "taichi_rorschach()",
                       numeric = !is.null(on), call = call)
  for (nm in c("x", "y", "yin", "yang")) {
    if (is.null(cols$names[[nm]])) {
      rlang::abort(paste0(
        "`", nm, "` must name a column of `data`, not an expression; add ",
        "the expression as a column first."
      ), call = call)
    }
  }
  cell <- paste(as.character(cols$x), as.character(cols$y), sep = "\r")
  if (anyDuplicated(cell)) {
    rlang::abort(c(
      "A line-up needs one row per cell.",
      x = paste0(sum(duplicated(cell)), " rows repeat a (`", cols$labels$x,
                 "`, `", cols$labels$y, "`) cell already present."),
      i = "For faceted data, subset `data` to one panel first."
    ), call = call)
  }
  # Checked once here, so a grid with no categorical axis is refused before
  # any panel is built rather than from deep inside the first one.
  if (!is.null(on)) seriation_axes("auto", cols, call = call)
  blocks <- if (null == "pairing") pairing_axis(cols) else NULL
  if (!is.null(blocks)) {
    k <- length(unique(cols[[blocks]][!is.na(cols[[blocks]])]))
    if (k < 2) {
      rlang::abort(paste0(
        "The pairing null shuffles whole rows of `", cols$labels$yang,
        "`, so `", cols$labels[[blocks]], "` needs at least two levels."
      ), call = call)
    }
    distinct <- derangements(k)
    if (distinct < n - as.integer(real)) {
      rlang::warn(paste0(
        "With ", k, " rows there ",
        if (distinct == 1) "is only 1 distinct way" else
          paste("are only", distinct, "distinct ways"),
        " to re-pair them, so some of the null panels are identical. ",
        "Consider `null = \"cells\"`, or fewer panels."
      ))
    }
  }

  pos <- if (real) sample.int(n, 1) else NA_integer_
  panels <- lapply(seq_len(n), function(i) {
    panel <- if (isTRUE(i == pos)) {
      data
    } else {
      null_panel(data, cols, null, blocks)
    }
    if (!is.null(on)) panel <- seriate_panel(panel, cols, on)
    panel$.sample <- i
    panel
  })
  out <- do.call(rbind, panels)
  rownames(out) <- NULL
  attr(out, "taichi_lineup") <- list(pos = pos, n = n, null = null)
  if (real) {
    rlang::inform(paste0(
      "The real data is hidden in one of ", n, " panels; once you have ",
      "picked one, `taichi_reveal()` shows which it is."
    ))
  }
  out
}

lineup_seriate_on <- function(seriate, call = rlang::caller_env()) {
  if (isFALSE(seriate)) return(NULL)
  if (isTRUE(seriate)) return("both")
  ons <- c("both", "difference", "yin", "yang")
  if (rlang::is_string(seriate) && seriate %in% ons) return(seriate)
  rlang::abort(paste0(
    "`seriate` must be TRUE, FALSE, or one of ",
    paste0("\"", ons, "\"", collapse = ", "), "."
  ), call = call)
}

# The axis whose levels are the rows the pairing null shuffles: the
# categorical one, `y` when both are.
pairing_axis <- function(cols) {
  categorical <- function(v) is.factor(v) || is.character(v) || is.logical(v)
  if (categorical(cols$y)) return("y")
  if (categorical(cols$x)) return("x")
  "y"
}

null_panel <- function(data, cols, null, blocks) {
  yin_col <- cols$names$yin
  yang_col <- cols$names$yang
  if (null == "cells") {
    idx <- sample.int(nrow(data))
    data[[yin_col]] <- cols$yin[idx]
    data[[yang_col]] <- cols$yang[idx]
    return(data)
  }
  # pairing: the yang value of cell (row r, column c) becomes the yang value
  # of cell (row sigma(r), column c), for a shuffle sigma that moves every
  # row. A cell whose new partner does not exist gets NA.
  other <- if (blocks == "y") "x" else "y"
  rows <- as.character(cols[[blocks]])
  lv <- unique(rows[!is.na(rows)])
  sigma <- stats::setNames(lv[random_derangement(length(lv))], lv)
  key <- paste(rows, as.character(cols[[other]]), sep = "\r")
  wanted <- paste(sigma[rows], as.character(cols[[other]]), sep = "\r")
  data[[yang_col]] <- cols$yang[match(wanted, key)]
  data
}

# A uniformly random permutation with no fixed point, by rejection: about
# e tries on average, whatever the size.
random_derangement <- function(k) {
  repeat {
    p <- sample.int(k)
    if (!any(p == seq_len(k))) return(p)
  }
}

# The number of derangements of k items (the subfactorial), capped so that
# a big grid does not overflow.
derangements <- function(k) {
  if (k > 20) return(.Machine$integer.max)
  d <- c(1, 0)
  if (k <= 1) return(d[k + 1])
  for (i in 2:k) d <- c(d, (i - 1) * (d[i] + d[i - 1]))
  d[k + 1]
}

# Reorder one panel on its own and relabel the reordered axis by position, so
# that panels with different orders can share a facetted axis.
seriate_panel <- function(panel, cols, on) {
  pcols <- cols
  for (nm in c("x", "y", "yin", "yang")) {
    pcols[[nm]] <- panel[[cols$names[[nm]]]]
  }
  axes <- seriation_axes("auto", pcols)
  field <- seriation_field(pcols$yin, pcols$yang, on)
  for (ax in axes) {
    other <- if (ax == "y") "x" else "y"
    res <- seriate_axis(pcols[[ax]], pcols[[other]], field, "olo")
    position <- match(as.character(pcols[[ax]]), res$levels)
    panel[[cols$names[[ax]]]] <- factor(position,
                                        levels = seq_along(res$levels))
  }
  panel
}
