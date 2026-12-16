#' Describe a taichi grid in words
#'
#' A taichi grid is entirely visual, and an unfamiliar mark at that, so it
#' needs words more than most charts: as alt text for a reader who cannot see
#' it, and as a caption for one who has never seen one before.
#' `taichi_describe()` writes them from the plot itself, so the description
#' cannot drift from the figure when the data or the columns change.
#'
#' The text is built on Lundgard & Satyanarayan's (2022) four levels of
#' semantic content, and stops at the third on purpose:
#' \describe{
#'   \item{Level 1, construction}{What the chart is: the grid, its axes and
#'     panels, which source each fish shows and how, the range of each source,
#'     and what any extra channel (the eyes, the tilt) encodes.}
#'   \item{Level 2, statistics}{Which source is higher in how many cells, how
#'     strongly the two are correlated, where the gap is widest on average and
#'     in a single cell, and how many values are missing.}
#'   \item{Level 3, patterns}{Along an ordered axis (time, usually): whether
#'     each source rises or falls, and where one source overtakes the other.}
#' }
#' Level 4, domain insight ("so the campaign worked"), is deliberately not
#' offered: in Lundgard & Satyanarayan's study blind readers wanted the
#' numbers and the patterns, not to be told what to conclude. Every
#' statement the function makes is arithmetic on the plotted data.
#'
#' @section Thresholds:
#' Words like "strongly" and "tends to rise" are tied to fixed cut-offs so
#' that the same data always gets the same words. A correlation is described
#' as weak from 0.1, moderate from 0.3 and strong from 0.5 in absolute value,
#' and below 0.1 as no clear relationship. A source "tends to rise" (or fall)
#' along an ordered axis when its Spearman correlation with that axis is at
#' least 0.4 in absolute value. With a categorical axis it is judged row by
#' row (in each panel): the median of the rows' correlations has to reach
#' 0.4, and the count given is how many rows lean the same way. A series
#' "overtakes" when the source that
#' leads in the first third of the axis is not the one leading in the last
#' third; the point given is where the final leader takes over for good.
#'
#' @section Using it:
#' The result is plain text with no markup, so it works as alt text, as a
#' caption, in a screen reader and in an `aria-label`. In R Markdown or
#' Quarto, give the chunk that draws `p` the option
#' `fig.alt = taichi_alt(p)`. With ggplot2 4.0.0 or later the plot can
#' carry it itself, computed from the finished plot, which is what Shiny's
#' `renderPlot()` reads:
#'
#' \preformatted{  p + labs(alt = taichi_alt)}
#'
#' and for readers who have not met the mark before, level 1 makes a
#' caption:
#'
#' \preformatted{  p + labs(caption = taichi_describe(p, level = 1,
#'                                     width = 90))}
#'
#' The wording may be refined in later versions, so do not parse it; use
#' [taichi_summary()] for the numbers.
#'
#' @param plot A ggplot holding a taichi layer, from [geom_taichi()] or from
#'   [geom_yin_fish()] / [geom_yang_fish()]. The first taichi layer is the one
#'   described.
#' @param level Which levels of description to include: any of `1`, `2` and
#'   `3`. Defaults to all three.
#' @param width If a number, the text is wrapped to lines of at most this
#'   many characters, which is what a caption or subtitle needs (ggplot2 does
#'   not wrap them). `NULL` (the default) returns a single line.
#'
#' @return `taichi_describe()` returns the description, a character string
#'   of class `taichi_description` that prints wrapped. `taichi_alt()`
#'   returns levels 1 and 2 as a plain character string.
#' @references
#' Lundgard A, Satyanarayan A (2022). Accessible visualization via natural
#' language descriptions: a four-level model of semantic content. *IEEE
#' Transactions on Visualization and Computer Graphics* 28(1), 1073-1083.
#' \doi{10.1109/TVCG.2021.3114770}
#' @seealso [taichi_check()] for what the plot cannot show, and
#'   [taichi_summary()] for the numbers behind the words.
#' @export
#' @examples
#' library(ggplot2)
#'
#' p <- ggplot(cafes_tg, aes(week, neighbourhood)) +
#'   geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE,
#'               explicit = "difference")
#'
#' taichi_describe(p)
#'
#' # the alt text, levels 1 and 2
#' taichi_alt(p)
#'
#' # what the mark is, as a caption for readers who have not met it
#' p + labs(caption = taichi_describe(p, level = 1, width = 90))
taichi_describe <- function(plot, level = 1:3, width = NULL) {
  if (!is.numeric(level) || length(level) == 0 || anyNA(level) ||
      !all(level %in% 1:3)) {
    rlang::abort("`level` must be one or more of 1, 2 and 3.")
  }
  if (!is.null(width) && (!is.numeric(width) || length(width) != 1 ||
                          !is.finite(width) || width < 20)) {
    rlang::abort("`width` must be a single number of 20 or more, or NULL.")
  }
  info <- taichi_plot_info(plot)
  parts <- character()
  if (1 %in% level) parts <- c(parts, describe_construction(info))
  if (2 %in% level) parts <- c(parts, describe_statistics(info))
  if (3 %in% level) parts <- c(parts, describe_patterns(info))
  text <- paste(parts[nzchar(parts)], collapse = " ")
  if (!is.null(width)) {
    text <- paste(strwrap(text, width = width), collapse = "\n")
  }
  structure(text, class = c("taichi_description", "character"))
}

