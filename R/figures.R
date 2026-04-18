# R/figures.R
# Generates all figures used in the article.
# Run R/prepare_cran_data.R and R/prepare_gallery_data.R first to create
# data/cran_objects.RData and data/gal_objects.RData.
#
# Note: the pre-2016 figure (figure 5) makes network calls via exttools
# and can take several minutes to run. All other figures are fast.

library(tidyverse)
library(patchwork)
library(lubridate)
library(ggVennDiagram)
library(exttools)

dir.create("figures", showWarnings = FALSE)

load("data/cran_objects.RData")
load("data/gal_objects.RData")

theme_set(theme_minimal(14))

# ==============================================================================
# Figure 1: Venn diagram (venn-1.png)
# ==============================================================================

ggcrandeps <- in_out_grammar |>
  filter(!is.na(dep_type)) |>
  mutate(category = ifelse(package %in% in_grammar_cran$package, "in grammar", "other"))

gal_not_cran_rows <- gallery |>
  filter(!on_cran) |>
  mutate(category = ifelse(package %in% in_grammar_gal_only$package, "in grammar", "other")) |>
  select(package, category) |>
  mutate(cran = FALSE, gallery = TRUE)

all_pks <- ggcrandeps |>
  select(package, category) |>
  mutate(cran = TRUE, gallery = package %in% gallery$package) |>
  bind_rows(gal_not_cran_rows) |>
  mutate(starts_with_gg = str_detect(package, "^[Gg][Gg]"))

venn_list4 <- list(
  cran         = all_pks$package[all_pks$cran],
  in_grammar   = all_pks$package[all_pks$category == "in grammar"],
  starts_with_gg = all_pks$package[all_pks$starts_with_gg],
  gallery      = all_pks$package[all_pks$gallery]
)

set_totals  <- map(venn_list4, length) |> unlist()
before_space <- c("  ", "", "              ", "  ")
after_space  <- c("", "            ", "", "")

p_venn <- ggVennDiagram(
  venn_list4,
  category.names = paste0(names(venn_list4), "\n", before_space, "(", set_totals, ")", after_space),
  set_size  = 4,
  label     = "count",
  set_color = c("#59A14F", "#FDC301", "#E15759", "#4E79A7")
) +
  scale_fill_gradient2(low = "white", mid = "white", high = "grey80",
                       midpoint = 2000, guide = "none")

ggsave("figures/venn-1.png", p_venn, width = 6, height = 4)

# ==============================================================================
# Figure 2: Component counts (components-1.png)
# ==============================================================================

combined_in_grammar <- rbind(
  in_grammar_cran |> select(package, component, fname),
  in_grammar_gal_only
)

component_overview <- combined_in_grammar |>
  filter(package != "ggplot2") |>
  summarize(packages = n_distinct(package), functions = n(), .by = component) |>
  arrange(desc(functions))

ggplot2_component_overview <- combined_in_grammar |>
  filter(package == "ggplot2") |>
  summarize(packages = n_distinct(package), functions = n(), .by = component) |>
  arrange(desc(functions))

comp_order <- component_overview |> arrange(functions) |> pull(component)

p_comp1 <- component_overview |>
  ggplot(aes(x = functions, y = fct_relevel(component, comp_order))) +
  geom_col(fill = "cornflowerblue") +
  labs(title = "extension packages", x = "number of functions", y = NULL) +
  theme(plot.title = element_text(size = 12, hjust = .5))

p_comp2 <- ggplot2_component_overview |>
  ggplot(aes(x = functions, y = fct_relevel(component, comp_order))) +
  geom_col(fill = "cornflowerblue") +
  scale_x_continuous(limits = c(0, 500), breaks = c(0, 500)) +
  labs(title = "ggplot2", x = "number of functions", y = NULL) +
  theme_minimal(12) +
  theme(plot.title = element_text(size = 12, hjust = .5))

p_components <- p_comp1 + p_comp2 +
  plot_layout(widths = c(5, 1), axis_titles = "collect")

