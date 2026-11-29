# Helpers shared by check-slides.R and plan.R (base R only).
# Figure links in a deck are relative to slides/ (e.g. figures/foo.png), also when URL-encoded.
# Remote URLs that merely contain "figures/" (e.g. .../man/figures/x.png) are ignored.
referenced_images <- function(qmd) {
  x <- paste(readLines(qmd, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  m <- regmatches(x, gregexpr("(?<![A-Za-z0-9_./-])figures/[^\")}\\]\\s]+\\.[A-Za-z0-9]+", x, perl = TRUE))[[1]]
  unique(file.path("slides", vapply(m, URLdecode, "")))
}
