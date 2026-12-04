# R/unclassified/compare.R OUT_CSV — checks a re-run of the 100-package sample against generated-data/unclassified_sample_classified.csv
# To re-check the sample: sh R/unclassified/fetch.sh sample_pkgs.txt pk all; Rscript R/unclassified/classify.R sample_pkgs.txt pk raw.csv;
#   Rscript R/unclassified/final.R raw.csv check.csv 0; Rscript R/unclassified/compare.R check.csv  (sample_pkgs.txt = packages in unclassified_sample.csv)
a <- read.csv("generated-data/unclassified_sample_classified.csv", stringsAsFactors = FALSE)
b <- read.csv(commandArgs(TRUE)[1], stringsAsFactors = FALSE); b <- b[match(a$package, b$package), ]
for (v in c("category","creates_components","calls_ggplot","ggplot2_in_examples","exported_plot_functions","internal_ggplot_functions","example_sources")) {
  x <- as.character(a[[v]]); y <- as.character(b[[v]]); x[is.na(x)] <- ""; y[is.na(y)] <- ""
  bad <- which(x != y); cat(v, ": ", length(bad), " differ\n", sep = "")
  for (k in head(bad, 10)) cat("   ", a$package[k], " | ref: ", x[k], " | new: ", y[k], "\n", sep = "")
}
cat("components nonempty differ:", sum((a$components != "") != (b$components != "")), "\n")
print(table(ref = a$category, new = b$category))
