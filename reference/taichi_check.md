# Check a taichi grid for the problems it cannot show you

A taichi plot that draws without an error can still mislead: duplicate
rows hidden under one another, a missing value painted like a real one,
a pair of colour ramps that are not a fair match, glyphs too small to
tell shades apart, or a pattern that is no stronger than noise.
`taichi_check()` reads the plot and its data and reports each of these
together with the call that fixes it, in the spirit of a linter that is
also a fixer (Chen et al. 2022).

## Usage

``` r
taichi_check(plot, width = NULL, height = NULL)
```

## Arguments

- plot:

  A ggplot holding a taichi layer.

- width, height:

  The size, in inches, the figure will be drawn at, used to estimate the
  size of a glyph. They default to the current chunk's `fig.width` and
  `fig.height` when called while knitting a document, and to 7 by 7
  inches otherwise.

## Value

An object of class `taichi_check`, whose
[`print()`](https://rdrr.io/r/base/print.html) method lists the
findings. Its `findings` element is a data frame with one row per
finding: `group`, `status` (`"problem"`, `"caution"`, `"note"` or
`"ok"`), `message` and `fix` (`NA` when there is nothing to change).

## What is checked

The findings fall into four groups:

- Data:

  More than one row in a cell (only the last one drawn is visible), grid
  cells with no row at all, missing values in one source or both, and
  whether a source tends to be missing where the other is high or low,
  which would make the visible fish an unfair sample.

- Presentation:

  Whether the two continuous ramps are matched in luminance (see
  [`taichi_check_palette()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_check_palette.md));
  whether an unordered factor is drawn with a sequential ramp, which
  suggests an order its levels do not have; whether a categorical source
  has more categories than colours can keep apart; how large each glyph
  will be on the page; and whether reordering a categorical axis would
  expose more structure (see
  [`taichi_seriate()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_seriate.md)).

- Inference:

  How many comparisons the grid invites, and whether it is dense enough
  to be read as a texture, where the eye finds structure in noise (see
  [`taichi_lineup()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md)).

- What the grid cannot show:

  A trend along a time axis (or any evenly spaced numeric one), which
  the grid encodes in fill rather than position, and a gap that grows
  with the level of the two sources, which only a plot of difference
  against mean reveals.

Each finding is marked `x` (a problem: the plot says something untrue),
`!` (worth fixing), `i` (worth knowing) or `v` (checked and fine).

## Glyph size

The size of a glyph depends on the size the figure is drawn at, which
the plot does not know. It is estimated from `width` and `height`,
allowing room for axes and a legend, so treat it as approximate. Below
about a third of a degree of visual angle (about 3 mm at a reading
distance of 50 cm) two colours need nearly twice the CIELAB difference
to be told apart that they need at two degrees (Stone, Szafir & Setlur
2014), which is the point at which the check suggests binning the fills.

## References

Chen Q, Sun F, Xu X, Chen Z, Wang J, Cao N (2022). VizLinter: a linter
and fixer framework for data visualization. *IEEE Transactions on
Visualization and Computer Graphics* 28(1), 206-216.
[doi:10.1109/TVCG.2021.3114804](https://doi.org/10.1109/TVCG.2021.3114804)

Stone M, Szafir DA, Setlur V (2014). An engineering model for color
difference as a function of size. *Proceedings of the IS&T Color and
Imaging Conference* 22, 253-258.

## See also

[`taichi_describe()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_describe.md)
for a description of the plot in words.

## Examples

``` r
library(ggplot2)

p <- ggplot(cafes_tg, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso)
taichi_check(p)
#> <ggtaichi check> 96 glyphs: matcha (yin) and espresso (yang)
#> 
#> Data
#>   v One row per cell.
#>   v No missing values.
#> 
#> Presentation
#>   x The two colour ramps differ in luminance by up to 40.4 L*, so equal
#>     values do not read as equal ink and one fish looks heavier wherever the
#>     two are level.
#>     fix: geom_taichi(..., palette = "balanced"), or shared_legend = TRUE when
#>          the two sources share units
#>   v Glyphs are about 11.9 mm across at 7 x 7 in.
#>   i Reordering `neighbourhood` would make neighbouring rows 77% less
#>     different (neighbour stress), putting levels that behave alike side by
#>     side.
#>     fix: taichi_seriate(data, x = week, y = neighbourhood, yin = matcha, yang
#>          = espresso)
#> 
#> Inference
#>   i With 96 glyphs the grid is read as a texture, and the eye finds blocks
#>     and bands in noise as readily as in data.
#>     fix: taichi_lineup(data, x = week, y = neighbourhood, yin = matcha, yang
#>          = espresso) hides the real grid among null ones; if you cannot pick
#>          it out, the pattern may be noise
#>   i 96 cells are 96 comparisons. The widest gap in a grid this size is often
#>     its largest noise, so treat the extreme cells as places to look rather
#>     than as findings.
#> 
#> What the grid cannot show
#>   i `week` runs in order, like time. Within a row the series is carried by
#>     fill rather than position, so a trend has to be read off neighbouring
#>     shades, which the eye does poorly.
#>     fix: show the trend beside the grid: ggplot(data, aes(week, matcha)) +
#>          geom_line() + facet_wrap(~ neighbourhood)

# after the fixes it suggests
tidy <- taichi_seriate(cafes_tg, week, neighbourhood, matcha, espresso,
                       quiet = TRUE)
p2 <- ggplot(tidy, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, palette = "balanced",
              shared_limits = TRUE)
taichi_check(p2)
#> <ggtaichi check> 96 glyphs: matcha (yin) and espresso (yang)
#> 
#> Data
#>   v One row per cell.
#>   v No missing values.
#> 
#> Presentation
#>   v The two colour ramps are matched in luminance (largest mismatch 0.601
#>     L*).
#>   v Glyphs are about 11.9 mm across at 7 x 7 in.
#> 
#> Inference
#>   i With 96 glyphs the grid is read as a texture, and the eye finds blocks
#>     and bands in noise as readily as in data.
#>     fix: taichi_lineup(data, x = week, y = neighbourhood, yin = matcha, yang
#>          = espresso) hides the real grid among null ones; if you cannot pick
#>          it out, the pattern may be noise
#>   i 96 cells are 96 comparisons. The widest gap in a grid this size is often
#>     its largest noise, so treat the extreme cells as places to look rather
#>     than as findings.
#> 
#> What the grid cannot show
#>   i `week` runs in order, like time. Within a row the series is carried by
#>     fill rather than position, so a trend has to be read off neighbouring
#>     shades, which the eye does poorly.
#>     fix: show the trend beside the grid: ggplot(data, aes(week, matcha)) +
#>          geom_line() + facet_wrap(~ neighbourhood)
```
