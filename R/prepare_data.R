# R/prepare_data.R
# ------------------------------------------------------------------------------
# takes about 1 minute or so
# Data preparation for ggplot2 extension package analysis
#
# PURPOSE
#   Deterministic data construction only. Intended to be sourced from a cached
#   Quarto chunk. No plotting, no file output, no side effects beyond objects
#   created in the R session.
#
# INPUT FILES
#   - data/in_grammar_cran.csv
#   - CRAN package database (snapshot by date)
#   - ggplot2 extensions gallery configuration (YAML)
#
# KEY OUTPUT OBJECTS AND COLUMNS
#
# cran_objects.RData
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
#
# gal_objects.RData
#
# all_gal
# 
# in_grammar_gal_only
# 
# gal_on_cran / gal_not_cran / all_gal
#   - package
#   - url
#   - on_cran
#   - name_type           ("starts with gg" | "other names")
#   - dep_type
#
#
# ------------------------------------------------------------------------------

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

# save(crandate, in_grammar_cran, in_out_grammar,
#        file = "data/cran_objects.RData")


# ---- Gallery data ------------------------------------------------------------

library(tidyverse)
library(exttools)
library(lubridate)
library(yaml)

load("data/cran_objects.RData")

pkg_url <- url(
  paste0(
    "https://packagemanager.posit.co/cran/",
    crandate,
    "/src/contrib/PACKAGES"
  )
)

cran_on_crandate <- read.dcf(pkg_url) |> as.data.frame()

close(pkg_url)

cfg <- yaml.load(
  readLines(
    "https://raw.githubusercontent.com/ggplot2-exts/gallery/refs/heads/gh-pages/_config.yml"
  )
)

widgets <- cfg[["widgets"]]

all_gal <- tibble(
  package = map_chr(widgets, \(x) x$name),
  url     = map_chr(widgets, \(x) x$url)
) |>
  mutate(
    on_cran = package %in% cran_on_crandate$Package,
    name_type = if_else(
      str_detect(package, "^[Gg][Gg]"),
      "starts with gg",
      "other names"
    )
  )

# fix URLs

# submitted PR for this one 
all_gal$url[all_gal$package == "ggterror"] <- "https://github.com/mivalek/ggterrorbar"

all_gal$url[all_gal$package == "ggasym"] <- "https://jhrcook.github.io/ggasym/"

all_gal$url[all_gal$package == "ggautothemes"] <- "https://github.com/lukastay/ggautothemes"

# clean up
all_gal$url[all_gal$package == "ggseas"] <- "https://github.com/ellisp/ggseas/tree/master/pkg"

all_gal$url[all_gal$package == "econocharts"] <- "https://github.com/R-CoderDotCom/econocharts"

all_gal$url[all_gal$package == "ichimoku"] <- "https://github.com/shikokuchuo/ichimoku"

all_gal$url[all_gal$package == "ggfootball"] <- "https://aymennasri.github.io/ggfootball/"

gal_on_cran <- all_gal |>
  filter(on_cran) |>
  mutate(
    dep_type = map_chr(package, which_dep_cran, cran_db = cran_on_crandate)
  )

gal_not_cran <- all_gal |>
  filter(!on_cran) |>
  mutate(repo_url = github_pages_to_repo(url)) |> 
  mutate(dep_type = map_chr(repo_url, which_dep_github)) |> 
  select(package, repo_url, url, on_cran, name_type, dep_type)

# slow part -- should change to caching NAMESPACE as with CRAN pkgs  
in_grammar_gal_only <- map2(gal_not_cran$package, gal_not_cran$repo_url, get_components_github) |>
  list_rbind()

in_grammar_gal_only <- in_grammar_gal_only |> 
  filter(component != "guide")

gallery <- rbind(gal_on_cran, gal_not_cran |> select(-repo_url))

# save(gallery, in_grammar_gal_only, file = "data/gal_objects.RData")

 