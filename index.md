# ggtaichi

**Two data sources. One grid of yin-yang glyphs. Both halves at a
glance.**

A
[`geom_tile()`](https://ggplot2.tidyverse.org/reference/geom_tile.html)
heatmap gives you one number per cell.
[`geom_taichi()`](https://pursuitofdatascience.github.io/ggtaichi/reference/geom_taichi.md)
gives you two.

## 🚀 Get started

1.  Install: `install.packages("ggtaichi")`
2.  Load:
    [`library(ggtaichi); library(ggplot2)`](https://pursuitofdatascience.github.io/ggtaichi/)
3.  Draw: map the cell to `x` and `y`, then hand one source to each
    fish.

``` r

library(ggtaichi)
library(ggplot2)

ggplot(subset(pitts_tg, week <= 6), aes(week, category)) +
  geom_taichi(yin = Twitter, yang = Google) +
  theme_taichi()
```

![A six-week grid of taichi diagrams for nine Pittsburgh COVID
categories, the yang fish shaded red by Google and the yin fish grey by
Twitter.](reference/figures/README-pitts-1.png)

Each glyph is one cell: yin (grey, head in the upper bulb) is Twitter,
yang (red, head in the lower bulb) is Google. `Covid` runs dark in both
halves.

## 🌀 The eyes, the tilt, the motion

`eyes`, `angle` and gganimate add channels, up to seven per glyph.

``` r

library(gganimate)
spin <- expand.grid(x = 1:4, f = 1:48)
spin$y <- 1
spin$turn <- (spin$f - 1) * 7.5 + (spin$x - 1) * 45

ggplot(spin, aes(x, y)) +
  geom_taichi(yin = 1, yang = 2, angle = turn, eyes = TRUE, show.legend = FALSE,
              yin_colors = "grey15", yang_colors = "#C20824") +
  coord_fixed() + theme_void() +
  transition_states(f, transition_length = 1, state_length = 0)
```

![Four taichi glyphs rotating steadily, each a quarter turn out of phase
with the last.](reference/figures/README-spin-1.gif)

## 📏 Which is bigger, and by how much

`explicit` turns the gap between the sources into eye size. No eye means
they agree.

``` r

ggplot(cafes_tg, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso, shared_legend = TRUE,
              explicit = "difference") +
  remove_padding() + theme_taichi()
```

![An espresso versus matcha grid on one shared scale, with eyes that
grow with the gap between the two sources; cells where they agree have
no eyes.](reference/figures/README-explicit-eye-1.png)

## 🔎 Read it with care

| Tool | What it does |
|:---|:---|
| [`taichi_describe()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_describe.md), [`taichi_alt()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_describe.md) | Put the plot into words, for alt text and captions |
| [`taichi_check()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_check.md) | List what the plot cannot show, each with its fix |
| [`taichi_seriate()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_seriate.md) | Order the rows so similar ones sit together |
| [`taichi_lineup()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_lineup.md) | Hide your plot among null plots: is the pattern real? |
| `na_style = "omit"` | A half-glyph means one source is missing |
| `palette = "balanced"` | Equal values, equal ink ([`taichi_check_palette()`](https://pursuitofdatascience.github.io/ggtaichi/reference/taichi_check_palette.md) measures it) |

``` r

p <- ggplot(cafes_tg, aes(week, neighbourhood)) +
  geom_taichi(yin = matcha, yang = espresso)

taichi_describe(p, level = 2:3)
```

``` R
## In 51 of 96 cells espresso is higher, and in 45 matcha. Across cells the two
## are strongly negatively correlated (r = -0.84). On average matcha leads by
## most in University (by 33.6) and espresso by most in Harborfront (by 24.5).
## The widest single gap is at neighbourhood University, week 11 (matcha 74.1,
## espresso 24). Along week, matcha tends to rise (in 8 of 8 neighbourhoods) and
## espresso to fall (in 8 of 8). In 3 of 8 neighbourhoods matcha overtakes
## espresso, earliest in Riverside (week 5) and latest in Old Town (week 10).
```

## 📚 More

- [`vignette("ggtaichi")`](https://pursuitofdatascience.github.io/ggtaichi/articles/ggtaichi.md):
  the full tour, from palettes to hover tooltips.
- [`vignette("reading")`](https://pursuitofdatascience.github.io/ggtaichi/articles/reading.md):
  describe, check, order and test a grid.
- [`vignette("animations")`](https://pursuitofdatascience.github.io/ggtaichi/articles/animations.md):
  motion with gganimate.
- The gallery:
  <https://pursuitofdatascience.github.io/ggtaichi/articles/gallery.html>

## 🙏 Acknowledgement

`ggtaichi` grew out of
[`ggDoubleHeat`](https://CRAN.R-project.org/package=ggDoubleHeat), which
folded two data sources into one reformed heat map; `ggtaichi`
re-imagines each cell as a taichi diagram.