#' @rdname taichi_describe
#' @export
taichi_alt <- function(plot) {
  as.character(unclass(taichi_describe(plot, level = 1:2)))
}

#' @export
print.taichi_description <- function(x, ...) {
  text <- unclass(x)
  if (!grepl("\n", text, fixed = TRUE)) {
    text <- strwrap(text, width = max(40, getOption("width", 80) - 2))
  }
  cat(text, sep = "\n")
  invisible(x)
}


# ---------------------------------------------------------------------------
# Level 1: construction
# ---------------------------------------------------------------------------

describe_construction <- function(info) {
  lab <- info$labels
  n <- info$n
  out <- character()

  axis_text <- function(v, label, where) {
    if (is.null(v)) return(NULL)
    present <- v[!is.na(v)]
    if (length(present) == 0) return(NULL)
    if (is_discrete_values(present) && !is.ordered(present)) {
      k <- length(unique(present))
      return(paste0(label, ", with ", k,
                    if (k == 1) " category, " else " categories, ", where))
    }
    if (is.factor(present)) {
      lv <- levels(droplevels(present))
      return(paste0(label, " from ", lv[1], " to ", lv[length(lv)], " ",
                    where))
    }
    rng <- range(present)
    if (rng[1] == rng[2]) return(NULL)
    paste0(label, " from ", format_position(rng[1]), " to ",
           format_position(rng[2]), " ", where)
  }
  axes <- c(axis_text(info$x, lab$x, "runs along the x axis"),
            axis_text(info$y, lab$y, "along the y axis"))
  first <- if (n == 1) {
    "A single taichi (yin-yang) glyph"
  } else {
    paste0("A grid of ", n, " taichi (yin-yang) glyphs")
  }
  if (length(axes) > 0) {
    first <- paste0(first, ": ", paste(axes, collapse = " and "))
  }
  if (!is.null(info$facet)) {
    k <- nlevels(info$panel)
    first <- paste0(first, ", in ", k, " panels, one per ",
                    paste(names(info$facet), collapse = " and "))
  }
  out <- c(out, paste0(first, "."))

  # Which source each fish shows, and how.
  fish_text <- function(fish) {
    vals <- info[[fish]]
    where <- if (fish == "yin") {
      "the yin fish (the left half, its head in the upper bulb)"
    } else {
      "the yang fish (the right half, its head in the lower bulb)"
    }
    if (is.null(vals)) return(paste0(where, " is drawn"))
    if (is_discrete_values(vals)) {
      lv <- if (is.factor(vals)) levels(droplevels(vals)) else
        sort(unique(as.character(vals[!is.na(vals)])))
      shown <- if (length(lv) <= 5) {
        paste0(": ", paste(lv, collapse = ", "))
      } else {
        ""
      }
      return(paste0(where, " shows the category of ", lab[[fish]], " (",
                    length(lv), " categories", shown, ")"))
    }
    paste0(where, " shows ", lab[[fish]])
  }
  fishes <- c(if (info$has_yin) "yin", if (info$has_yang) "yang")
  enc <- paste0(if (n == 1) "In it " else "In each glyph ",
                paste(vapply(fishes, fish_text, character(1)),
                      collapse = " and "))
  dirs <- vapply(fishes, function(f) fish_direction(info, f), integer(1))
  if (length(dirs) > 0 && all(!is.na(dirs)) && length(unique(dirs)) == 1) {
    enc <- paste0(enc, "; a ", if (dirs[1] > 0) "darker" else "lighter",
                  " fill means a higher value")
  }
  out <- c(out, paste0(enc, "."))

  # The ranges, on one scale or two.
  numeric_fish <- fishes[vapply(fishes, function(f) is.numeric(info[[f]]),
                                logical(1))]
  if (length(numeric_fish) > 0) {
    rng <- lapply(numeric_fish, function(f) {
      v <- info[[f]][is.finite(info[[f]])]
      if (length(v) == 0) NULL else range(v)
    })
    names(rng) <- numeric_fish
    rng <- rng[!vapply(rng, is.null, logical(1))]
    shared <- isTRUE(info$meta$shared_legend)
    if (shared && length(rng) == 2) {
      all_rng <- range(unlist(rng))
      out <- c(out, paste0(
        "Both share one colour scale, from ", format_number(all_rng[1]),
        " to ", format_number(all_rng[2]), "."
      ))
    } else if (length(rng) > 0) {
      single <- vapply(rng, function(r) r[1] == r[2], logical(1))
      bits <- vapply(names(rng), function(f) {
        r <- rng[[f]]
        if (r[1] == r[2]) {
          paste0(format_number(r[1]), " for ", lab[[f]])
        } else {
          paste0("from ", format_number(r[1]), " to ", format_number(r[2]),
                 " for ", lab[[f]])
        }
      }, character(1))
      opener <- if (all(single)) {
        if (length(bits) == 1) "The value is " else "The values are "
      } else {
        "Values run "
      }
      out <- c(out, paste0(opener, paste(bits, collapse = " and "), "."))
    }
  }

  out <- c(out, describe_channels(info))
  out
}

