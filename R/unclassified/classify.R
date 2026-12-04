# R/unclassified/classify.R — called by run_all.sh. Criteria 1-3 flags per package from its R code, help pages, vignettes, README, demos.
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
  comp <- character()
  for (k in seq_along(info)) {
    cs <- info[[k]]$comps
    if (length(cs)) comp <- c(comp, paste0(sub("^S4:.*", "(S4)", dn[k]), if (exported[k]) " [exported]" else "", ": ", paste(cs, collapse = ", ")))
  }
  vocab <- c("theme","%+replace%","rel","unit","margin","+","c","list","function","{","(","<-","=","if","return","structure","modifyList","paste0","!","is.null","missing","$","::","calc_element","","-","*","/","ifelse","match.arg")
  for (k in seq_along(info)) {
    cl <- info[[k]]$calls
    rest <- cl[!(cl %in% vocab | startsWith(cl, "theme_") | startsWith(cl, "element_"))]
    if ("theme" %in% cl && any(startsWith(cl, "theme_") | cl == "%+replace%") && !length(rest) && !startsWith(dn[k], ".toplevel"))
      comp <- c(comp, paste0(dn[k], if (exported[k]) " [exported]" else "", ": complete theme"))
  }
  gadd <- s3fn[startsWith(s3fn, "ggplot_add.") | startsWith(s3fn, "autolayer.")]
  if (length(gadd)) comp <- c(comp, paste0(gadd, " [exported]: ", sub("\\..*", "", gadd), " method"))
  own <- dn
  pat <- "library\\(\\s*[\"']?ggplot2|require(Namespace)?\\(\\s*[\"']?ggplot2|ggplot2::|\\bggplot\\s*\\(|\\bqplot\\s*\\(|\\bgeom_[a-z_]+\\s*\\(|\\bstat_[a-z_]+\\s*\\(|\\bfacet_(wrap|grid)\\s*\\(|\\bggtitle\\s*\\(|\\+\\s*(labs|theme|xlab|ylab|coord_[a-z]+|scale_[a-z_]+)\\s*\\(|\\bggsave\\s*\\("
  hit <- function(txt) { if (!length(txt)) return(FALSE); m <- regmatches(txt, gregexpr(pat, txt, perl = TRUE)); m <- unlist(m)
    fn <- sub("^\\+\\s*", "", sub("\\s*\\($", "", m)); any(!(fn %in% own) | grepl("ggplot2", m)) }
  rl <- function(f) suppressWarnings(tryCatch(readLines(f, warn = FALSE), error = function(e) character()))
  src <- character(); ex_rd <- character()
  rds <- list.files(file.path(PK, p, "man"), pattern = "\\.Rd$", full.names = TRUE)
  for (rd in rds) {
    tf <- tempfile(); ok <- tryCatch({ Rd2ex(parse_Rd(rd), tf, commentDontrun = FALSE, commentDonttest = FALSE); TRUE }, error = function(e) FALSE, warning = function(w) TRUE)
    if (ok && file.exists(tf) && hit(rl(tf))) ex_rd <- c(ex_rd, sub("\\.Rd$", "", basename(rd)))
    unlink(tf)
  }
  if (length(ex_rd)) src <- c(src, paste0("help examples (", paste(head(ex_rd, 4), collapse = ", "), if (length(ex_rd) > 4) ", ...", ")"))
  vig <- list.files(file.path(PK, p, c("inst/doc", "vignettes")), pattern = "\\.(R|Rmd|qmd|Rnw)$", full.names = TRUE, recursive = TRUE)
  vh <- unique(sub("\\.(R|Rmd|qmd|Rnw)$", "", basename(Filter(function(f) hit(rl(f)), vig))))
  if (length(vh)) src <- c(src, paste0("vignettes (", paste(head(vh, 3), collapse = ", "), if (length(vh) > 3) ", ...", ")"))
  rm <- file.path(PK, p, "README.md"); if (file.exists(rm) && hit(rl(rm))) src <- c(src, "README")
  dm <- list.files(file.path(PK, p, "demo"), full.names = TRUE); if (length(dm) && any(vapply(dm, function(f) hit(rl(f)), TRUE))) src <- c(src, "demo")
  allcalls <- unique(unlist(lapply(info, `[[`, "calls")))
  app <- list.files(file.path(PK, p, "inst"), pattern = "\\.R$", full.names = TRUE, recursive = TRUE)
  app <- app[!grepl("inst/doc", app)]
  apphit <- length(app) > 0 && any(vapply(app, function(f) any(grepl("ggplot\\s*\\(", rl(f))), TRUE))
  list(package = p, error = "", on_mirror = have, n_rd = length(rds),
    c1 = length(comp) > 0, c2 = any(calls_gg), c3 = length(src) > 0,
    shiny_only = any(calls_gg) && !any(gg_nonshiny), inlinedocs_ggplot = inl_ex,
    components = paste(unique(comp), collapse = "; "),
    plot_functions = paste(head(sort(unique(plotfns)), 12), collapse = ", "),
    n_plot_functions = length(unique(plotfns)),
    example_sources = paste(src, collapse = "; "),
    internal_ggplot = paste(head(setdiff(dn[calls_gg], plotfns), 6), collapse = ", "),
    other_constructors = paste(intersect(allcalls, constructors), collapse = ", "),
    other_ggplot2_calls = paste(head(intersect(allcalls, c("ggsave","theme","aes","ggplotGrob","ggplot_build","ggplotly","labs","element_text")), 6), collapse = ", "),
    app_ggplot = apphit)
}
for (p in pkgs) res[[p]] <- tryCatch(classify_one(p), error = function(e) list(package = p, error = conditionMessage(e)))
cols <- names(Filter(function(r) is.null(r$error) || r$error == "", res)[[1]])
res <- lapply(res, function(r) { for (cn in setdiff(cols, names(r))) r[[cn]] <- NA; r[cols] })
df <- do.call(rbind, lapply(res, as.data.frame))
write.csv(df, OUT, row.names = FALSE)
