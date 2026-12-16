#' Reorder the rows or columns of a taichi grid so that its structure shows
#'
#' A categorical axis has no natural order, and the default one (alphabetical,
#' or whatever order the factor levels happen to be in) hides the grid's
#' structure: rows that behave alike end up far apart, and a block of
#' disagreement is broken into scattered cells. `taichi_seriate()` reorders
#' the levels of such an axis so that similar rows (or columns) sit next to
#' each other, which is the oldest trick in heatmap design (Behrisch et al.
#' 2016) and works for the same reason on a grid of glyphs. Grouping also
#' makes the unexpected cell easier to find: an odd one out is far more
#' visible among neighbours that resemble each other.
#'
#' It returns the data with the reordered axis as a factor, so the plot
#' itself is unchanged: draw it exactly as before.
#'
#' @section What the order is computed from:
#' `on` picks the field. `"both"` uses both sources, each standardised across
#' the grid first so that neither dominates through its units; `"yin"` or
#' `"yang"` uses one. `"difference"` (`yin - yang`) is the one specific to a
#' taichi grid: it puts the rows where the two sources disagree in the same
#' way next to each other, so the disagreement reads as a block rather than as
#' scattered cells.
#'
#' @section Methods:
#' \describe{
#'   \item{`"olo"`}{The default. Average-linkage hierarchical clustering of the
#'     rows, with the leaves put in the order that makes neighbouring rows as
#'     alike as the tree allows (optimal leaf ordering, Bar-Joseph, Gifford &
#'     Jaakkola 2001). Best at blocks: groups of rows that behave alike. Of
#'     an order and its reverse, which are equally good, the one nearer the
#'     current order is used, and if no order the tree allows beats the
#'     current one, the rows stay as they are.}
#'   \item{`"pca"`}{Rows ordered by their score on the first principal
#'     component. Best at gradients, where rows change smoothly from one kind
#'     to another.}
#'   \item{`"mean"`}{Rows ordered by their average value on the field, lowest
#'     first. The simplest to explain: with `on = "difference"` it sorts the
#'     rows by their average gap.}
#' }
#'
#' @section The gain, and a warning about it:
#' Unless `quiet = TRUE`, the function reports how much the reordering
#' changed the *neighbour stress* of the field: the sum of squared differences
#' between adjacent rows (columns, for `x`), which is the part of Niermann's
#' (2005) stress measure that a reordering can change. A small gain means the
#' new order has rearranged the reader's picture for little reason.
#'
#' A large gain is not proof of structure either. Reordering optimises an
#' objective, and an optimiser will find blocks in pure noise. To check that
#' the blocks are real, compare the seriated plot with seriated plots of null
#' data: [taichi_lineup()] and [taichi_rorschach()] take `seriate =` for
#' exactly that.
#'
#' @section Time is never reordered:
#' Reordering is right for a categorical axis and destroys the data on a
#' temporal one: a week axis put in "similarity order" is no longer a time
#' series. So only an unordered factor, a character or a logical axis is
#' reordered. A numeric, date or date-time axis, or an ordered factor, is
#' refused with an error when you ask for it explicitly, and skipped by
#' `axis = "auto"`. A categorical axis that secretly holds time (week labels
#' stored as text, say) cannot be recognised, so store time as a date, a
#' number or an ordered factor.
#'
#' @param data A data frame, the one the plot is drawn from. Rows sharing a
#'   cell (as in faceted data, where every panel repeats the same cells) are
#'   averaged, so a faceted grid gets one order shared by all its panels.
#' @param x,y Unquoted column names (or strings) giving the cell positions,
#'   as mapped in the plot.
#' @param yin,yang Unquoted names (or strings) of the two numeric source
#'   columns, as in [geom_taichi()].
#' @param on Which field to order by: `"both"` (the default), `"difference"`,
#'   `"yin"` or `"yang"`. See the section above.
#' @param axis Which axis to reorder: `"auto"` (the default: every axis that
#'   is categorical), `"y"`, `"x"` or `"both"`.
#' @param method `"olo"` (the default), `"pca"` or `"mean"`. See Methods.
#' @param quiet If `FALSE` (the default), report the change in neighbour
#'   stress as a message.
#'
#' @return `data`, with each reordered axis column turned into a factor whose
#'   levels are in the new order (levels with no data go last). The attribute
#'   `"taichi_seriation"` holds one row per reordered axis: the `axis` and
#'   `column`, the `method` and `on` used, and the neighbour stress
#'   `before` and `after`.
#' @references
#' Bar-Joseph Z, Gifford DK, Jaakkola TS (2001). Fast optimal leaf ordering
#' for hierarchical clustering. *Bioinformatics* 17(suppl. 1), S22-S29.
#' \doi{10.1093/bioinformatics/17.suppl_1.S22}
#'
#' Behrisch M, Bach B, Henry Riche N, Schreck T, Fekete J-D (2016). Matrix
#' reordering methods for table and network visualization. *Computer Graphics
#' Forum* 35(3), 693-716. \doi{10.1111/cgf.12935}
#'
#' Niermann S (2005). Optimizing the ordering of tables with evolutionary
#' computation. *The American Statistician* 59(1), 41-46.
#' \doi{10.1198/000313005X22770}
#' @seealso [taichi_lineup()] to check that the structure a reordering
#'   exposes is not noise.
#' @export
#' @examples
#' library(ggplot2)
#'
#' # neighbourhoods that behave alike end up side by side
#' seriated <- taichi_seriate(cafes_tg, x = week, y = neighbourhood,
#'                            yin = matcha, yang = espresso)
#' levels(seriated$neighbourhood)
#'
#' ggplot(seriated, aes(week, neighbourhood)) +
#'   geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE) +
#'   theme_taichi()
#'
#' # order by the gap instead, so disagreement forms blocks
#' by_gap <- taichi_seriate(cafes_tg, week, neighbourhood, matcha, espresso,
#'                          on = "difference", method = "mean")
#' levels(by_gap$neighbourhood)
taichi_seriate <- function(data, x, y, yin, yang,
                           on = c("both", "difference", "yin", "yang"),
                           axis = c("auto", "y", "x", "both"),
                           method = c("olo", "pca", "mean"),
                           quiet = FALSE) {
  if (!is.data.frame(data)) {
    rlang::abort("`data` must be a data frame.")
  }
  on <- rlang::arg_match0(on, c("both", "difference", "yin", "yang"),
                          arg_nm = "on")
  axis <- rlang::arg_match0(axis, c("auto", "y", "x", "both"),
                            arg_nm = "axis")
  method <- rlang::arg_match0(method, c("olo", "pca", "mean"),
                              arg_nm = "method")
  check_flag(quiet, "quiet")

  cols <- grid_columns(
    data,
    x = rlang::enquo(x), y = rlang::enquo(y),
    yin = rlang::enquo(yin), yang = rlang::enquo(yang),
    what = "taichi_seriate()"
  )
  field <- seriation_field(cols$yin, cols$yang, on)

  axes <- seriation_axes(axis, cols)
  out <- data
  report <- list()
  moved <- logical()
  for (ax in axes) {
    other <- if (ax == "y") "x" else "y"
    col_name <- cols$names[[ax]]
    if (is.null(col_name)) {
      rlang::abort(paste0(
        "`", ax, "` must name a column of `data` to be reordered, not an ",
        "expression; add the expression as a column first."
      ))
    }
    res <- seriate_axis(cols[[ax]], cols[[other]], field, method)
    moved <- c(moved, !identical(res$levels, axis_levels(cols[[ax]])))
    out[[col_name]] <- factor(as.character(cols[[ax]]), levels = res$levels)
    report[[length(report) + 1]] <- data.frame(
      axis = ax, column = col_name, method = method, on = on,
      before = res$before, after = res$after,
      stringsAsFactors = FALSE
    )
  }
  report <- do.call(rbind, report)
  attr(out, "taichi_seriation") <- report

  if (!quiet) {
    rlang::inform(seriation_message(report, cols, moved))
  }
  out
}


