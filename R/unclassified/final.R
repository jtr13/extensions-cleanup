# R/unclassified/final.R — called by run_all.sh. Assigns the category (lowest criterion met) and writes notes.
# Rscript final.R RAW_CSV OUT_CSV SKIP_DOCS(0/1)
args <- commandArgs(TRUE); skip <- args[3] == "1"
d <- read.csv(args[1], stringsAsFactors = FALSE)
u <- read.csv("generated-data/unclassified_all.csv")
d$dep_type <- u$dep_type[match(d$package, u$package)]
# help pages and vignettes were not downloaded for packages already meeting 1 or 2: a FALSE there means "not checked"
if (skip) d$c3[(d$c1 | d$c2) & !d$c3] <- NA
d$category <- ifelse(d$c1, 1, ifelse(d$c2, 2, ifelse(d$c3 %in% TRUE, 3, 4)))
d$category[!d$on_mirror] <- NA
# automatic notes
auto <- character(nrow(d))
add <- function(i, txt) { if (length(txt) > 1) txt <- txt[which(i)]; i <- which(i); auto[i] <<- ifelse(nzchar(auto[i]), paste(auto[i], txt), txt) }
d$error[is.na(d$error)] <- ""
add(d$error != "", paste0("Classifier error: ", d$error))
add(!d$on_mirror, "Not found on the CRAN GitHub mirror.")
add(d$c1 & !grepl("[exported]", d$components, fixed = TRUE), "Components are internal (not exported).")
add(d$c2 & d$shiny_only, "ggplot() is called only inside a Shiny app.")
add(d$c2 & !d$shiny_only & d$plot_functions == "", "ggplot() is called only by internal functions.")
add(d$inlinedocs_ggplot & !d$c2, "ggplot() appears only in inlinedocs example code in R/ (ex = function() {...}).")
add(!d$c2 & d$other_constructors != "", paste0("Builds plots with ", d$other_constructors, "(), not ggplot()."))
add(!d$c1 & !d$c2 & d$app_ggplot, "A Shiny app in inst/ calls ggplot().")
add(d$on_mirror & d$category %in% 4 & d$other_constructors == "" & d$other_ggplot2_calls == "" & !d$app_ggplot,
    "No use of ggplot2 found in R code, help examples, vignettes, README or demos.")
# hand-written notes from the 100-package sample take precedence
hand <- read.csv("generated-data/unclassified_sample_classified.csv", stringsAsFactors = FALSE)
hand <- hand[hand$notes != "", ]
d$notes <- auto; i <- match(hand$package, d$package); d$notes[i[!is.na(i)]] <- hand$notes[!is.na(i)]
out <- data.frame(package = d$package, dep_type = d$dep_type, category = d$category,
  creates_components = d$c1, calls_ggplot = d$c2, ggplot2_in_examples = d$c3,
  components = d$components, exported_plot_functions = d$plot_functions,
  internal_ggplot_functions = d$internal_ggplot, example_sources = d$example_sources,
  other_constructors = d$other_constructors, shiny_only = d$shiny_only, notes = d$notes)
write.csv(out, args[2], row.names = FALSE, na = "")
