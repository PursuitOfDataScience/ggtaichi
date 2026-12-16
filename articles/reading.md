# Reading a taichi grid

A taichi grid is quick to draw and slow to read. Nobody has met the mark
before, it encodes its two sources in fill (the least precise channel
there is), and a grid of a hundred glyphs is read as a texture, which is
exactly where the eye finds patterns that are not there.

This vignette is about reading one responsibly. It walks through five
tools, in the order you would reach for them:

1.  **Say what the plot shows**, in words:
    [`taichi_describe()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_describe.md).
2.  **Check it** for what it cannot show you:
    [`taichi_check()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_check.md).
3.  **Order it** so its structure is visible:
    [`taichi_seriate()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_seriate.md).
4.  **Test it** against noise:
    [`taichi_lineup()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md)
    and
    [`taichi_rorschach()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md).
5.  **Show what is missing** instead of hiding it: `na_style`.

``` r

library(ggplot2)
library(ggtaichi)
```

Every example uses `cafes_tg`, a small synthetic data set of weekly
espresso and matcha orders in eight neighbourhoods.

``` r

p <- ggplot(cafes_tg, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso) +
  theme_taichi()
```

![A grid of 96 taichi (yin-yang) glyphs: week from 1 to 12 runs along
the x axis and neighbourhood, with 8 categories, along the y axis. In
each glyph the yin fish (the left half, its head in the upper bulb)
shows matcha and the yang fish (the right half, its head in the lower
bulb) shows espresso; a darker fill means a higher value. Values run
from 29.3 to 76.1 for matcha and from 22.2 to 68.1 for espresso. In 51
of 96 cells espresso is higher, and in 45 matcha. Across cells the two
are strongly negatively correlated (r = -0.84). On average matcha leads
by most in University (by 33.6) and espresso by most in Harborfront (by
24.5). The widest single gap is at neighbourhood University, week 11
(matcha 74.1, espresso 24).](reading_files/figure-html/first-plot-1.png)

## 1. Say what it shows

[`taichi_describe()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_describe.md)
reads the finished plot and writes down what it shows, on three levels:
what the chart is (the grid, which source each fish shows, the ranges),
the statistics (who is higher where, how strongly the two correlate),
and the patterns along an ordered axis (trends, and where one source
overtakes the other).

``` r

taichi_describe(p)
#> A grid of 96 taichi (yin-yang) glyphs: week from 1 to 12 runs along the x
#> axis and neighbourhood, with 8 categories, along the y axis. In each glyph
#> the yin fish (the left half, its head in the upper bulb) shows matcha and the
#> yang fish (the right half, its head in the lower bulb) shows espresso; a
#> darker fill means a higher value. Values run from 29.3 to 76.1 for matcha and
#> from 22.2 to 68.1 for espresso. In 51 of 96 cells espresso is higher, and in
#> 45 matcha. Across cells the two are strongly negatively correlated (r =
#> -0.84). On average matcha leads by most in University (by 33.6) and espresso
#> by most in Harborfront (by 24.5). The widest single gap is at neighbourhood
#> University, week 11 (matcha 74.1, espresso 24). Along week, matcha tends to
#> rise (in 8 of 8 neighbourhoods) and espresso to fall (in 8 of 8). In 3 of 8
#> neighbourhoods matcha overtakes espresso, earliest in Riverside (week 5) and
#> latest in Old Town (week 10).
```

Every statement is arithmetic on the plotted data, and the function
deliberately stops there: it reports numbers and patterns and leaves the
conclusions to the reader, which is what blind readers asked for when
Lundgard and Satyanarayan (2022) studied what they want from a chart
description.

Because it is computed from the plot, the text cannot drift from the
figure. The figure above takes its alt text from `taichi_alt(p)`, which
is levels 1 and 2 in one string. With ggplot2 4.0.0 or later a plot can
carry its own:

``` r

p + labs(alt = taichi_alt)
```

Level 1 on its own makes a good caption for readers who have not met the
mark before. `width` wraps it, since ggplot2 does not wrap captions:

``` r

p + labs(caption = taichi_describe(p, level = 1, width = 100)) +
  theme(plot.caption = element_text(hjust = 0))
```

![The same taichi grid with a caption underneath explaining which fish
shows which source.](reading_files/figure-html/caption-1.png)

## 2. Check it

[`taichi_check()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_check.md)
looks for the problems a plot cannot show you, and pairs each one with
the call that fixes it.

``` r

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
#>   v Glyphs are about 10.2 mm across at 7 x 4.6 in.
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
```

The worst finding here is the palette: the default grey and red ramps
are not matched in luminance, so equal values do not read as equal ink.
The rest are things worth knowing, among them that the rows are in an
arbitrary order and that `week` is time, which a grid encodes in shade
rather than position. Following the advice, and reading the palette
finding back out of the `findings` table the report is printed from:

``` r

p2 <- ggplot(cafes_tg, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, palette = "balanced",
              shared_limits = TRUE) +
  theme_taichi()
f <- taichi_check(p2)$findings
f$message[grepl("colour ramps", f$message)]
#> [1] "The two colour ramps are matched in luminance (largest mismatch 0.601 L*)."
```

## 3. Order it

The neighbourhoods are in the order the data happened to list them,
which says nothing.
[`taichi_seriate()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_seriate.md)
puts rows that behave alike next to each other, so blocks become visible
and the odd one out stands apart. It returns the data with the axis
reordered; the plotting code does not change.