# ---------------------------------------------------------------------------
# Shared input handling for the data verbs (taichi_seriate(), the line-ups)
# ---------------------------------------------------------------------------

# Evaluate the x / y / yin / yang columns of a grid, with the errors naming
# what the caller supplied. `names` records which of x and y are plain
# column names, since only those can be written back.
grid_columns <- function(data, x, y, yin, yang, what, numeric = TRUE,
                         call = rlang::caller_env()) {
  quos <- list(x = x, y = y, yin = yin, yang = yang)
  out <- list(names = list(), labels = list())
  for (nm in names(quos)) {
    # Missing is checked first: as_column_quo() cannot look inside a
    # quosure whose argument was never supplied.
    quo <- quos[[nm]]
    if (!rlang::quo_is_missing(quo)) quo <- as_column_quo(quo)
    if (rlang::quo_is_missing(quo) || rlang::quo_is_null(quo)) {
      rlang::abort(paste0("`", nm, "` is required: name a column of `data`."),
                   call = call)
    }
    vals <- tryCatch(rlang::eval_tidy(quo, data), error = function(e) e)
    if (inherits(vals, "error")) {
      rlang::abort(paste0(
        "Column `", rlang::as_label(quo), "` (supplied to `", nm,
        "`) was not found in `data`."
      ), call = call)
    }
    if (length(vals) != nrow(data)) {
      rlang::abort(paste0(
        "`", nm, "` must be a column of `data`, one value per row; `",
        rlang::as_label(quo), "` has ", length(vals), "."
      ), call = call)
    }
    out[[nm]] <- vals
    out$labels[[nm]] <- rlang::as_label(quo)
    expr <- rlang::quo_get_expr(quo)
    if (is.name(expr)) out$names[[nm]] <- as.character(expr)
  }
  if (numeric && (!is.numeric(out$yin) || !is.numeric(out$yang))) {
    rlang::abort(paste0(
      "`", what, "` needs numeric `yin` and `yang` columns; `",
      out$labels$yin, "` and `", out$labels$yang, "` are not both numeric."
    ), call = call)
  }
  out
}

