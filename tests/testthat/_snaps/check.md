# the report prints grouped, with marks and fixes

    Code
      print(taichi_check(cafes_plot()))
    Output
      <ggtaichi check> 96 glyphs: matcha (yin) and espresso (yang)
      
      Data
        v One row per cell.
        v No missing values.
      
      Presentation
        x The two colour ramps differ in luminance by up to 40.4 L*, so equal
          values do not read as equal ink and one fish looks heavier wherever the
          two are level.
          fix: geom_taichi(..., palette = "balanced"), or shared_legend = TRUE when
               the two sources share units
        v Glyphs are about 11.9 mm across at 7 x 7 in.
        i Reordering `neighbourhood` would make neighbouring rows 77% less
          different (neighbour stress), putting levels that behave alike side by
          side.
          fix: taichi_seriate(data, x = week, y = neighbourhood, yin = matcha, yang
               = espresso)
      
      Inference
        i With 96 glyphs the grid is read as a texture, and the eye finds blocks
          and bands in noise as readily as in data.
          fix: taichi_lineup(data, x = week, y = neighbourhood, yin = matcha, yang
               = espresso) hides the real grid among null ones; if you cannot pick
               it out, the pattern may be noise
        i 96 cells are 96 comparisons. The widest gap in a grid this size is often
          its largest noise, so treat the extreme cells as places to look rather
          than as findings.
      
      What the grid cannot show
        i `week` runs in order, like time. Within a row the series is carried by
          fill rather than position, so a trend has to be read off neighbouring
          shades, which the eye does poorly.
          fix: show the trend beside the grid: ggplot(data, aes(week, matcha)) +
               geom_line() + facet_wrap(~ neighbourhood)

