# R/unclassified/sample_unclassified.R — run from the repo root.
# Rebuilds the 5,439 "unclassified" packages (R1-2): CRAN packages that import, depend on, or suggest
# ggplot2 but are not in the extension gallery, do not start with "gg"/"GG", and export no grammatical
# component. Draws the 100-package sample. Base R only.
# Output: generated-data/unclassified_all.csv, generated-data/unclassified_sample.csv (package, dep_type).
load("data/cran_objects.RData")  # in_out_grammar, in_grammar_cran, crandate
load("data/gal_objects.RData")   # gallery
deps <- in_out_grammar[!is.na(in_out_grammar$dep_type), ]
unclassified <- deps[!deps$package %in% gallery$package & !grepl("^[Gg][Gg]", deps$package) &
                     !deps$package %in% in_grammar_cran$package, ]
unclassified <- unclassified[order(unclassified$package), c("package", "dep_type")]
stopifnot(nrow(unclassified) == 5439)
set.seed(20260125)  # CRAN snapshot date
unclassified_sample <- unclassified[sort(sample(nrow(unclassified), 100)), ]
write.csv(unclassified_sample, "generated-data/unclassified_sample.csv", row.names = FALSE)
write.csv(unclassified, "generated-data/unclassified_all.csv", row.names = FALSE)
