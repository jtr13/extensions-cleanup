# Component types in extensions vs. ggplot2 (figures/components-1.png)
# From current_package_analysis.qmd.

load("data/cran_objects.RData")
load("data/gal_objects.RData")

library(tidyverse)
library(patchwork)

theme_set(theme_minimal(14))

combined_in_grammar <- rbind(in_grammar_cran |> 
                               select(package, component, fname), in_grammar_gal_only)

component_overview <- combined_in_grammar |>
  filter(package != "ggplot2") |> 
  summarize(
    packages = n_distinct(package),
    functions = n(),
    .by = component
  ) |>
  arrange(desc(functions))

ggplot2_component_overview <- combined_in_grammar |>
  filter(package == "ggplot2") |> 
  summarize(
    packages = n_distinct(package),
    functions = n(),
    .by = component
  ) |>
  arrange(desc(functions))

comp_order <- component_overview |> 
  arrange(functions) |> 
  pull(component)
p1 <- component_overview |> 
  ggplot(aes(x = functions, y = fct_relevel(component, comp_order))) +
  geom_col(fill = "cornflowerblue") +
  labs(title = "extension packages", x = "number of functions", y = NULL) + 
  theme(plot.title = element_text(size = 12, hjust = .5))

p2 <- ggplot2_component_overview |> 
  ggplot(aes(x = functions, y = fct_relevel(component, comp_order))) +
  geom_col(fill = "cornflowerblue") +
  scale_x_continuous(limits = c(0, 500), breaks = c(0, 500)) +
  labs(title = "ggplot2", x = "number of functions", y = NULL) +
  theme_minimal(12) + 
  theme(plot.title = element_text(size = 12, hjust = .5))

p <- p1 + p2 +
  plot_layout(
    widths  = c(5, 1),
    axis_titles = "collect"
  )

ggsave("figures/components-1.png", p, width = 9, height = 3, dpi = 192, bg = "white")
