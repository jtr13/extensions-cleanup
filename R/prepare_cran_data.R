# Creates data/cran_objects.RData (takes about 1 minute)
#
# crandate
#
# in_out_grammar
#   - package
#   - dep_type    ("imports", "suggests", "depends", NA)
#   - first_release
#   
# in_grammar_cran
#   - package
#   - fname               (exported function name)
#   - component           (geom, stat, scale, coord, facet, theme, ...)
#   - first_release

library(tidyverse)
library(exttools)
library(lubridate)

in_grammar_cran_file <- "generated-data/in_grammar_cran_v2026_01_25.csv"

crandate <- stringr::str_extract(in_grammar_cran_file, "\\d{4}_\\d{2}_\\d{2}") |> 
  str_replace_all("_", "-")

in_grammar_cran <- read_csv(in_grammar_cran_file)

in_grammar_cran <- in_grammar_cran |> 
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


# create in_out_grammar (no longer read from a different file)
in_out_grammar <- tibble(package = unique(cran_on_crandate$Package)) |> 
  mutate(dep_type = which_dep_cran(package, cran_db = cran_on_crandate),
  )

cran_ext_pkgs <- in_out_grammar |>
  filter(!is.na(dep_type)) |> 
  rbind(tibble(package = "ggplot2", dep_type = NA))

# ---- First release dates -----------------------------------------------------

# need to use current hear because cran_on_crandate doesn't
# have Published [Date]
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

save(crandate, in_grammar_cran, in_out_grammar,
       file = "data/cran_objects.RData")