# Is this axis categorical, and so free to be put in any order? Returns NULL
# if it is, or the reason it is not.
not_seriable <- function(v, label) {
  if (inherits(v, c("Date", "POSIXt", "difftime", "hms"))) {
    return(paste0(
      "`", label, "` is a date or a time, and reordering time scrambles the ",
      "series it carries."
    ))
  }
  if (is.ordered(v)) {
    return(paste0(
      "`", label, "` is an ordered factor, so its order is part of the data. ",
      "If it really has no meaningful order, convert it with ",
      "`factor(", label, ", ordered = FALSE)` first."
    ))
  }
  if (is.numeric(v)) {
    return(paste0(
      "`", label, "` is numeric, so it is a measurement or a time axis, and ",
      "reordering it would scramble the series it carries. If its values are ",
      "only labels, convert it with `factor()` first."
    ))
  }
  if (is.factor(v) || is.character(v) || is.logical(v)) return(NULL)
  paste0("`", label, "` is neither a factor nor a character column.")
}

seriation_axes <- function(axis, cols, call = rlang::caller_env()) {
  wanted <- switch(axis, auto = c("y", "x"), y = "y", x = "x",
                   both = c("y", "x"))
  reasons <- lapply(wanted, function(ax) not_seriable(cols[[ax]],
                                                      cols$labels[[ax]]))
  names(reasons) <- wanted
  blocked <- !vapply(reasons, is.null, logical(1))
  if (axis == "auto") {
    if (all(blocked)) {
      rlang::abort(c(
        "Neither axis can be reordered.",
        stats::setNames(unlist(reasons), rep("x", length(reasons)))
      ), call = call)
    }
    return(wanted[!blocked])
  }
  if (any(blocked)) {
    rlang::abort(c(
      paste0("Can't reorder `", cols$labels[[wanted[blocked][1]]], "`."),
      x = reasons[[which(blocked)[1]]]
    ), call = call)
  }
  wanted
}

# The values the order is computed from: one column per component of the
# field (two for "both", so each source counts on its own scale).
seriation_field <- function(yin, yang, on) {
  switch(on,
    both = cbind(yin = zscore(yin), yang = zscore(yang)),
    difference = cbind(difference = yin - yang),
    yin = cbind(yin = yin),
    yang = cbind(yang = yang)
  )
}

# The order ggplot2 draws a discrete axis in: a factor's levels, otherwise
# the sorted unique values (which is what factor() gives).
axis_levels <- function(v) {
  if (is.factor(v)) levels(v) else levels(factor(v))
}