# The channels beyond the two fills: the explicit statistic, a mapped
# rotation and mapped eye sizes.
describe_channels <- function(info) {
  meta <- info$meta
  lab <- info$labels
  out <- character()
  method <- meta$explicit %||% "none"
  if (!identical(method, "none") && !is.null(meta$explicit_channel)) {
    gap <- switch(method,
      difference = paste0("the gap ", lab$yin, " - ", lab$yang),
      ratio = paste0("the ratio ", lab$yin, " / ", lab$yang),
      log_ratio = paste0("the log2 ratio of ", lab$yin, " to ", lab$yang),
      z = paste0("the gap between ", lab$yin, " and ", lab$yang,
                 " in standard deviations")
    )
    biggest <- NULL
    if (is.numeric(info$yin) && is.numeric(info$yang)) {
      stat <- suppressWarnings(
        taichi_explicit_stat(info$yin, info$yang, method, warn = FALSE)
      )
      stat <- stat[is.finite(stat)]
      if (length(stat) > 0) {
        far <- stat[which.max(abs(stat - explicit_agreement(method)))]
        biggest <- if (method == "ratio") {
          paste0("the ratio furthest from 1 (", format_number(far), ")")
        } else {
          paste0("the widest gap (", format_number(abs(far)), ")")
        }
      }
    }
    out <- c(out, switch(meta$explicit_channel,
      eye_size = paste0(
        "Eye size shows ", gap, ": no eye means the two agree",
        if (!is.null(biggest)) {
          paste0(", and the largest eyes mark ", biggest)
        }, "."
      ),
      angle = paste0(
        "Each glyph tilts by ", gap, ": upright means the two agree, a lean ",
        "to the left means ", lab$yin, " is higher and a lean to the right ",
        "that ", lab$yang, " is."
      ),
      border = paste0(
        "Outline width shows ", gap, ": the thicker the outline, the ",
        "further apart the two are."
      ),
      radius = paste0(
        "Glyph size shows ", gap, ": the smaller the glyph, the closer the ",
        "two agree."
      )
    ))
  }
  if (!is.null(meta$angle)) {
    out <- c(out, if (is_constant_quo(meta$angle)) {
      paste0("Every glyph is turned ", rlang::as_label(meta$angle),
             " degrees counter-clockwise.")
    } else {
      paste0("Each glyph is turned counter-clockwise by ",
             rlang::as_label(meta$angle), " degrees.")
    })
  }
  if (isTRUE(info$eyes)) {
    eye_bits <- c(
      if (!is.null(meta$yin_eye_size)) {
        paste0("the yin eye's size shows ", rlang::as_label(meta$yin_eye_size))
      },
      if (!is.null(meta$yang_eye_size)) {
        paste0("the yang eye's size shows ",
               rlang::as_label(meta$yang_eye_size))
      }
    )
    if (length(eye_bits) > 0) {
      bits <- paste(eye_bits, collapse = " and ")
      out <- c(out, paste0(toupper(substring(bits, 1, 1)), substring(bits, 2),
                           "."))
    }
  }
  out
}


