# R/unclassified/sample_category2.R — run from the repo root.
# Draws the 200-package random sample of category 2 (defines functions that call ggplot()) used to judge whether
# those functions are for user data or only for the package's own results. Writes c2s_pkgs.txt.
d <- read.csv("generated-data/unclassified_all_classified.csv")
set.seed(20261013)
writeLines(sort(sample(d$package[d$category %in% 2], 200)), "c2s_pkgs.txt")