# The profile of every level of `axis`: one row per level, one column per
# (level of the other axis, field component), averaged over repeated cells.
axis_profile <- function(axis, other, field) {
  lv <- axis_levels(axis)
  other_lv <- if (is.factor(other) || is.character(other) ||
                  is.logical(other)) {
    axis_levels(other)
  } else {
    sort(unique(other[!is.na(other)]))
  }
  ai <- factor(match(as.character(axis), lv), levels = seq_along(lv))
  oi <- factor(match(as.character(other), as.character(other_lv)),
               levels = seq_along(other_lv))
  ok <- !is.na(ai) & !is.na(oi)
  prof <- NULL
  for (k in seq_len(ncol(field))) {
    v <- field[, k]
    keep <- ok & is.finite(v)
    m <- tapply(v[keep], list(ai[keep], oi[keep]), mean)
    m <- matrix(as.numeric(m), nrow = length(lv))
    prof <- cbind(prof, m)
  }
  rownames(prof) <- lv
  prof
}

# Reorder one axis. Levels with no data at all cannot be placed by their
# data, so they keep their relative order and go last.
seriate_axis <- function(axis, other, field, method) {
  prof <- axis_profile(axis, other, field)
  has_data <- rowSums(!is.na(prof)) > 0
  lv <- rownames(prof)
  used <- prof[has_data, , drop = FALSE]
  n <- nrow(used)
  d <- profile_distances(used)
  before <- neighbour_stress(d, seq_len(n))
  if (n <= 2) {
    return(list(levels = c(rownames(used), lv[!has_data]),
                before = before, after = before))
  }
  ord <- switch(method,
    olo = olo_order(d),
    pca = pca_order(used),
    mean = order(rowMeans(used, na.rm = TRUE), seq_len(n))
  )
  if (method == "olo") {
    # Neighbour stress is all the optimal order is chosen for, and it cannot
    # tell an order from its reverse, so take the orientation nearer the
    # current one. And an order no better than the current one is no reason
    # to move the rows at all (an all-equal field, say, where every order
    # ties).
    if (stats::cor(ord, seq_len(n)) < 0) ord <- rev(ord)
    if (neighbour_stress(d, ord) >= before * (1 - 1e-9)) ord <- seq_len(n)
  }
  list(
    levels = c(rownames(used)[ord], lv[!has_data]),
    before = before,
    after = neighbour_stress(d, ord)
  )
}

# Euclidean distances between profiles, with missing cells handled as
# stats::dist() handles them (the sum over the cells both rows have, scaled
# up to the full number). Two rows with no cell in common are treated as the
# most different pair present rather than left undefined.
profile_distances <- function(prof) {
  d <- as.matrix(stats::dist(prof))
  if (anyNA(d)) {
    fill <- if (all(is.na(d))) 0 else max(d, na.rm = TRUE)
    d[is.na(d)] <- fill
  }
  d
}

# The neighbour stress of an order: the sum of squared distances between
# adjacent rows. With no missing cells this is exactly the sum of squared
# differences between vertically adjacent cells.
neighbour_stress <- function(d, ord) {
  if (length(ord) < 2) return(0)
  sum(d[cbind(ord[-length(ord)], ord[-1])]^2)
}

# Rows ordered by their first principal component, missing cells filled with
# their column mean. The sign of a component is arbitrary, so it is fixed:
# the score runs the same way as the rows' average, and a tie keeps the
# current order.
pca_order <- function(prof) {
  keep <- colSums(!is.na(prof)) > 0
  m <- prof[, keep, drop = FALSE]
  for (j in seq_len(ncol(m))) {
    miss <- is.na(m[, j])
    m[miss, j] <- mean(m[!miss, j])
  }
  centred <- sweep(m, 2, colMeans(m))
  if (all(abs(centred) < 1e-12)) return(seq_len(nrow(m)))
  sv <- svd(centred, nu = 1, nv = 0)
  score <- sv$u[, 1] * sv$d[1]
  direction <- suppressWarnings(stats::cor(score, rowMeans(m)))
  if (!is.finite(direction) || direction == 0) {
    direction <- score[nrow(m)] - score[1]
  }
  if (is.finite(direction) && direction < 0) score <- -score
  order(round(score, 10), seq_len(nrow(m)))
}

