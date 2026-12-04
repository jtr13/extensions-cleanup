# Scale types and component types per package (figures/multiple-1.png)
# From current_package_analysis.qmd.

load("data/cran_objects.RData")
load("data/gal_objects.RData")

library(tidyverse)
library(patchwork)

theme_set(theme_minimal(14))

combined_in_grammar <- rbind(in_grammar_cran |> 
                               select(package, component, fname), in_grammar_gal_only)

scale_breakdown <- combined_in_grammar |>
  filter(component == "scale") |>
  mutate(scale_type = str_extract(fname, "^scale_[^_]+_?")) |>
  summarize(
    functions = n(),
    packages = n_distinct(package),
    .by = scale_type
  ) |>
  arrange(desc(functions))

sb <- scale_breakdown |> 
  mutate(label = ifelse(packages > 50 | functions > 50, scale_type, "")) |> 
  ggplot(aes(x = functions, y = packages, label = label)) +
  geom_point(size = 1.5, stroke = 0, color = "cornflowerblue") +
  geom_text(size = 3, nudge_x = -4, nudge_y = 2, hjust = 1) +
  scale_y_continuous(limits = c(0, 150)) +
  labs(x = "number of scale functions", y = "number of packages") +
  theme_minimal(12) +
  theme(panel.grid.minor = element_blank())

components_per_package <- combined_in_grammar |>
  filter(package != "ggplot2") |> 
  distinct(package, component) |>
  count(package, name = "components") |>
  arrange(desc(components))

cpp <- components_per_package |>
  count(components, name = "packages") |>
  ggplot(aes(x = factor(components), y = packages)) +
  geom_col(fill = "cornflowerblue") +
  scale_y_continuous(limits = c(0, 400)) +
  labs(x = "component types", y = "number of packages") +
  theme_minimal(12) +
  theme(panel.grid.minor = element_blank(),
        panel.grid.major.x = element_blank())

p <- sb + cpp

ggsave("figures/multiple-1.png", p, width = 9, height = 4, dpi = 192, bg = "white")
