#!/usr/bin/env Rscript
# Slides must contain content only: all styling comes from theme/ via _quarto.yml.
# Fails (exit 1) if a deck sets its own theme/css/format options, embeds a <style> block,
# or links an image that does not exist. Base R only, so it runs before any packages are installed.
source("scripts/deck-files.R")
slides <- Sys.glob("slides/*.qmd")
bad <- character()
for (f in slides) {
  x <- readLines(f, warn = FALSE, encoding = "UTF-8")
  end <- which(x == "---")[2]
  fm <- x[seq_len(end)]
  forbidden <- "^\\s*(theme|css|include-in-header|include-before-body|include-after-body|self-contained|embed-resources|logo|footer|slide-number|transition|bibliography):"
  hit <- grep(forbidden, fm, value = TRUE)
  if (length(hit)) bad <- c(bad, sprintf("%s: front matter sets %s (set it in _quarto.yml instead)",
                                          f, paste(trimws(sub(":.*", "", hit)), collapse = ", ")))
  if (any(grepl("<style|\\.scss|\\.css", x[-seq_len(end)])))
    bad <- c(bad, sprintf("%s: contains <style> or a stylesheet reference (put it in theme/mia.scss)", f))
  direct <- grep("webshot2?::|webshot\\(|library\\(webshot2\\)|biocDownloadStats\\(|biocPkgList\\(|pkgDownloadRank|read\\.delim\\(url",
                 x[-seq_len(end)], value = TRUE)
  if (length(direct)) bad <- c(bad, sprintf("%s: fetches live data directly; use the functions in R/live.R (e.g. live_screenshot(), live_bioc_download_stats()) so a failure falls back to cache/", f))
  missing <- referenced_images(f)[!file.exists(referenced_images(f))]
  if (length(missing)) bad <- c(bad, sprintf("%s: missing image(s): %s", f, paste(missing, collapse = ", ")))
}
if (length(bad)) { cat(bad, sep = "\n"); quit(status = 1) }
cat("OK:", length(slides), "slides follow the shared style\n")
