# Creates generated-data/in_grammar_cran_<date>.csv: grammatical components exported by every
# CRAN package with a ggplot2 dependency (plus ggplot2 itself), from the current CRAN.

library(tidyverse)
library(exttools) 

cran_db <- tools::CRAN_package_db()

imports_depends_suggests <- data.frame(
  package = cran_db$Package,
  dep_type = map(cran_db$Package, which_dep_cran, cran_db) |>
    unlist()
)

packages_to_check <- imports_depends_suggests |>
  filter(!is.na(dep_type)) |>
  pull(package)

# Manually add ggplot2
packages_to_check <-sort(c("ggplot2", packages_to_check))


in_grammar_cran <- map(packages_to_check, get_components_cran, cran_db) |>
  list_rbind()

in_grammar_cran <- left_join(in_grammar_cran, imports_depends_suggests)

write_csv(in_grammar_cran, paste0("generated-data/in_grammar_cran_v", format(Sys.Date(), "%Y_%m_%d"), ".csv"))