# ---------------------------------------------------------------------------
# Level 2: statistics
# ---------------------------------------------------------------------------

describe_statistics <- function(info) {
  lab <- info$labels
  yin <- info$yin
  yang <- info$yang
  out <- character()
  if (is.null(yin) || is.null(yang)) return(out)

  if (is.numeric(yin) && is.numeric(yang)) {
    d <- yin - yang
    ok <- is.finite(d)
    n_ok <- sum(ok)
    if (n_ok > 0) {
      k_yin <- sum(d[ok] > 0)
      k_yang <- sum(d[ok] < 0)
      ties <- sum(d[ok] == 0)
      lead <- if (n_ok == 1) {
        i <- which(ok)
        if (d[i] == 0) {
          paste0("The two are equal (", format_number(yin[i]), ")")
        } else {
          hi <- if (d[i] > 0) "yin" else "yang"
          lo <- if (d[i] > 0) "yang" else "yin"
          paste0("Here ", lab[[hi]], " is the higher, ",
                 format_number(info[[hi]][i]), " against ",
                 format_number(info[[lo]][i]))
        }
      } else if (k_yin + k_yang == 0) {
        paste0("The two are equal in ", if (n_ok == 2) "both" else
               paste("all", n_ok), " cells")
      } else {
        hi <- if (k_yang >= k_yin) "yang" else "yin"
        lo <- if (hi == "yang") "yin" else "yang"
        k_hi <- max(k_yin, k_yang)
        k_lo <- min(k_yin, k_yang)
        if (k_hi == n_ok) {
          paste0("In ", if (n_ok == 2) "both" else paste("all", n_ok),
                 " cells ", lab[[hi]], " is higher")
        } else {
          paste0("In ", k_hi, " of ", n_ok, " cells ", lab[[hi]],
                 " is higher, and in ", if (k_lo == 0) "none" else k_lo,
                 " ", lab[[lo]])
        }
      }
      if (ties > 0 && n_ok > 1 && k_yin + k_yang > 0) {
        lead <- paste0(lead, "; ", ties, if (ties == 1) " is a tie" else
                       " are ties")
      }
      out <- c(out, paste0(lead, "."))
    }

    r <- if (n_ok >= 3) {
      suppressWarnings(stats::cor(yin[ok], yang[ok]))
    } else {
      NA_real_
    }
    if (is.finite(r)) {
      out <- c(out, paste0("Across cells the two are ", correlation_words(r),
                           " (r = ", formatC(r, format = "f", digits = 2),
                           ")."))
    }

    out <- c(out, describe_row_gaps(info, d))

    if (n_ok > 1 && any(d[ok] != 0)) {
      i <- which(ok)[which.max(abs(d[ok]))]
      out <- c(out, paste0(
        "The widest single gap is at ", cell_name(info, i), " (", lab$yin,
        " ", format_number(yin[i]), ", ", lab$yang, " ",
        format_number(yang[i]), ")."
      ))
    }
  } else if (is_discrete_values(yin) && is_discrete_values(yang)) {
    shared <- intersect(as.character(unique(yin)), as.character(unique(yang)))
    ok <- !is.na(yin) & !is.na(yang)
    if (length(shared) > 0 && any(ok)) {
      same <- sum(as.character(yin[ok]) == as.character(yang[ok]))
      out <- c(out, paste0("The two fish show the same category in ", same,
                           " of ", sum(ok), " cells."))
    } else {
      out <- c(out, paste0(
        "The most common category is ", most_common(yin), " for ", lab$yin,
        " and ", most_common(yang), " for ", lab$yang, "."
      ))
    }
  }

  out <- c(out, describe_missing(info))
  out
}

