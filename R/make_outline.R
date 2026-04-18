make_outline <- function(input = "index.qmd", output = "outline.md") {
  lines <- readLines(input, warn = FALSE)
  header_pattern <- "^([#]+)\\s+(.*)$"
  
  roman_nums <- function(n) toupper(as.roman(n))
  
  counter_top <- 0
  outline <- character(0)
  
  for (line in lines) {
    m   <- regexec(header_pattern, line)
    res <- regmatches(line, m)[[1]]
    
    if (length(res) > 0) {
      hashes <- res[2]
      title  <- res[3]
      level  <- nchar(hashes)
      
      if (level == 1) {
        counter_top <- counter_top + 1
        label <- paste0(roman_nums(counter_top), ".")
        outline <- c(outline, sprintf("- %s %s", label, title))
        
      } else {
        # 4 spaces per level below top
        indent <- paste(rep("    ", level - 1), collapse = "")
        outline <- c(outline, sprintf("%s- %s", indent, title))
      }
    }
  }
  
  writeLines(outline, output)
  message("Outline written to ", output)
}

