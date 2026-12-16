# Describe a taichi grid in words

A taichi grid is entirely visual, and an unfamiliar mark at that, so it
needs words more than most charts: as alt text for a reader who cannot
see it, and as a caption for one who has never seen one before.
`taichi_describe()` writes them from the plot itself, so the description
cannot drift from the figure when the data or the columns change.

## Usage

``` r
taichi_describe(plot, level = 1:3, width = NULL)

taichi_alt(plot)
```

## Arguments

- plot:

  A ggplot holding a taichi layer, from
  [`geom_taichi()`](https://pursuitofdatascience.github.io/ggtaichi/reference/geom_taichi.md)
  or from
  [`geom_yin_fish()`](https://pursuitofdatascience.github.io/ggtaichi/reference/geom_yin_fish.md)
  /
  [`geom_yang_fish()`](https://pursuitofdatascience.github.io/ggtaichi/reference/geom_yin_fish.md).
  The first taichi layer is the one described.

- level:

  Which levels of description to include: any of `1`, `2` and `3`.
  Defaults to all three.

- width:

  If a number, the text is wrapped to lines of at most this many
  characters, which is what a caption or subtitle needs (ggplot2 does
  not wrap them). `NULL` (the default) returns a single line.

## Value

`taichi_describe()` returns the description, a character string of class
`taichi_description` that prints wrapped. `taichi_alt()` returns levels
1 and 2 as a plain character string.

## Details

The text is built on Lundgard & Satyanarayan's (2022) four levels of
semantic content, and stops at the third on purpose:

- Level 1, construction:

  What the chart is: the grid, its axes and panels, which source each
  fish shows and how, the range of each source, and what any extra
  channel (the eyes, the tilt) encodes.

- Level 2, statistics:

  Which source is higher in how many cells, how strongly the two are
  correlated, where the gap is widest on average and in a single cell,
  and how many values are missing.

- Level 3, patterns:

  Along an ordered axis (time, usually): whether each source rises or
  falls, and where one source overtakes the other.

Level 4, domain insight ("so the campaign worked"), is deliberately not
offered: in Lundgard & Satyanarayan's study blind readers wanted the
numbers and the patterns, not to be told what to conclude. Every
statement the function makes is arithmetic on the plotted data.

## Thresholds

Words like "strongly" and "tends to rise" are tied to fixed cut-offs so
that the same data always gets the same words. A correlation is
described as weak from 0.1, moderate from 0.3 and strong from 0.5 in
absolute value, and below 0.1 as no clear relationship. A source "tends
to rise" (or fall) along an ordered axis when its Spearman correlation
with that axis is at least 0.4 in absolute value. With a categorical
axis it is judged row by row (in each panel): the median of the rows'
correlations has to reach 0.4, and the count given is how many rows lean
the same way. A series "overtakes" when the source that leads in the
first third of the axis is not the one leading in the last third; the
point given is where the final leader takes over for good.

## Using it

The result is plain text with no markup, so it works as alt text, as a
caption, in a screen reader and in an `aria-label`. In R Markdown or
Quarto, give the chunk that draws `p` the option
`fig.alt = taichi_alt(p)`. With ggplot2 4.0.0 or later the plot can
carry it itself, computed from the finished plot, which is what Shiny's
`renderPlot()` reads:

      p + labs(alt = taichi_alt)

and for readers who have not met the mark before, level 1 makes a
caption:

      p + labs(caption = taichi_describe(p, level = 1,
                                        width = 90))

The wording may be refined in later versions, so do not parse it; use
[`taichi_summary()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_summary.md)
for the numbers.

## References

Lundgard A, Satyanarayan A (2022). Accessible visualization via natural
language descriptions: a four-level model of semantic content. *IEEE
Transactions on Visualization and Computer Graphics* 28(1), 1073-1083.
[doi:10.1109/TVCG.2021.3114770](https://doi.org/10.1109/TVCG.2021.3114770)

## See also

[`taichi_check()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_check.md)
for what the plot cannot show, and
[`taichi_summary()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_summary.md)
for the numbers behind the words.

## Examples

``` r
library(ggplot2)

p <- ggplot(cafes_tg, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE,
              explicit = "difference")

taichi_describe(p)
#> A grid of 96 taichi (yin-yang) glyphs: week from 1 to 12 runs along the x
#> axis and neighbourhood, with 8 categories, along the y axis. In each glyph
#> the yin fish (the left half, its head in the upper bulb) shows matcha and the
#> yang fish (the right half, its head in the lower bulb) shows espresso; a
#> darker fill means a higher value. Both share one colour scale, from 22.2 to
#> 76.1. Eye size shows the gap matcha - espresso: no eye means the two agree,
#> and the largest eyes mark the widest gap (50.1). In 51 of 96 cells espresso
#> is higher, and in 45 matcha. Across cells the two are strongly negatively
#> correlated (r = -0.84). On average matcha leads by most in University (by
#> 33.6) and espresso by most in Harborfront (by 24.5). The widest single gap is
#> at neighbourhood University, week 11 (matcha 74.1, espresso 24). Along week,
#> matcha tends to rise (in 8 of 8 neighbourhoods) and espresso to fall (in 8 of
#> 8). In 3 of 8 neighbourhoods matcha overtakes espresso, earliest in Riverside
#> (week 5) and latest in Old Town (week 10).

# the alt text, levels 1 and 2
taichi_alt(p)
#> [1] "A grid of 96 taichi (yin-yang) glyphs: week from 1 to 12 runs along the x axis and neighbourhood, with 8 categories, along the y axis. In each glyph the yin fish (the left half, its head in the upper bulb) shows matcha and the yang fish (the right half, its head in the lower bulb) shows espresso; a darker fill means a higher value. Both share one colour scale, from 22.2 to 76.1. Eye size shows the gap matcha - espresso: no eye means the two agree, and the largest eyes mark the widest gap (50.1). In 51 of 96 cells espresso is higher, and in 45 matcha. Across cells the two are strongly negatively correlated (r = -0.84). On average matcha leads by most in University (by 33.6) and espresso by most in Harborfront (by 24.5). The widest single gap is at neighbourhood University, week 11 (matcha 74.1, espresso 24)."

# what the mark is, as a caption for readers who have not met it
p + labs(caption = taichi_describe(p, level = 1, width = 90))
```
