# Packages by year of first CRAN release (figures/first-release-by-category-1.png)
# From historical_package_analysis.qmd.

load("data/cran_objects.RData")

library(tidyverse)
library(patchwork)

theme_set(theme_minimal(12))

ggcrandeps <- 
  in_out_grammar |> 
  filter(!is.na(dep_type) | package == "ggplot2")

ggcrandeps <- ggcrandeps |> 
  mutate(category = if_else(package %in% in_grammar_cran$package, "in grammar", "other"))

p1 <- ggplot(ggcrandeps, aes(x = year(first_release), fill = category)) +
  geom_bar(alpha = .75) +
  scale_fill_manual(values = c("#FDC301", "grey70")) +
  labs(title = "Packages with ggplot2 dependencies",
       x = "Year of first release on CRAN",
       y = "number of packages") +
  theme(
    legend.position = c(.25, .85),
    legend.title = element_blank(),
    plot.title = element_text(size = 12, hjust = .5)
  )

p2 <- ggcrandeps |> 
  filter(category == "in grammar") |> 
  ggplot(aes(x = year(first_release))) +
  geom_bar(fill = "#FDC301") +
  labs(title = "In grammar only", x = "Year of first release on CRAN", y = NULL) +
  theme(plot.title = element_text(size = 12, hjust = .5))

p <- p1 + p2 + plot_layout(axis_titles = "collect")

ggsave("figures/first-release-by-category-1.png", p, width = 9, height = 3, dpi = 192, bg = "white")
