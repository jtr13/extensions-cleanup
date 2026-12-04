# Components by year of first CRAN release (figures/abstract-graphic-1.png)
# From historical_package_analysis.qmd. https://github.com/jtr13/extensions-review/issues/25

load("data/cran_objects.RData")

library(tidyverse)

igas <- in_grammar_cran |>
  distinct(package, first_release, component) |> 
  mutate(
    component = fct_infreq(component),
    year = year(first_release),
    year_color = if_else(year < 2016, "pre-2015", "post-2015")
  )
p <- igas |> 
  ggplot(aes(x = year(first_release))) +
  geom_bar(fill = "#FDC301") +
  geom_vline(xintercept  = 2015.5, linetype = "dashed", color = "grey50") + 
  labs(x = NULL) +
  scale_x_continuous(breaks = c(2010, 2020)) +
  theme_minimal(14) +
  theme(legend.title = element_blank(), legend.position = "bottom", aspect.ratio = 0.6,
        panel.grid.minor.x = element_blank()) +
  facet_wrap(vars(component), nrow = 2, axes = "all") 

ggsave("figures/abstract-graphic-1.png", p, width = 10, height = 3.8, dpi = 192, bg = "white")
