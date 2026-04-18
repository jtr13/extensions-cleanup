# R/prepare_gallery_data.R
# ------------------------------------------------------------------------------
# Builds and saves gallery objects used by the Quarto documents.
# Run this when the gallery configuration changes or after prepare_cran_data.R.
#
# INPUT FILES
#   - data/cran_objects.RData (from prepare_cran_data.R)
#   - ggplot2 extensions gallery configuration (YAML from GitHub)
#
# OUTPUT
#   data/gal_objects.RData
#     gallery             package, url, on_cran, name_type, dep_type
#     in_grammar_gal_only package, fname, component (non-CRAN gallery packages)
# ------------------------------------------------------------------------------

library(tidyverse)
library(exttools)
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

all_gal <- tibble(
  package = map_chr(cfg[["widgets"]], \(x) x$name),
  url     = map_chr(cfg[["widgets"]], \(x) x$url)
) |>
  mutate(
    on_cran   = package %in% cran_on_crandate$Package,
    name_type = if_else(
      str_detect(package, "^[Gg][Gg]"),
      "starts with gg",
      "other names"
    )
  )

# fix URLs
all_gal$url[all_gal$package == "ggterror"]     <- "https://github.com/mivalek/ggterrorbar"
all_gal$url[all_gal$package == "ggasym"]       <- "https://jhrcook.github.io/ggasym/"
all_gal$url[all_gal$package == "ggautothemes"] <- "https://github.com/lukastay/ggautothemes"
all_gal$url[all_gal$package == "ggseas"]       <- "https://github.com/ellisp/ggseas/tree/master/pkg"
all_gal$url[all_gal$package == "econocharts"]  <- "https://github.com/R-CoderDotCom/econocharts"
all_gal$url[all_gal$package == "ichimoku"]     <- "https://github.com/shikokuchuo/ichimoku"
all_gal$url[all_gal$package == "ggfootball"]   <- "https://aymennasri.github.io/ggfootball/"

gal_on_cran <- all_gal |>
  filter(on_cran) |>
  mutate(dep_type = map_chr(package, which_dep_cran, cran_db = cran_on_crandate))

gal_not_cran <- all_gal |>
  filter(!on_cran) |>
  mutate(repo_url = github_pages_to_repo(url)) |>
  mutate(dep_type = map_chr(repo_url, which_dep_github)) |>
  select(package, repo_url, url, on_cran, name_type, dep_type)

# slow -- should change to caching NAMESPACE as with CRAN pkgs
in_grammar_gal_only <- map2(
  gal_not_cran$package,
  gal_not_cran$repo_url,
  get_components_github
) |>
  list_rbind() |>
  filter(component != "guide")

gallery <- rbind(gal_on_cran, gal_not_cran |> select(-repo_url))

# ------------------------------------------------------------------------------

save(gallery, in_grammar_gal_only, file = "data/gal_objects.RData")

message("Saved: data/gal_objects.RData")
