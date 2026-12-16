# the descriptions of the bundled data read as recorded

    Code
      print(taichi_describe(cafes_plot(shared_legend = TRUE, explicit = "difference")))
    Output
      A grid of 96 taichi (yin-yang) glyphs: week from 1 to 12 runs along the x
      axis and neighbourhood, with 8 categories, along the y axis. In each glyph
      the yin fish (the left half, its head in the upper bulb) shows matcha and the
      yang fish (the right half, its head in the lower bulb) shows espresso; a
      darker fill means a higher value. Both share one colour scale, from 22.2 to
      76.1. Eye size shows the gap matcha - espresso: no eye means the two agree,
      and the largest eyes mark the widest gap (50.1). In 51 of 96 cells espresso
      is higher, and in 45 matcha. Across cells the two are strongly negatively
      correlated (r = -0.84). On average matcha leads by most in University (by
      33.6) and espresso by most in Harborfront (by 24.5). The widest single gap is
      at neighbourhood University, week 11 (matcha 74.1, espresso 24). Along week,
      matcha tends to rise (in 8 of 8 neighbourhoods) and espresso to fall (in 8 of
      8). In 3 of 8 neighbourhoods matcha overtakes espresso, earliest in Riverside
      (week 5) and latest in Old Town (week 10).

---

    Code
      print(taichi_describe(ggplot(subset(pitts_tg, week <= 6), aes(week, category)) +
        geom_taichi(yin = Twitter, yang = Google)))
    Output
      A grid of 54 taichi (yin-yang) glyphs: week from 1 to 6 runs along the x axis
      and category, with 9 categories, along the y axis. In each glyph the yin fish
      (the left half, its head in the upper bulb) shows Twitter and the yang fish
      (the right half, its head in the lower bulb) shows Google; a darker fill
      means a higher value. Values run from 0.0128 to 1.8 for Twitter and from
      0.00415 to 1.45 for Google. In 43 of 54 cells Twitter is higher, and in 11
      Google. Across cells the two are strongly positively correlated (r = 0.73).
      On average Twitter leads by most in Masks (by 0.878) and Google by most in
      Sanitizing (by 0.0866). The widest single gap is at category Masks, week 5
      (Twitter 1.8, Google 0.184). Along week, both sources tend to rise: Twitter
      in 9 of 9 categories and Google in 8 of 9. In no category does the leading
      source change for good along week.

---

    Code
      print(taichi_describe(ggplot(states_tg, aes(week, category)) + geom_taichi(yin = Twitter,
        yang = Google, explicit = "log_ratio", explicit_channel = "angle") +
        facet_wrap(~state)))
    Output
      A grid of 1116 taichi (yin-yang) glyphs: week from 1 to 31 runs along the x
      axis and category, with 9 categories, along the y axis, in 4 panels, one per
      state. In each glyph the yin fish (the left half, its head in the upper bulb)
      shows Twitter and the yang fish (the right half, its head in the lower bulb)
      shows Google; a darker fill means a higher value. Values run from 0.00507 to
      2.28 for Twitter and from 0 to 1.18 for Google. Each glyph tilts by the log2
      ratio of Twitter to Google: upright means the two agree, a lean to the left
      means Twitter is higher and a lean to the right that Google is. In 853 of
      1116 cells Twitter is higher, and in 263 Google. Across cells the two are
      strongly positively correlated (r = 0.62). On average Twitter leads by most
      in Covid (by 0.807) and Google by most in Sanitizing (by 0.0784). The widest
      single gap is at state New York, category Covid, week 19 (Twitter 2.22,
      Google 0.309). Along week, Google tends to fall (in 28 of 36 category series)
      while Twitter shows no consistent trend. In 1 of 36 category series Twitter
      overtakes Google: Working in Missouri (week 24).

