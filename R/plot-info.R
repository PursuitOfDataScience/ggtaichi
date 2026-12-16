# Reading a finished plot -----------------------------------------------------
#
# taichi_describe() and taichi_check() work on the plot the user actually
# drew, not on a restatement of it, so that what they say cannot drift from
# the figure. This file turns a ggplot holding taichi layers into one
# table of cells (the two values, the position and the panel of every glyph)
# plus the facts about the encoding that the layers record. The table is the
# same model taichi_summary() returns; the glyph, the description and the
# check are three readings of it.

# Everything about a plot's first taichi pair that the readers need.
taichi_plot_info <- function(plot, call = rlang::caller_env()) {
  if (!inherits(plot, "ggplot")) {
    rlang::abort(paste0(
      "`plot` must be a ggplot with a taichi layer, such as ",
      "`ggplot(data, aes(x, y)) + geom_taichi(yin = a, yang = b)`; not ",
      class(plot)[1], "."
    ), call = call)
  }
  layers <- plot$layers
  is_yang <- vapply(layers, function(l) inherits(l$geom, "GeomYangFish"),
                    logical(1))
  is_yin <- vapply(layers, function(l) inherits(l$geom, "GeomYinFish"),
                   logical(1)) & !is_yang
  if (!any(is_yin | is_yang)) {
    rlang::abort(paste0(
      "`plot` has no taichi layer to read; add one with `geom_taichi()` ",
      "(or `geom_yin_fish()` / `geom_yang_fish()`)."
    ), call = call)
  }
  yin_layer <- if (any(is_yin)) layers[[which(is_yin)[1]]] else NULL
  yang_layer <- if (any(is_yang)) layers[[which(is_yang)[1]]] else NULL
  ref <- yin_layer %||% yang_layer
  meta <- ref$ggtaichi

  data <- layer_frame(ref, plot)
  if (is.null(data)) {
    rlang::abort("`plot` has no data for its taichi layers to read.",
                 call = call)
  }
  n <- nrow(data)

  layer_aes <- function(layer, aes) {
    if (is.null(layer)) return(NULL)
    m <- layer$mapping[[aes]]
    if (is.null(m) && !isFALSE(layer$inherit.aes)) m <- plot$mapping[[aes]]
    m
  }
  source_quo <- function(layer, fish) {
    if (is.null(layer)) return(NULL)
    if (!is.null(layer$ggtaichi)) return(layer$ggtaichi[[fish]])
    m <- layer$mapping
    nm <- names(m)[names(m) == "fill" | grepl("^fill_", names(m))]
    if (length(nm) > 0) return(m[[nm[1]]])
    if (!isFALSE(layer$inherit.aes)) plot$mapping$fill else NULL
  }
  evaluate <- function(quo) {
    if (is.null(quo)) return(NULL)
    vals <- tryCatch(rlang::eval_tidy(quo, data), error = function(e) NULL)
    if (is.null(vals)) return(NULL)
    if (length(vals) == 1 && n != 1) vals <- rep(vals, n)
    if (length(vals) != n) return(NULL)
    vals
  }
  label_of <- function(quo, fallback) {
    if (is.null(quo)) fallback else rlang::as_label(quo)
  }

  x_quo <- layer_aes(ref, "x")
  y_quo <- layer_aes(ref, "y")
  yin_quo <- source_quo(yin_layer, "yin")
  yang_quo <- source_quo(yang_layer, "yang")

  facet <- facet_values(plot, data)
  panel <- if (is.null(facet)) {
    factor(rep(1L, n))
  } else {
    interaction(facet, drop = TRUE, lex.order = TRUE)
  }

  # Two names for every column: `columns` is the expression as written in
  # the plot, for the code a fix suggests; `labels` is what the reader sees,
  # the legend title when one was given (yin_name = "Matcha sales").
  columns <- list(
    x = label_of(x_quo, "x"),
    y = label_of(y_quo, "y"),
    yin = label_of(yin_quo, "yin"),
    yang = label_of(yang_quo, "yang")
  )

  list(
    plot = plot,
    meta = meta,
    n = n,
    x = evaluate(x_quo),
    y = evaluate(y_quo),
    yin = evaluate(yin_quo),
    yang = evaluate(yang_quo),
    has_yin = !is.null(yin_layer),
    has_yang = !is.null(yang_layer),
    labels = list(
      x = columns$x,
      y = columns$y,
      yin = display_label(meta$yin_label, columns$yin),
      yang = display_label(meta$yang_label, columns$yang)
    ),
    columns = columns,
    facet = facet,
    panel = panel,
    na_style = meta$na_style %||%
      (yin_layer %||% yang_layer)$geom_params$na_style %||% "na_value",
    eyes = isTRUE(meta$eyes %||% ref$geom_params$eyes),
    layers = list(yin = yin_layer, yang = yang_layer)
  )
}

