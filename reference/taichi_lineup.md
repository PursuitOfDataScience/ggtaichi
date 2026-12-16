# Is the pattern real? Line-ups and Rorschach plots for a taichi grid

The eye is very good at finding blocks, bands and gradients, including
in noise, and a dense taichi grid gives it a great deal to work with.
Visual inference (Buja et al. 2009; Wickham et al. 2010) is the check
designed for exactly that: hide the real plot among plots of data in
which the pattern cannot exist, and see whether it can be picked out.

## Usage

``` r
taichi_lineup(
  data,
  x,
  y,
  yin,
  yang,
  n = 20,
  null = c("pairing", "cells"),
  seriate = FALSE
)

taichi_rorschach(
  data,
  x,
  y,
  yin,
  yang,
  n = 20,
  null = c("pairing", "cells"),
  seriate = FALSE
)

taichi_reveal(lineup)
```

## Arguments

- data:

  A data frame with one row per cell. A faceted data set repeats every
  cell once per panel; subset it to one panel first.

- x, y:

  Unquoted column names (or strings) giving the cell positions, as
  mapped in the plot.

- yin, yang:

  Unquoted names (or strings) of the two source columns, as in
  [`geom_taichi()`](https://pursuitofdatascience.github.io/ggtaichi/reference/geom_taichi.md).
  They need to be numeric only when `seriate` is used.

- n:

  Number of panels, at least 2. The default, 20, gives a guesser a
  one-in-twenty chance of picking the real one.

- null:

  The null to compare against: `"pairing"` (the default) or `"cells"`.
  See the section above.

- seriate:

  `FALSE` (the default), or reorder every panel with
  [`taichi_seriate()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_seriate.md)
  before stacking: `TRUE` orders on both sources, and one of `"both"`,
  `"difference"`, `"yin"` or `"yang"` picks the field, as its `on`
  argument does. Use the same field your real plot was ordered on.

- lineup:

  The result of `taichi_lineup()` (or `taichi_rorschach()`).

## Value

A data frame with the columns of `data` plus an integer `.sample` from 1
to `n`, one block of rows per panel. For a line-up, which panel holds
the real data is kept out of sight in an attribute until
`taichi_reveal()` is called.

`taichi_reveal()` reports which panel holds the real data and returns
its number invisibly (`NA` for a Rorschach, which has none).

## Details

`taichi_lineup()` returns `n` copies of the grid, one of them the real
data and the rest null data, stacked with a `.sample` column to facet
by. Draw them with the plot you already have plus
`facet_wrap(~ .sample)`, pick the panel that looks different, then call
`taichi_reveal()`. If you picked the real one, the pattern you were
looking at is unlikely to be one the null process produces by chance.
`taichi_rorschach()` returns only null panels, which is worth looking at
*before* the real data: it calibrates how much structure your eye
invents.

## The nulls

A null is a version of the data in which the thing being tested cannot
exist, so each answers one question:

- `"pairing"`:

  *Is the relationship between the two sources real?* Both fields are
  kept exactly as they are, rows and all, but which row of the yang
  field sits with which row of the yin field is shuffled (no row keeps
  its own partner). The pictures of the two sources are therefore intact
  and only their correspondence is destroyed, which is the question a
  taichi grid exists to ask, and one that permuting a single column
  cannot pose. The rows are the levels of the categorical axis (`y`,
  unless only `x` is categorical).

- `"cells"`:

  *Is there spatial structure at all?* Whole glyphs, both values
  together, are shuffled across the cells, which keeps every glyph and
  the relationship inside it and destroys where things are.

## What a line-up can and cannot tell you

With 20 panels, someone guessing picks the real one 1 time in 20. One
analyst running a line-up on their own screen gets a useful sanity
check, not a test: a visual p-value needs several independent observers
who have not seen the data before (Majumder, Hofmann & Cook 2013), and
the nullabor package implements that calculation. Once you have seen the
real plot you can no longer be one of those observers, which is another
reason to look at the Rorschach first.

## Seriated grids

Reordering rows
([`taichi_seriate()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_seriate.md))
optimises an objective, so it finds blocks in noise as readily as in
data. A seriated plot therefore has to be compared with seriated nulls,
or the line-up is unfair to the null panels. With `seriate =`, every
panel, real or null, is reordered on its own, and the reordered axis is
relabelled with positions (`"1"`, `"2"`, ...), because each panel now
has its own order.

## References

Buja A, Cook D, Hofmann H, Lawrence M, Lee E-K, Swayne DF, Wickham H
(2009). Statistical inference for exploratory data analysis and model
diagnostics. *Philosophical Transactions of the Royal Society A* 367,
4361-4383.
[doi:10.1098/rsta.2009.0120](https://doi.org/10.1098/rsta.2009.0120)

Majumder M, Hofmann H, Cook D (2013). Validation of visual statistical
inference, applied to linear models. *Journal of the American
Statistical Association* 108(503), 942-956.
[doi:10.1080/01621459.2013.808157](https://doi.org/10.1080/01621459.2013.808157)

Wickham H, Cook D, Hofmann H, Buja A (2010). Graphical inference for
infovis. *IEEE Transactions on Visualization and Computer Graphics*
16(6), 973-979.
[doi:10.1109/TVCG.2010.161](https://doi.org/10.1109/TVCG.2010.161)

## See also

[`taichi_seriate()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_seriate.md),
whose blocks are what a Rorschach checks.

## Examples

``` r
library(ggplot2)

set.seed(2026)
lu <- taichi_lineup(cafes_tg, x = week, y = neighbourhood,
                    yin = matcha, yang = espresso, n = 6)
#> The real data is hidden in one of 6 panels; once you have picked one, `taichi_reveal()` shows which it is.

ggplot(lu, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE,
              show.legend = FALSE) +
  facet_wrap(~ .sample) +
  theme_void()


# chosen? then
taichi_reveal(lu)
#> The real data is panel 5 of 6.

# all null: how much structure does noise have?
ror <- taichi_rorschach(cafes_tg, week, neighbourhood, matcha, espresso,
                        n = 4, null = "cells")
table(ror$.sample)
#> 
#>  1  2  3  4 
#> 96 96 96 96 
```
