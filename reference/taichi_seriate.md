# Reorder the rows or columns of a taichi grid so that its structure shows

A categorical axis has no natural order, and the default one
(alphabetical, or whatever order the factor levels happen to be in)
hides the grid's structure: rows that behave alike end up far apart, and
a block of disagreement is broken into scattered cells.
`taichi_seriate()` reorders the levels of such an axis so that similar
rows (or columns) sit next to each other, which is the oldest trick in
heatmap design (Behrisch et al. 2016) and works for the same reason on a
grid of glyphs. Grouping also makes the unexpected cell easier to find:
an odd one out is far more visible among neighbours that resemble each
other.

## Usage

``` r
taichi_seriate(
  data,
  x,
  y,
  yin,
  yang,
  on = c("both", "difference", "yin", "yang"),
  axis = c("auto", "y", "x", "both"),
  method = c("olo", "pca", "mean"),
  quiet = FALSE
)
```

## Arguments

- data:

  A data frame, the one the plot is drawn from. Rows sharing a cell (as
  in faceted data, where every panel repeats the same cells) are
  averaged, so a faceted grid gets one order shared by all its panels.

- x, y:

  Unquoted column names (or strings) giving the cell positions, as
  mapped in the plot.

- yin, yang:

  Unquoted names (or strings) of the two numeric source columns, as in
  [`geom_taichi()`](https://pursuitofdatascience.github.io/ggtaichi/reference/geom_taichi.md).

- on:

  Which field to order by: `"both"` (the default), `"difference"`,
  `"yin"` or `"yang"`. See the section above.

- axis:

  Which axis to reorder: `"auto"` (the default: every axis that is
  categorical), `"y"`, `"x"` or `"both"`.

- method:

  `"olo"` (the default), `"pca"` or `"mean"`. See Methods.

- quiet:

  If `FALSE` (the default), report the change in neighbour stress as a
  message.

## Value

`data`, with each reordered axis column turned into a factor whose
levels are in the new order (levels with no data go last). The attribute
`"taichi_seriation"` holds one row per reordered axis: the `axis` and
`column`, the `method` and `on` used, and the neighbour stress `before`
and `after`.

## Details

It returns the data with the reordered axis as a factor, so the plot
itself is unchanged: draw it exactly as before.

## What the order is computed from

`on` picks the field. `"both"` uses both sources, each standardised
across the grid first so that neither dominates through its units;
`"yin"` or `"yang"` uses one. `"difference"` (`yin - yang`) is the one
specific to a taichi grid: it puts the rows where the two sources
disagree in the same way next to each other, so the disagreement reads
as a block rather than as scattered cells.

## Methods

- `"olo"`:

  The default. Average-linkage hierarchical clustering of the rows, with
  the leaves put in the order that makes neighbouring rows as alike as
  the tree allows (optimal leaf ordering, Bar-Joseph, Gifford & Jaakkola
  2001). Best at blocks: groups of rows that behave alike. Of an order
  and its reverse, which are equally good, the one nearer the current
  order is used, and if no order the tree allows beats the current one,
  the rows stay as they are.

- `"pca"`:

  Rows ordered by their score on the first principal component. Best at
  gradients, where rows change smoothly from one kind to another.

- `"mean"`:

  Rows ordered by their average value on the field, lowest first. The
  simplest to explain: with `on = "difference"` it sorts the rows by
  their average gap.

## The gain, and a warning about it

Unless `quiet = TRUE`, the function reports how much the reordering
changed the *neighbour stress* of the field: the sum of squared
differences between adjacent rows (columns, for `x`), which is the part
of Niermann's (2005) stress measure that a reordering can change. A
small gain means the new order has rearranged the reader's picture for
little reason.

A large gain is not proof of structure either. Reordering optimises an
objective, and an optimiser will find blocks in pure noise. To check
that the blocks are real, compare the seriated plot with seriated plots
of null data:
[`taichi_lineup()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md)
and
[`taichi_rorschach()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md)
take `seriate =` for exactly that.

## Time is never reordered

Reordering is right for a categorical axis and destroys the data on a
temporal one: a week axis put in "similarity order" is no longer a time
series. So only an unordered factor, a character or a logical axis is
reordered. A numeric, date or date-time axis, or an ordered factor, is
refused with an error when you ask for it explicitly, and skipped by
`axis = "auto"`. A categorical axis that secretly holds time (week
labels stored as text, say) cannot be recognised, so store time as a
date, a number or an ordered factor.

## References

Bar-Joseph Z, Gifford DK, Jaakkola TS (2001). Fast optimal leaf ordering
for hierarchical clustering. *Bioinformatics* 17(suppl. 1), S22-S29.
[doi:10.1093/bioinformatics/17.suppl_1.S22](https://doi.org/10.1093/bioinformatics/17.suppl_1.S22)

Behrisch M, Bach B, Henry Riche N, Schreck T, Fekete J-D (2016). Matrix
reordering methods for table and network visualization. *Computer
Graphics Forum* 35(3), 693-716.
[doi:10.1111/cgf.12935](https://doi.org/10.1111/cgf.12935)

Niermann S (2005). Optimizing the ordering of tables with evolutionary
computation. *The American Statistician* 59(1), 41-46.
[doi:10.1198/000313005X22770](https://doi.org/10.1198/000313005X22770)

## See also

[`taichi_lineup()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md)
to check that the structure a reordering exposes is not noise.

## Examples

``` r
library(ggplot2)

# neighbourhoods that behave alike end up side by side
seriated <- taichi_seriate(cafes_tg, x = week, y = neighbourhood,
                           yin = matcha, yang = espresso)
#> Reordered `neighbourhood` by optimal leaf ordering on both sources: neighbour stress 364 -> 83.8 (77% lower).
levels(seriated$neighbourhood)
#> [1] "University"      "Garden District" "Riverside"       "Uptown"         
#> [5] "Old Town"        "Market Square"   "Station Quarter" "Harborfront"    

ggplot(seriated, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE) +
  theme_taichi()


# order by the gap instead, so disagreement forms blocks
by_gap <- taichi_seriate(cafes_tg, week, neighbourhood, matcha, espresso,
                         on = "difference", method = "mean")
#> Reordered `neighbourhood` by average value on the difference: neighbour stress 91,400 -> 15,600 (83% lower).
levels(by_gap$neighbourhood)
#> [1] "Harborfront"     "Station Quarter" "Market Square"   "Old Town"       
#> [5] "Uptown"          "Riverside"       "Garden District" "University"     
```