# A legend title as one line of plain text for a sentence. A plotmath title
# (yin_name = bquote(mu * g)) is deparsed, since paste() would split a call
# into its parts, and an empty one falls back to the column's name.
display_label <- function(label, fallback) {
  if (is.null(label)) return(fallback)
  text <- gsub("\\s+", " ", trimws(label_text(label)))
  if (length(text) != 1 || is.na(text) || !nzchar(text)) fallback else text
}

# The data a layer draws: its own, a function of the plot's, or the plot's.
layer_frame <- function(layer, plot) {
  d <- layer$data
  if (is.function(d)) d <- tryCatch(d(plot$data), error = function(e) NULL)
  if (is.data.frame(d)) return(d)
  if (is.data.frame(plot$data)) plot$data else NULL
}

# One column per faceting variable, or NULL for an unfaceted plot.
facet_values <- function(plot, data) {
  params <- plot$facet$params
  quos <- c(params$facets, params$rows, params$cols)
  if (length(quos) == 0) return(NULL)
  vals <- lapply(quos, function(q) {
    v <- tryCatch(rlang::eval_tidy(q, data), error = function(e) NULL)
    if (length(v) == nrow(data)) v else NULL
  })
  vals <- vals[!vapply(vals, is.null, logical(1))]
  if (length(vals) == 0) return(NULL)
  as.data.frame(vals, stringsAsFactors = FALSE, optional = TRUE)
}

# Is a source shown as a continuous ramp (numeric) or as categories?
is_discrete_values <- function(v) {
  is.factor(v) || is.character(v) || is.logical(v)
}

# An axis that runs in an order of its own (numbers, dates, times, an
# ordered factor), along which a trend means something.
is_ordered_axis <- function(v) {
  is.numeric(v) || inherits(v, c("Date", "POSIXt", "difftime", "hms")) ||
    is.ordered(v)
}

# A position as text: dates as dates, numbers to three digits.
format_position <- function(v) {
  if (inherits(v, c("Date", "POSIXt"))) return(format(v))
  if (is.numeric(v)) return(format_number(v))
  as.character(v)
}

# How many grid positions an axis spans: its levels for a discrete axis, and
# for a numeric or date axis the number of steps of its resolution, which
# counts the empty positions between data too (they take up room).
axis_positions <- function(v) {
  v <- v[!is.na(v)]
  if (length(v) == 0) return(0)
  if (is_discrete_values(v)) return(length(unique(v)))
  u <- sort(unique(as.numeric(v)))
  if (length(u) < 2) return(1)
  res <- min(diff(u))
  if (!is.finite(res) || res <= 0) return(length(u))
  round((u[length(u)] - u[1]) / res) + 1
}

# Luminance (CIE L*) of the two ends of a fish's ramp, to say whether darker
# means more. NULL when the plot's own scale cannot be read.
fish_ramp <- function(info, fish, n = 9) {
  meta <- info$meta
  custom <- isTRUE(meta[[paste0("custom_", fish, "_scale")]])
  if (!is.null(meta) && !custom) {
    cols <- meta[[paste0(fish, "_colors")]]
    if (is.null(cols)) return(NULL)
    return(interpolate_ramp(cols, n))
  }
  built_ramp(info, fish, n)
}

# The ramp as the built plot's own fill scale draws it: the colours at n
# evenly spaced points of its limits. Only for a continuous (or binned)
# scale; NULL whenever the scale cannot be found or read.
built_ramp <- function(info, fish, n = 9) {
  tryCatch({
    built <- ggplot2::ggplot_build(info$plot)
    layer <- info$layers[[fish]]
    m <- layer$mapping
    aes_name <- names(m)[names(m) == "fill" | grepl("^fill_", names(m))][1]
    if (is.na(aes_name)) return(NULL)
    scales <- built$plot$scales$scales
    hit <- Filter(function(s) aes_name %in% s$aesthetics, scales)
    if (length(hit) == 0) return(NULL)
    scale <- hit[[1]]
    if (!inherits(scale, c("ScaleContinuous", "ScaleBinned"))) return(NULL)
    lims <- scale$get_limits()
    if (!all(is.finite(lims))) return(NULL)
    cols <- scale$map(seq(lims[1], lims[2], length.out = n))
    if (anyNA(cols)) return(NULL)
    as.character(cols)
  }, error = function(e) NULL)
}

# +1 when a higher value is drawn darker, -1 when lighter, NA when unknown
# (a discrete fish, a ramp that is flat or cannot be read).
fish_direction <- function(info, fish) {
  if (is_discrete_values(info[[fish]])) return(NA_integer_)
  ramp <- fish_ramp(info, fish)
  if (is.null(ramp)) return(NA_integer_)
  l <- luminance_chroma(ramp[c(1, length(ramp))])$l
  if (abs(l[2] - l[1]) < 5) return(NA_integer_)
  if (l[2] < l[1]) 1L else -1L
}
