# R/unclassified/plotfn_features.R PKGS_TXT PK_DIR OUT_CSV — run from the repo root.
# For each exported function that reaches ggplot() (category 2), records its arguments and whether it looks like it
# takes user data: a data-like first-class argument (data, df, ...) plus column mapping (tidy eval, .data, {{ }},
# aes_string, or data[[arg]]), and whether it is a plot/autoplot/print method for a class the package defines.
# Used for the category-2 sample (sample_category2.R); the A/B/C judgments themselves were made by hand.
# Setup: Rscript R/unclassified/sample_category2.R; sh R/unclassified/fetch.sh c2s_pkgs.txt c2s_pk code
# Rscript classify.R PKGS_TXT PK_DIR OUT_CSV
suppressMessages(library(tools))
args <- commandArgs(TRUE); pkgs <- readLines(args[1]); PK <- args[2]; OUT <- args[3]
shiny_fns <- c("renderPlot", "renderCachedPlot", "renderPlotly", "shinyApp", "shinyServer", "moduleServer")
fname <- function(cl) { h <- cl[[1]]; if (is.symbol(h)) as.character(h) else if (is.call(h) && is.symbol(h[[1]]) && as.character(h[[1]]) %in% c("::",":::") && length(h) == 3) as.character(h[[3]]) else "" }
inl_ex <- FALSE
# apply f(call, in_shiny) to every call in e; drops inlinedocs example code (structure(function..., ex = function() {...}))
walk_calls <- function(e, f, sh = FALSE) {
  if (is.call(e)) {
    n <- fname(e)
    if (n == "structure" && !is.null(names(e)) && "ex" %in% names(e)) {
      if (any(c("ggplot", "qplot") %in% all.names(e[["ex"]]))) inl_ex <<- TRUE
      e <- e[names(e) != "ex"]
    }
    sh <- sh || n %in% shiny_fns || (n == "function" && all(c("input", "output") %in% names(e[[2]])))
    f(e, sh); for (a in as.list(e)[-1]) if (!missing(a)) walk_calls(a, f, sh); walk_calls(e[[1]], f, sh)
  } else if (is.expression(e) || is.list(e) || is.pairlist(e)) for (a in as.list(e)) if (!missing(a)) walk_calls(a, f, sh)
}
constructors <- c("ggraph","ggtree","ggscatter","ggboxplot","ggbarplot","ggline","ggarrange","ggpairs","ggcorr","ggsurvplot","plotdap","ggmap","ggdag","ggMarginal","wrap_plots","plot_grid","ggplotly","ggpar","ggvenn","ggseqplot","visOmopResults","plotIncidence","autoplot")
res <- list()
classify_one <- function(p) {
  inl_ex <<- FALSE
  have <- file.exists(file.path(PK, p, "DESCRIPTION"))
  ns <- tryCatch(parseNamespaceFile(p, PK), error = function(e) NULL)
  files <- list.files(file.path(PK, p, "R"), full.names = TRUE); files <- files[!dir.exists(files)]
  defs <- list()
  add_def <- function(nm, val) defs[[nm]] <<- c(defs[[nm]], list(val))
  for (f in files) {
    ex <- tryCatch(parse(f, keep.source = FALSE, encoding = "UTF-8"), error = function(e) tryCatch(parse(f, keep.source = FALSE, encoding = "latin1"), error = function(e) NULL))
    for (e in ex) {
      if (is.call(e) && fname(e) %in% c("<-", "=", "<<-") && length(e) == 3) {
        lhs <- e[[2]]; nm <- if (is.symbol(lhs) || is.character(lhs)) as.character(lhs) else paste(deparse(lhs), collapse = "")
        add_def(nm, e[[3]])
      } else if (is.call(e) && fname(e) %in% c("setMethod", "setGeneric", "setClass", "setRefClass")) {
        g <- tryCatch(as.character(e[[2]]), error = function(x) "?")
        add_def(paste0("S4:", fname(e), ":", g[1], ":", if (length(e) >= 3) paste(deparse(e[[3]]), collapse = "") else length(defs)), e)
      } else add_def(paste0(".toplevel", length(defs)), e)
    }
  }
  dn <- as.character(names(defs))
  info <- lapply(defs, function(vs) {
    calls <- character(); comps <- character(); gg_ns <- FALSE
    for (v in vs) walk_calls(v, function(cl, sh) {
      n <- fname(cl); calls <<- c(calls, n)
      if (n %in% c("ggplot", "qplot") && !sh) gg_ns <<- TRUE
      if (n == "ggproto") {
        a <- as.list(cl)[-1]; cls <- if (length(a) && is.character(a[[1]])) a[[1]] else "?"
        par <- if (length(a) >= 2 && (is.symbol(a[[2]]) || is.call(a[[2]]))) paste(deparse(a[[2]]), collapse = "") else ""
        comps <<- c(comps, paste0("ggproto ", cls, if (nzchar(par)) paste0(" (", par, ")") else ""))
      }
      if (n %in% c("continuous_scale", "discrete_scale", "binned_scale")) comps <<- c(comps, n)
      if (n == "layer") comps <<- c(comps, "layer")
    })
    list(calls = unique(calls), comps = unique(comps), gg_ns = gg_ns, syms = unique(unlist(lapply(vs, all.names))))
  })
  exps <- ns$exports; pats <- ns$exportPatterns
  s3 <- if (!is.null(ns$S3methods) && nrow(ns$S3methods)) ns$S3methods else matrix(character(), 0, 4)
  s3fn <- if (nrow(s3)) ifelse(is.na(s3[, 3]), paste(s3[, 1], s3[, 2], sep = "."), s3[, 3]) else character()
  s4gen <- c(ns$exportMethods, exps)
  is_exp <- function(nm) nm %in% c(exps, s3fn) || any(vapply(pats, function(pt) grepl(pt, nm), logical(1))) ||
    (startsWith(nm, "S4:setMethod:") && strsplit(nm, ":")[[1]][3] %in% s4gen) || (startsWith(nm, "S4:setRefClass") || startsWith(nm, "S4:setClass"))
  calls_gg <- vapply(info, function(i) any(c("ggplot", "qplot") %in% i$calls), logical(1))
  gg_nonshiny <- vapply(info, function(i) i$gg_ns, logical(1))
  reach <- calls_gg
  repeat { new <- vapply(seq_along(info), function(k) reach[k] || any(reach[dn %in% info[[k]]$syms & dn != dn[k]]), logical(1)); if (all(new == reach)) break; reach <- new }
  names(reach) <- dn
  exported <- vapply(dn, is_exp, logical(1))
  plotfns <- dn[reach & exported & !startsWith(dn, ".toplevel")]

  base_cls <- c("default","data.frame","numeric","matrix","formula","list","character","factor","table","integer","double","logical","array","ts","lm","glm","tbl_df","tbl","data.table","sf","Date","POSIXct","dist","hclust","density","prcomp","table")
  feats <- lapply(plotfns, function(fn) {
    vs <- defs[[fn]]; v <- vs[[length(vs)]]
    fm <- if (is.call(v) && identical(v[[1]], as.name("function"))) names(v[[2]]) else character()
    an <- all.names(v)
    tidy <- any(c("enquo","enquos","ensym","ensyms","aes_string","aes_","sym","syms","!!","!!!","as.name","as.symbol","quo_name","as_label","enexpr","substitute","deparse","quo","vars") %in% an)
    # {{ arg }} embrace
    emb <- FALSE; walk_calls(v, function(cl, sh) { if (identical(cl[[1]], as.name("{")) && length(cl) == 2 && is.call(cl[[2]]) && identical(cl[[2]][[1]], as.name("{"))) emb <<- TRUE })
    dotdata <- ".data" %in% an
    # string column args used to index a data argument: data[[arg]], df[, arg], data[arg]
    colidx <- FALSE
    walk_calls(v, function(cl, sh) { n <- fname(cl); if (n %in% c("[[", "[", "$") && length(cl) >= 3) { a <- unlist(lapply(as.list(cl)[-(1:2)], function(z) if (is.symbol(z)) as.character(z) else character())); if (any(a %in% fm) && is.symbol(cl[[2]]) && as.character(cl[[2]]) %in% fm) colidx <<- TRUE } })
    datarg <- any(tolower(fm) %in% c("data","df","dat",".data","dataset","d","x_data","tbl","table","dataframe","data_frame","mydata","input_data","df_in","df_input"))
    m <- regmatches(fn, regexec("^(plot|autoplot|print|ggplot|fortify|summary|visualize|visualise|graph)\\.(.+)$", fn))[[1]]
    s3cls <- if (length(m)) m[3] else ""
    data.frame(fn = fn, nargs = length(fm), first = if (length(fm)) fm[1] else "", datarg = datarg, tidy = tidy || emb || dotdata, colidx = colidx,
      s3 = nzchar(s3cls), s3_base = s3cls %in% base_cls, args = paste(head(fm, 8), collapse = ","))
  })
  f <- do.call(rbind, feats)
  if (is.null(f)) f <- data.frame(fn=character(), nargs=integer(), first=character(), datarg=logical(), tidy=logical(), colidx=logical(), s3=logical(), s3_base=logical(), args=character())
  f$package <- rep(p, nrow(f)); f
}
res <- lapply(pkgs, function(p) tryCatch(classify_one(p), error = function(e) { message(p, ": ", conditionMessage(e)); NULL }))
df <- do.call(rbind, res); write.csv(df, OUT, row.names = FALSE)