``` r

cafes_sorted <- taichi_seriate(cafes_tg, x = week, y = neighbourhood,
                               yin = matcha, yang = espresso)
#> Reordered `neighbourhood` by optimal leaf ordering on both sources: neighbour
#> stress 364 -> 83.8 (77% lower).
```

The message says how much more alike neighbouring rows became. A small
gain means the new order rearranges the reader’s picture for little
reason.

``` r

ggplot(cafes_sorted, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, palette = "balanced",
              shared_limits = TRUE) +
  theme_taichi()
```

![The grid with its neighbourhoods reordered so that matcha-leaning ones
sit together at one end and espresso-leaning ones at the
other.](reading_files/figure-html/seriate-plot-1.png)

`on = "difference"` orders by the gap between the sources instead, which
groups the rows that disagree in the same way. Time is never reordered:
a numeric, date or ordered axis is refused, because a week axis in
“similarity order” is no longer a time series.

## 4. Test it

A good ordering makes structure easy to see. It also makes structure
easy to imagine, because an optimiser finds blocks in noise as readily
as in data. Visual inference is the check (Buja et al. 2009): hide the
real plot among plots of data in which the pattern cannot exist, and see
whether you can pick it out.

[`taichi_lineup()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md)
stacks the real grid with null grids and hides which is which. Its
default null keeps both fields exactly as they are and shuffles only
which row of espresso sits with which row of matcha, so it asks the
question a taichi grid is for: is the relationship between the two
sources real?

``` r

set.seed(12)
lu <- taichi_lineup(cafes_tg, x = week, y = neighbourhood,
                    yin = matcha, yang = espresso, n = 6)
#> The real data is hidden in one of 6 panels; once you have picked one,
#> `taichi_reveal()` shows which it is.

ggplot(lu, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE,
              show.legend = FALSE) +
  facet_wrap(~ .sample) +
  theme_void()
```

![Six small taichi grids side by side; one of them is the real data and
five have their espresso rows re-paired at
random.](reading_files/figure-html/lineup-1.png)

Pick a panel before you read on.

``` r

taichi_reveal(lu)
#> The real data is panel 2 of 6.
```

With six panels a guess is right one time in six, and the default of 20
panels makes it one in twenty. One person running a line-up gets a
sanity check, not a test; a real visual p-value needs several observers
who have not seen the data.

[`taichi_rorschach()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md)
shows only null panels. Look at one before you look at your data: it
calibrates how much structure noise has. To check a seriated plot
fairly, seriate the nulls too, with `seriate = TRUE` (each panel is then
reordered on its own and its rows relabelled by position):

``` r

ror <- taichi_rorschach(cafes_tg, week, neighbourhood, matcha, espresso,
                        n = 6, null = "cells", seriate = TRUE)

ggplot(ror, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE,
              show.legend = FALSE) +
  facet_wrap(~ .sample) +
  theme_void()
```

![Six small taichi grids of shuffled null data, each reordered by
seriation.](reading_files/figure-html/rorschach-1.png)

Every one of those is shuffled noise, reordered exactly as the real grid
was. Whatever order or banding you can see in them is what seriation
manufactures from nothing, and that is the baseline a seriated real grid
has to beat.

## 5. Show what is missing

A heat map cell is either there or not. A taichi cell has four states:
both sources present, only one, only the other, or neither. By default a
missing fish is painted in the scale’s `na.value` grey, which collapses
those states and can pass for a value. `na_style = "omit"` leaves the
missing fish out, so a half-glyph means “only this source has data
here”:

``` r

gappy <- cafes_tg
set.seed(1)
gappy$espresso[sample(96, 12)] <- NA
gappy$matcha[sample(96, 5)] <- NA

ggplot(gappy, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, palette = "balanced",
              shared_limits = TRUE, na_style = "omit") +
  theme_taichi()
```

![The grid with some values removed; where a source is missing its fish
is left out, leaving
half-glyphs.](reading_files/figure-html/missing-1.png)

The grid is now a map of the missing data as well as of the data. If one
source were missing mostly where the other is high, it would show here,
and
[`taichi_check()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_check.md)
says so in numbers. `na_style = "hollow"` keeps each missing fish as an
outline instead, and
[`taichi_summary()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_summary.md)
counts the four states:

``` r

table(taichi_summary(gappy, yin = matcha, yang = espresso)$observed)
#> 
#>          both   matcha only espresso only       neither 
#>            79            12             5             0
```

## References

Buja A, Cook D, Hofmann H, Lawrence M, Lee E-K, Swayne DF, Wickham H
(2009). Statistical inference for exploratory data analysis and model
diagnostics. *Philosophical Transactions of the Royal Society A* 367,
4361-4383.

Lundgard A, Satyanarayan A (2022). Accessible visualization via natural
language descriptions: a four-level model of semantic content. *IEEE
Transactions on Visualization and Computer Graphics* 28(1), 1073-1083.