correlation_words <- function(r) {
  a <- abs(r)
  if (a < 0.1) return("essentially uncorrelated")
  strength <- if (a < 0.3) "weakly" else if (a < 0.5) "moderately" else
    "strongly"
  paste(strength, if (r > 0) "positively" else "negatively", "correlated")
}

most_common <- function(v) {
  tab <- sort(table(as.character(v[!is.na(v)])), decreasing = TRUE)
  if (length(tab) == 0) return("none")
  paste0(names(tab)[1], " (", tab[[1]], " cells)")
}

# A cell named by its panel and its two positions, for a sentence.
cell_name <- function(info, i) {
  bits <- character()
  if (!is.null(info$facet)) {
    bits <- c(bits, vapply(names(info$facet), function(nm) {
      paste(nm, as.character(info$facet[[nm]][i]))
    }, character(1)))
  }
  first <- if (!is.null(info$y) && is_discrete_values(info$y)) "y" else "x"
  for (ax in unique(c(first, "x", "y"))) {
    v <- info[[ax]]
    if (!is.null(v)) {
      bits <- c(bits, paste(info$labels[[ax]], format_position(v[i])))
    }
  }
  paste(bits, collapse = ", ")
}

# The categorical axis the grid's rows (or columns) are, if there is one.
category_axis <- function(info) {
  for (ax in c("y", "x")) {
    v <- info[[ax]]
    if (!is.null(v) && is_discrete_values(v) && !is.ordered(v)) return(ax)
  }
  NULL
}

# Where each source leads by most on average, over the levels of the
# categorical axis: a steadier statement than the single widest cell.
describe_row_gaps <- function(info, d) {
  ax <- category_axis(info)
  if (is.null(ax)) return(character())
  rows <- as.character(info[[ax]])
  ok <- is.finite(d) & !is.na(rows)
  if (length(unique(rows[ok])) < 3) return(character())
  avg <- tapply(d[ok], rows[ok], mean)
  lab <- info$labels
  what <- lab[[ax]]
  if (all(avg == 0)) {
    return(paste0("On average the two are level in every ", what, "."))
  }
  if (!any(avg > 0) || !any(avg < 0)) {
    # One source leads somewhere and the other nowhere, with a tie or more
    # in between: only the leading side can be described.
    side <- if (any(avg > 0)) 1 else -1
    leader <- if (side > 0) lab$yin else lab$yang
    big <- names(avg)[which.max(side * avg)]
    if (any(avg == 0)) {
      return(paste0("On average ", leader, " leads by most in ", big,
                    " (by ", format_number(abs(avg[[big]])), ") and nowhere ",
                    "trails."))
    }
  }
  if (all(avg > 0) || all(avg < 0)) {
    leader <- if (avg[1] > 0) lab$yin else lab$yang
    big <- names(avg)[which.max(abs(avg))]
    small <- names(avg)[which.min(abs(avg))]
    return(paste0(
      "On average ", leader, " leads in every ", what, ", by most in ", big,
      " (", format_number(abs(avg[[big]])), ") and by least in ", small,
      " (", format_number(abs(avg[[small]])), ")."
    ))
  }
  top <- names(avg)[which.max(avg)]
  bottom <- names(avg)[which.min(avg)]
  paste0(
    "On average ", lab$yin, " leads by most in ", top, " (by ",
    format_number(avg[[top]]), ") and ", lab$yang, " by most in ", bottom,
    " (by ", format_number(-avg[[bottom]]), ")."
  )
}