ggsave("figures/components-1.png", p_components, width = 9, height = 3)

# ==============================================================================
# Figure 3: Scale breakdown + components per package (multiple-1.png)
# ==============================================================================

scale_breakdown <- combined_in_grammar |>
  filter(component == "scale") |>
  mutate(scale_type = str_extract(fname, "^scale_[^_]+_?")) |>
  summarize(functions = n(), packages = n_distinct(package), .by = scale_type) |>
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

cpp <- combined_in_grammar |>
  filter(package != "ggplot2") |>
  distinct(package, component) |>
  count(package, name = "components") |>
  count(components, name = "packages") |>
  ggplot(aes(x = factor(components), y = packages)) +
  geom_col(fill = "cornflowerblue") +
  scale_y_continuous(limits = c(0, 400)) +
  labs(x = "component types", y = "number of packages") +
  theme_minimal(12) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank())

ggsave("figures/multiple-1.png", sb + cpp, width = 9)

# ==============================================================================
# Figure 4: First release by category (first-release-by-category-1.png)
# ==============================================================================

ggcrandeps_hist <- in_out_grammar |>
  filter(!is.na(dep_type) | package == "ggplot2") |>
  mutate(category = if_else(package %in% in_grammar_cran$package, "in grammar", "other"))

p_hist1 <- ggplot(ggcrandeps_hist, aes(x = year(first_release), fill = category)) +
  geom_bar(alpha = .75) +
  scale_fill_manual(values = c("#FDC301", "grey70")) +
  labs(
    title = "Packages with ggplot2 dependencies",
    x = "Year of first release on CRAN",
    y = "number of packages"
  ) +
  theme(
    legend.position = c(.25, .85),
    legend.title    = element_blank(),
    plot.title      = element_text(size = 12, hjust = .5)
  )

p_hist2 <- ggcrandeps_hist |>
  filter(category == "in grammar") |>
  ggplot(aes(x = year(first_release))) +
  geom_bar(fill = "#FDC301") +
  labs(title = "In grammar only", x = "Year of first release on CRAN", y = NULL) +
  theme(plot.title = element_text(size = 12, hjust = .5))

ggsave("figures/first-release-by-category-1.png",
       p_hist1 + p_hist2 + plot_layout(axis_titles = "collect"),
       width = 9, height = 3)

# ==============================================================================
# Figure 5: Pre-2016 packages (pre2016-1.png)
# Note: this section makes network calls via exttools and can take
# several minutes to run.
# ==============================================================================

cran_in <- in_grammar_cran |>
  filter(year(first_release) < 2016) |>
  rowwise() |>
  mutate(first_cran = get_first_export_cran(package, fname, date_only = TRUE)) |>
  ungroup()

cran_first_export_pre2016 <- cran_in |> filter(year(first_cran) < 2016)

gh_pre2016 <- read_csv("data/pre2016firstexport.csv") |>
  rename(first_gh = first_export)

pre2016 <- left_join(cran_first_export_pre2016, gh_pre2016) |>
  mutate(first_export = pmin(first_cran, first_gh, na.rm = TRUE))

commit_info_fname <- read_csv("data/commit_info_fname.csv")

pre2016 <- left_join(pre2016, commit_info_fname) |>
  rowwise() |>
  mutate(first_mention_cran = get_first_mention_cran(package, fname, date_only = TRUE)) |>
  mutate(first_all = pmin(first_export, first_commit, first_mention_cran, na.rm = TRUE)) |>
  ungroup() |>
  mutate(which_package = if_else(package %in% c("ggplot2", "ggthemes", "ggtern"), package, "other")) |>
  mutate(package = if_else(package == "RcmdrPlugin.KMggplot2", "Rcmdr..ggplot2", package))

plot_data <- pre2016 |> select(package, first_all, which_package)

