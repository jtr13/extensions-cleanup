# R/unclassified/combine.R [WORK] — run from the repo root after run_all.sh.
# Stacks the batch results, swaps in the re-check (categories 3, 4 and packages that failed to download,
# re-run with retries: sh R/unclassified/run_all.sh 500 recheck_pkgs.txt recheck), and writes
#   generated-data/unclassified_all_classified.csv  and  generated-data/unclassified_all_counts.csv
work <- if (length(commandArgs(TRUE))) commandArgs(TRUE)[1] else "unclassified-work"
rd <- function(dir) { f <- sort(list.files(file.path(work, dir), "^batch_.*\\.csv$", full.names = TRUE))
  do.call(rbind, lapply(f, read.csv, stringsAsFactors = FALSE)) }
a <- rd("results"); stopifnot(nrow(a) == 5439, !anyDuplicated(a$package))
if (dir.exists(file.path(work, "recheck"))) { r <- rd("recheck"); a[match(r$package, a$package), ] <- r }
write.csv(a, "generated-data/unclassified_all_classified.csv", row.names = FALSE, na = "")
n <- as.vector(table(factor(a$category, 1:4)))
cnt <- data.frame(category = c(1:4, "not fetched"), n = c(n, sum(is.na(a$category))),
                  pct_of_classified = c(round(100 * n / sum(n), 1), NA))
write.csv(cnt, "generated-data/unclassified_all_counts.csv", row.names = FALSE, na = "")
print(cnt)
# Recheck list used on 2026-10-13: categories 3/4/NA from the first pass, plus FactoInvestigate and iwaqr
# (file names containing % failed to download before fetch.sh URL-encoded them).