describe_missing <- function(info) {
  yin <- info$yin
  yang <- info$yang
  lab <- info$labels
  miss_yin <- sum(is.na(yin))
  miss_yang <- sum(is.na(yang))
  if (miss_yin + miss_yang == 0) return(character())
  # The sentence opens with a word of its own, since a column name such as
  # "matcha" cannot be capitalised without misquoting it.
  bits <- c(
    if (miss_yin > 0) paste0(lab$yin, " in ", miss_yin,
                             if (miss_yin == 1) " cell" else " cells"),
    if (miss_yang > 0) paste0(lab$yang, " in ", miss_yang,
                              if (miss_yang == 1) " cell" else " cells")
  )
  how <- switch(info$na_style,
    omit = "; their fish are left out",
    hollow = "; their fish are drawn as outlines",
    "; their fish are drawn in a neutral colour"
  )
  paste0("Values are missing for ", paste(bits, collapse = " and "), how,
         ".")
}


# ---------------------------------------------------------------------------
# Level 3: patterns along an ordered axis
# ---------------------------------------------------------------------------

describe_patterns <- function(info) {
  yin <- info$yin
  yang <- info$yang
  if (!is.numeric(yin) || !is.numeric(yang)) return(character())
  ax <- NULL
  for (a in c("x", "y")) {
    v <- info[[a]]
    if (!is.null(v) && is_ordered_axis(v) && length(unique(v)) >= 5) {
      ax <- a
      break
    }
  }
  if (is.null(ax)) return(character())
  c(describe_trends(info, ax), describe_crossovers(info, ax))
}

# Does each source rise or fall along the ordered axis? Judged within each
# series (row of the grid, in each panel) when there are rows, because rows
# sitting at different levels would otherwise swamp a trend they all share;
# judged over the whole grid when there are none.
describe_trends <- function(info, ax) {
  lab <- info$labels
  pos <- as.numeric(info[[ax]])
  other <- if (ax == "x") "y" else "x"
  rows <- info[[other]]
  series <- if (!is.null(rows) && is_discrete_values(rows)) {
    series_labels(info, rows)
  } else {
    rep("all", length(pos))
  }
  rho_of <- function(v, idx) {
    ok <- idx[is.finite(v[idx]) & is.finite(pos[idx])]
    if (length(unique(pos[ok])) < 5) return(NA_real_)
    # A series that never changes has no trend, rather than an undefined one.
    if (length(unique(v[ok])) < 2) return(0)
    rho <- suppressWarnings(stats::cor(pos[ok], v[ok], method = "spearman"))
    if (is.finite(rho)) rho else NA_real_
  }
  groups <- split(seq_along(pos), series)
  # The direction comes from the median of the rows' rank correlations, so
  # a trend every row shares is found even where noise keeps most rows from
  # being clear-cut; the count says how many rows lean that way at all.
  summarise_source <- function(v) {
    rho <- vapply(groups, function(idx) rho_of(v, idx), numeric(1))
    rho <- rho[!is.na(rho)]
    if (length(rho) == 0) return(NULL)
    mid <- stats::median(rho)
    dir <- if (mid >= 0.4) 1L else if (mid <= -0.4) -1L else 0L
    list(dir = dir, k = sum(sign(rho) == dir), n = length(rho))
  }
  t_yin <- summarise_source(info$yin)
  t_yang <- summarise_source(info$yang)
  if (is.null(t_yin) || is.null(t_yang)) return(character())
  pooled <- length(groups) == 1
  noun <- series_noun(info, other)
  word <- function(t) if (t$dir > 0) "rise" else "fall"
  count <- function(t, noun_too = TRUE) {
    if (pooled) return("")
    paste0(" (in ", t$k, " of ", t$n,
           if (noun_too) paste0(" ", if (t$n == 1) noun$one else noun$many),
           ")")
  }
  along <- paste0("Along ", lab[[ax]], ", ")
  if (t_yin$dir != 0 && t_yang$dir != 0) {
    if (t_yin$dir == t_yang$dir) {
      if (pooled) {
        return(paste0(along, "both sources tend to ", word(t_yin), "."))
      }
      return(paste0(along, "both sources tend to ", word(t_yin), ": ",
                    lab$yin, " in ", t_yin$k, " of ", t_yin$n, " ",
                    if (t_yin$n == 1) noun$one else noun$many, " and ",
                    lab$yang, " in ", t_yang$k, " of ", t_yang$n, "."))
    }
    return(paste0(along, lab$yin, " tends to ", word(t_yin), count(t_yin),
                  " and ", lab$yang, " to ", word(t_yang),
                  count(t_yang, noun_too = FALSE), "."))
  }
  if (t_yin$dir != 0) {
    return(paste0(along, lab$yin, " tends to ", word(t_yin), count(t_yin),
                  " while ", lab$yang, " shows no consistent trend."))
  }
  if (t_yang$dir != 0) {
    return(paste0(along, lab$yang, " tends to ", word(t_yang), count(t_yang),
                  " while ", lab$yin, " shows no consistent trend."))
  }
  paste0("Neither source shows a consistent trend along ", lab[[ax]], ".")
}