# gallery packages not on CRAN that predate 2016
gal_not_cran_pre <- gallery |>
  filter(!on_cran) |>
  mutate(gh = map(url, extract_github_repo)) |>
  tidyr::unnest_wider(gh) |>
  mutate(first_repo_commit = pmap_vec(
    list(github_user, github_repo),
    get_first_repo_commit,
    date_only = TRUE,
    .ptype = as.Date(NA)
  ))

gal_only_pre <- gal_not_cran_pre |> filter(year(first_repo_commit) < 2016)

gal_only_pre_components <- map2(
  gal_only_pre$package,
  gal_only_pre$url,
  get_components_github
) |>
  list_rbind() |>
  left_join(gal_not_cran_pre) |>
  mutate(first_commit = pmap_vec(
    list(github_user, github_repo, fname),
    get_first_commit,
    date_only = TRUE,
    .ptype = as.Date(NA)
  )) |>
  filter(year(first_commit) < 2016)

plot_data2 <- rbind(
  plot_data,
  gal_only_pre_components |>
    select(package, first_all = first_commit) |>
    mutate(which_package = "other")
)

package_order <- plot_data2 |> count(package) |> arrange(n) |> pull(package)
plot_data2 <- plot_data2 |> mutate(package = factor(package, levels = package_order))

fourcolors <- c("#FDD84B", "#FF7071", "#F3B9FF", "#5196FC")

p4 <- plot_data2 |>
  mutate(which_package = fct_relevel(which_package, "ggthemes", after = 1)) |>
  ggplot(aes(x = factor(year(first_all)), fill = which_package)) +
  geom_bar(color = "grey50", width = 1, alpha = .5, position = position_stack(reverse = TRUE)) +
  scale_x_discrete() +
  scale_y_continuous(expand = c(0, 0)) +
  scale_fill_manual(values = fourcolors) +
  labs(x = NULL, y = NULL) +
  theme_minimal(14) +
  theme(
    panel.grid.major.x = element_blank(),
    legend.position    = "bottom",
    legend.title       = element_blank(),
    panel.grid.minor.y = element_blank()
  )

p4_other <- plot_data2 |>
  mutate(year = factor(year(first_all))) |>
  filter(which_package == "other") |>
  ggplot(aes(x = year, group = package, label = package)) +
  geom_bar(color = "grey50", fill = "#5196FC", width = 1, alpha = .5) +
  geom_text(color = "grey20", stat = "count",
            position = position_stack(vjust = 0.5), size = 3) +
  scale_x_discrete(drop = FALSE) +
  scale_y_continuous(expand = c(0, 0)) +
  labs(x = NULL, y = NULL) +
  guides(fill = "none") +
  theme_minimal(14) +
  theme(panel.grid.major.x = element_blank(), panel.grid.minor.y = element_blank())

ggsave("figures/pre2016-1.png", p4 / p4_other + plot_layout(heights = c(2.5, 4.5)),
       width = 10, height = 7)

# ==============================================================================
# Figure 6: Component counts by year (abstract-graphic-1.png)
# ==============================================================================

igas <- in_grammar_cran |>
  distinct(package, first_release, component) |>
  mutate(
    component  = fct_infreq(component),
    year       = year(first_release),
    year_color = if_else(year < 2016, "pre-2015", "post-2015")
  )

p_igas <- igas |>
  ggplot(aes(x = year(first_release), fill = year_color)) +
  geom_bar() +
  geom_vline(xintercept = 2015.5, linetype = "dashed") +
  labs(x = NULL) +
  scale_y_continuous(expand = expansion(add = c(0, 10))) +
  scale_fill_manual(values = c("#E7B76D", "#DB8E6A"),
                    guide = guide_legend(reverse = TRUE)) +
  theme_minimal(14) +
  theme(legend.title = element_blank(), legend.position = "bottom",
        aspect.ratio = 0.6) +
  facet_wrap(vars(component), nrow = 2, axes = "all")

ggsave("figures/abstract-graphic-1.png", p_igas, width = 10, height = 6)