# Optimal leaf ordering (Bar-Joseph, Gifford & Jaakkola 2001) of an
# average-linkage tree: of the 2^(n - 1) orders the tree allows (each merge
# can be flipped), the one with the smallest neighbour stress. This is the
# straightforward dynamic programme. For every node v and every pair of
# leaves (i, j) in different children of v, cost[[v]][i, j] is the cheapest
# order of v's leaves running from i to j, built from the children's tables
# with two min-plus products; flipping an order reverses it, so the table is
# symmetric. That is O(n^3) work and O(n^2) memory per node, comfortable for
# the few dozen levels a glyph grid can show.
olo_order <- function(d) {
  n <- nrow(d)
  if (n <= 2) return(seq_len(n))
  w <- d^2
  tree <- stats::hclust(stats::as.dist(d), method = "average")
  merge <- tree$merge
  leaves <- vector("list", n - 1)
  cost <- vector("list", n - 1)
  node_leaves <- function(k) if (k < 0) -k else leaves[[k]]
  node_cost <- function(k) if (k < 0) matrix(0, 1, 1) else cost[[k]]

  for (v in seq_len(n - 1)) {
    a <- merge[v, 1]
    b <- merge[v, 2]
    la <- node_leaves(a)
    lb <- node_leaves(b)
    # best[i, j]: cheapest order starting at leaf i of a, ending at leaf j
    # of b, joined across the seam (k, l) that the min-plus products choose.
    best <- min_plus(min_plus(node_cost(a), w[la, lb, drop = FALSE]),
                     node_cost(b))
    na <- length(la)
    nb <- length(lb)
    tab <- matrix(Inf, na + nb, na + nb)
    tab[seq_len(na), na + seq_len(nb)] <- best
    tab[na + seq_len(nb), seq_len(na)] <- t(best)
    leaves[[v]] <- c(la, lb)
    cost[[v]] <- tab
  }

  root <- n - 1
  ends <- which(cost[[root]] == min(cost[[root]]), arr.ind = TRUE)[1, ]
  # Rebuild the order by walking back down: at each node, find the seam
  # that achieved the stored cost between the two ends.
  walk <- function(k, from, to) {
    if (k < 0) return(-k)
    a <- merge[k, 1]
    b <- merge[k, 2]
    la <- node_leaves(a)
    lb <- node_leaves(b)
    if (from %in% lb) return(rev(walk(k, to, from)))
    ca <- node_cost(a)
    cb <- node_cost(b)
    seam <- outer(ca[match(from, la), ], cb[, match(to, lb)], "+") +
      w[la, lb, drop = FALSE]
    kl <- which(seam == min(seam), arr.ind = TRUE)[1, ]
    c(walk(a, from, la[kl[1]]), walk(b, lb[kl[2]], to))
  }
  walk(root, leaves[[root]][ends[1]], leaves[[root]][ends[2]])
}

# (A min-plus B)[i, j] = min over k of A[i, k] + B[k, j].
min_plus <- function(a, b) {
  out <- outer(a[, 1], b[1, ], "+")
  if (ncol(a) > 1) {
    for (k in 2:ncol(a)) out <- pmin(out, outer(a[, k], b[k, ], "+"))
  }
  out
}

seriation_message <- function(report, cols,
                              moved = rep(TRUE, nrow(report))) {
  method_text <- c(olo = "optimal leaf ordering",
                   pca = "first principal component",
                   mean = "average value")
  on_text <- c(both = "both sources", difference = "the difference",
               yin = paste0("`", cols$labels$yin, "`"),
               yang = paste0("`", cols$labels$yang, "`"))
  lines <- vapply(seq_len(nrow(report)), function(i) {
    r <- report[i, ]
    if (!moved[i]) {
      return(paste0(
        "Kept the order of `", r$column, "`: ",
        if (r$method == "olo") {
          paste0("no order by optimal leaf ordering on ", on_text[[r$on]],
                 " lowers its neighbour stress (", format_number(r$before),
                 ").")
        } else {
          paste0("it already follows the ", method_text[[r$method]], " on ",
                 on_text[[r$on]], ".")
        }
      ))
    }
    change <- if (r$before <= 0) {
      "no change"
    } else {
      pct <- round(100 * (r$after - r$before) / r$before)
      if (pct == 0) "no change" else if (pct < 0) {
        paste0(-pct, "% lower")
      } else {
        paste0(pct, "% higher")
      }
    }
    paste0(
      "Reordered `", r$column, "` by ", method_text[[r$method]], " on ",
      on_text[[r$on]], ": neighbour stress ", format_number(r$before),
      " -> ", format_number(r$after), " (", change, ")."
    )
  }, character(1))
  paste(lines, collapse = "\n")
}

# Three significant digits in fixed notation, for messages and descriptions.
format_number <- function(v) {
  out <- trimws(formatC(signif(as.double(v), 3), format = "fg", digits = 3,
                        big.mark = ","))
  out[is.na(v)] <- "NA"
  out
}
