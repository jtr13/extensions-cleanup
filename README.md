# The ggplot2 extension ecosystem: code and data

Reproducible version of "The ggplot2 extension ecosystem: an overview for users and developers" (Zhang, Reynolds, and Robbins).

All scripts are run from the repository root.

## Article

`index.qmd` renders the article (PDF, Taylor & Francis template in `_extensions/`). It includes the pre-made figures in `figures/`.

## Figures

Each script reads the saved data and writes one figure to `figures/`.

| Figure | Script | Notes |
|---|---|---|
| `pre2016-1.png` | `R/fig_pre2016.R` | Slow: queries the CRAN archive and GitHub |
| `first-release-by-category-1.png` | `R/fig_first_release.R` | |
| `abstract-graphic-1.png` | `R/fig_abstract_graphic.R` | |
| `mosaic-1.png` | `R/fig_mosaic.R` | Also prints the counts used in the text |
| `components-1.png` | `R/fig_components.R` | |
| `multiple-1.png` | `R/fig_multiple.R` | |

Packages: tidyverse, patchwork, and [exttools](https://github.com/jtr13/exttools) (`remotes::install_github("jtr13/exttools")`).

## Data

The figures use the saved data below. To rebuild it, run the scripts in this order.

1. `R/create_in_grammar_cran.R` → `generated-data/in_grammar_cran_v<date>.csv`: grammatical components (`geom_*`, `stat_*`, `scale_*`, `coord_*`, `facet_*`, `theme_*`, `position_*`) exported by every CRAN package with a ggplot2 dependency. The article uses the 2026-01-25 snapshot.
2. `R/prepare_cran_data.R` → `data/cran_objects.RData` (`crandate`, `in_out_grammar`, `in_grammar_cran`). CRAN is pinned to the snapshot date with [Posit Package Manager](https://packagemanager.posit.co); first-release dates come from the current CRAN database and archive.
3. `R/prepare_gallery_data.R` → `data/gal_objects.RData` (`gallery`, `in_grammar_gal_only`) from the [ggplot2 extensions gallery](https://exts.ggplot2.tidyverse.org/gallery/).
4. `R/unclassified/` classifies the remaining CRAN packages for the mosaic (see the comments at the top of each script):
   - `sample_unclassified.R` → `generated-data/unclassified_all.csv`, `unclassified_sample.csv`
   - `run_all.sh` (uses `fetch.sh`, `classify.R`, `final.R`), then `combine.R` → `generated-data/unclassified_all_classified.csv`, `unclassified_all_counts.csv`
   - `compare.R` checks a re-run against the hand-classified 100-package sample (`unclassified_sample_classified.csv`)
   - `sample_category2.R` draws the 200-package sample; `plotfn_features.R` describes its plot functions

Reviewed by hand (not produced by a script):

- `generated-data/self_identified_classified.csv`: gallery and "gg"-named packages not found by the component search
- `generated-data/main_contribution_selfid.csv`: main contribution of the self-identified packages found by the search
- `generated-data/category2_sample_judged.csv`: judgments for the 200-package sample
- `generated-data/unclassified_sample_classified.csv`: the 100-package sample

Saved intermediate results for `R/fig_pre2016.R` (made by code that is commented out in the original analysis):

- `data/pre2016firstexport.csv`: first GitHub export of each pre-2016 component
- `data/commit_info_fname.csv`: first GitHub commit of each pre-2016 component

## License

MIT