# For every series (a level of the categorical axis, within each panel), does
# the source that leads early stop leading late, and where does the final
# leader take over for good?
describe_crossovers <- function(info, ax) {
  other <- if (ax == "x") "y" else "x"
  rows <- info[[other]]
  if (is.null(rows) || !is_discrete_values(rows)) return(character())
  lab <- info$labels
  series <- series_labels(info, rows)
  pos <- info[[ax]]
  d <- info$yin - info$yang
  ok <- is.finite(d) & d != 0 & !is.na(series) & !is.na(pos)
  found <- list()
  n_series <- 0
  for (s in unique(series[ok])) {
    idx <- which(ok & series == s)
    idx <- idx[order(as.numeric(pos[idx]))]
    signs <- sign(d[idx])
    m <- length(signs)
    if (m < 4) next
    n_series <- n_series + 1
    third <- max(1, floor(m / 3))
    early <- sign(sum(signs[seq_len(third)]))
    late <- sign(sum(signs[(m - third + 1):m]))
    if (early == 0 || late == 0 || early == late) next
    flips <- which(signs[-1] != signs[-m])
    start <- idx[max(flips) + 1]
    found[[length(found) + 1]] <- list(series = s, to = late,
                                       at = pos[start],
                                       order = as.numeric(pos[start]))
  }
  if (n_series == 0) return(character())
  what <- series_noun(info, other)
  if (length(found) == 0) {
    return(paste0("In no ", what$one, " does the leading source change for ",
                  "good along ", lab[[ax]], "."))
  }
  sentence <- function(dir) {
    hits <- Filter(function(f) f$to == dir, found)
    if (length(hits) == 0) return(NULL)
    winner <- if (dir > 0) lab$yin else lab$yang
    loser <- if (dir > 0) lab$yang else lab$yin
    when <- vapply(hits, function(h) h$order, numeric(1))
    first <- hits[[which.min(when)]]
    last <- hits[[which.max(when)]]
    where <- function(h) paste0(h$series, " (", lab[[ax]], " ",
                                format_position(h$at), ")")
    span <- if (length(hits) == 1) {
      paste0(": ", where(first))
    } else {
      paste0(", earliest in ", where(first), " and latest in ", where(last))
    }
    paste0("in ", length(hits), " of ", n_series, " ",
           if (n_series == 1) what$one else what$many, " ", winner,
           " overtakes ", loser, span)
  }
  bits <- c(sentence(1), sentence(-1))
  text <- paste(bits, collapse = "; ")
  paste0(toupper(substring(text, 1, 1)), substring(text, 2), ".")
}

# A series is one level of the categorical axis, within one panel; in a
# faceted plot it is named after both ("Masks in Texas").
series_labels <- function(info, rows) {
  if (is.null(info$facet)) return(as.character(rows))
  panel <- do.call(paste, c(lapply(info$facet, as.character), sep = ", "))
  paste0(as.character(rows), " in ", panel)
}

series_noun <- function(info, axis) {
  label <- info$labels[[axis]]
  if (!is.null(info$facet)) {
    s <- paste(label, "series")
    return(list(one = s, many = s))
  }
  list(one = label, many = plural(label))
}

# English plural of a column name, good enough for the common cases
# (category, neighbourhood, state, week, box).
plural <- function(word) {
  if (grepl("[^aeiou]y$", word)) return(sub("y$", "ies", word))
  if (grepl("(s|x|z|ch|sh)$", word)) return(paste0(word, "es"))
  paste0(word, "s")
}
