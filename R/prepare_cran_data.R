# R/prepare_cran_data.R
# ------------------------------------------------------------------------------
# Builds and saves CRAN-derived objects used by the Quarto documents.
# Run this when the generated-data/ input file changes.
#
# To update to a new snapshot:
#   1. Add the new file to generated-data/
#   2. Update `in_grammar_cran_file` below
#   3. Source this script
#
# INPUT FILES
#   - generated-data/in_grammar_cran_v<date>.csv
#   - CRAN package database (snapshot by date via packagemanager.posit.co)
#
# OUTPUT
#   data/cran_objects.RData
#     crandate        "YYYY-MM-DD" string derived from in_grammar_cran filename
#     in_out_grammar  package, dep_type, first_release
#     in_grammar_cran package, fname, component, first_release
#     cran_db         full CRAN package database (tools::CRAN_package_db())
#     archive_df      historical CRAN archive metadata
# ------------------------------------------------------------------------------

library(tidyverse)
library(exttools)

in_grammar_cran_file <- "generated-data/in_grammar_cran_v2026_01_25.csv"

crandate <- str_extract(in_grammar_cran_file, "\\d{4}_\\d{2}_\\d{2}") |>
  str_replace_all("_", "-")

in_grammar_cran <- read_csv(in_grammar_cran_file) |>
  filter(component != "guide")

pkg_url <- url(
  paste0(
    "https://packagemanager.posit.co/cran/",
    crandate,
    "/src/contrib/PACKAGES"
  )
)
cran_on_crandate <- read.dcf(pkg_url) |> as.data.frame()
close(pkg_url)

in_out_grammar <- tibble(package = unique(cran_on_crandate$Package)) |>
  mutate(dep_type = which_dep_cran(package, cran_db = cran_on_crandate))

cran_ext_pkgs <- in_out_grammar |>
  filter(!is.na(dep_type)) |>
  rbind(tibble(package = "ggplot2", dep_type = NA))

# ---- First release dates -----------------------------------------------------

# need current cran_db here because cran_on_crandate doesn't have Published [Date]
archive_df <- build_archive_df()
cran_db <- tools::CRAN_package_db()

first_release <- map(
  cran_ext_pkgs$package,
  get_first_release,
  cran_package_db = cran_db,
  archive_df = archive_df,
  .progress = TRUE
) |>
  list_rbind()

in_grammar_cran <- in_grammar_cran |>
  left_join(first_release, by = "package")

in_out_grammar <- in_out_grammar |>
  left_join(first_release, by = "package")

# ------------------------------------------------------------------------------

save(crandate, in_out_grammar, in_grammar_cran, cran_db, archive_df,
     file = "data/cran_objects.RData")

message("Saved: data/cran_objects.RData")
