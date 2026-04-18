# ggplot2 Extension Ecosystem: Code and Data

Code and data accompanying the article "The ggplot2 extension ecosystem: an overview for users and developers" (Zhang, Reynolds, and Robbins).

## Repository structure

```
R/
  prepare_cran_data.R    # fetch and save CRAN-derived objects
  prepare_gallery_data.R # fetch and save gallery objects
  figures.R              # generate all article figures
data/
  cran_objects.RData     # processed CRAN data (crandate, in_out_grammar, in_grammar_cran, cran_db, archive_df)
  gal_objects.RData      # processed gallery data (gallery, in_grammar_gal_only)
  pre2016firstexport.csv # GitHub first export dates for pre-2016 packages
  commit_info_pkg.csv    # GitHub commit metadata by package
  commit_info_fname.csv  # GitHub commit metadata by function
  cran_out.csv           # pre-2016 out-of-grammar packages
  cran_out3.csv          # pre-2016 out-of-grammar packages (extended)
generated-data/
  in_grammar_cran_v2026_01_25.csv  # CRAN packages exporting grammatical components (snapshot 2026-01-25)
figures/                 # article figures (pre-generated)
```

## Reproducing the figures

The pre-generated figures are in `figures/`. To regenerate them from scratch:

1. **Install dependencies.** You will need the [`exttools`](https://github.com/jtr13/exttools) package in addition to the tidyverse.

2. **Regenerate the data** (only needed if you want to update to a newer CRAN snapshot):
   ```r
   source("R/prepare_cran_data.R")    # saves data/cran_objects.RData (~1 min)
   source("R/prepare_gallery_data.R") # saves data/gal_objects.RData
   ```
   To update to a new snapshot, add the new file to `generated-data/` and update `in_grammar_cran_file` in `prepare_cran_data.R`.

3. **Generate figures:**
   ```r
   source("R/figures.R")
   ```
   Most figures run in seconds. The pre-2016 figure makes GitHub API calls via `exttools` and can take several minutes.

## Data

The core input data (`generated-data/in_grammar_cran_v2026_01_25.csv`) was produced by scanning the NAMESPACE files of all CRAN packages with a ggplot2 dependency using `exttools::get_components_cran()`. It identifies packages that export grammatical components (`geom_*`, `stat_*`, `scale_*`, `coord_*`, `facet_*`, `theme_*`).

The snapshot date is encoded in the filename. CRAN package data is pinned to the same date via [Posit Package Manager](https://packagemanager.posit.co).
