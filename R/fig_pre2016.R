# Components added before 2016, by year (figures/pre2016-1.png)
# From preggproto.qmd. Slow: looks up NAMESPACE histories in the CRAN archive and commits on GitHub.

library(tidyverse)
library(exttools)
options(repos = c(CRAN = "https://cloud.r-project.org"))
load(file = "data/cran_objects.RData")
load(file = "data/gal_objects.RData")
library(patchwork)

# ---- CRAN packages: first CRAN export of each component ----

cran_in <- in_grammar_cran |> 
  filter(year(first_release) < 2016)

cran_in <- cran_in |> 
  rowwise() |> 
  mutate(first_cran = get_first_export_cran(package, fname,
                                            date_only = TRUE)) |> 
  ungroup()

cran_first_export_pre2016 <- cran_in |> filter(year(first_cran) < 2016)

# ---- add first GitHub export (data/pre2016firstexport.csv) ----

# all in grammar components from CRAN whose package first release
# was before 2016 and found GitHub username, repo
gh_pre2016 <- read_csv("data/pre2016firstexport.csv") |> 
  rename(first_gh = first_export)
# take cran first exports before 2016 and add github first exports
pre2016 <- left_join(cran_first_export_pre2016, gh_pre2016) |> 
  mutate(first_export = pmin(first_cran, first_gh, na.rm = TRUE))

# ---- add first commit and first mention on CRAN ----

commit_info_fname <- read_csv("data/commit_info_fname.csv")

pre2016 <- left_join(pre2016, commit_info_fname) |> 
  rowwise() |> 
  mutate(first_mention_cran = get_first_mention_cran(package, fname, date_only = TRUE)) |> 
  mutate(first_all = pmin(first_export, first_commit, first_mention_cran, na.rm = TRUE)) |> 
  ungroup()

pre2016 <- pre2016 |> 
  mutate(which_package = if_else(package %in% c("ggplot2", "ggthemes", "ggtern"), package, "other"))

pre2016 <- pre2016 |> 
  mutate(package = if_else(package == "RcmdrPlugin.KMggplot2", "Rcmdr..ggplot2", package))

package_order <- pre2016 |> group_by(package) |> 
  count() |> arrange(n) |> pull(package)


pre2016 <-  pre2016 |> 
  mutate(package = factor(package, levels = package_order))

# ---- gallery packages not on CRAN ----

gal_not_cran <- gallery |> filter(!on_cran) |> 
  mutate(
    gh = map(url, extract_github_repo)
  ) |>
  tidyr::unnest_wider(gh) |> 
  mutate(first_repo_commit = pmap_vec(list(github_user, github_repo), get_first_repo_commit, date_only = TRUE, .ptype = as.Date(NA)))

gal_only_pre <- gal_not_cran |> filter(year(first_repo_commit) < 2016)

gal_only_pre_components <- map2(gal_only_pre$package, gal_only_pre$url, get_components_github, date = crandate) |> list_rbind() |> left_join(gal_not_cran) |> 
    mutate(first_commit = pmap_vec(list(github_user, github_repo, fname), get_first_commit, date_only = TRUE, .ptype = as.Date(NA))) |> 
  filter(year(first_commit) < 2016)

# ---- plot ----

fourcolors <- c("#FDD84B", "#FF7071", "#F3B9FF","#5196FC")

plot_data <- pre2016 |> 
  select(package, first_all, which_package)

plot_data2 <-  
  rbind(plot_data, gal_only_pre_components |> select(package, first_all = first_commit) |> 
          mutate(which_package = "other"))

package_order <- plot_data2 |> group_by(package) |> 
  count() |> arrange(n) |> pull(package)


plot_data2 <-  plot_data2 |> 
  mutate(package = factor(package, levels = package_order))


p4 <- plot_data2 |>
    mutate(which_package = fct_relevel(which_package, "ggthemes", after = 1)) |> 
  ggplot(aes(x = factor(year(first_all)), fill = which_package)) +
  geom_bar(color = "grey50", width = 1, alpha = .5, 
           position = position_stack(reverse = TRUE)) +
  scale_x_discrete() +
  scale_y_continuous(expand = c(0,0)) +
  scale_fill_manual(values = fourcolors) +
  labs(x = NULL, y = "Number of components") +
  theme_minimal(14) +
  theme(panel.grid.major.x = element_blank(),
        legend.position = "bottom",
        legend.title = element_blank(),
        panel.grid.minor.y = element_blank())

other <- 
plot_data2 |>
  mutate(year = factor(year(first_all))) |> 
  filter(which_package == "other") |> 
  ggplot(aes(x = year, group = package,
            label = package)) +
  geom_bar(color = "grey50", fill = "#5196FC", width = 1, alpha = .5) +
  geom_text(color = "grey20", stat = "count", position = position_stack(vjust = 0.5), size = 3) +
  scale_x_discrete(drop = FALSE) +
  scale_y_continuous(expand = c(0,0)) +
  labs(x = NULL, y = "Number of components") +
  guides(fill = "none") +
  theme_minimal(14) +
  theme(panel.grid.major.x = element_blank(),
        panel.grid.minor.y = element_blank())

p <- p4 / other + plot_layout(heights = c(2.5, 4.5))

ggsave("figures/pre2016-1.png", p, width = 10, height = 7, dpi = 192, bg = "white")
