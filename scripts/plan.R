#!/usr/bin/env Rscript
# Prints the build matrix as JSON: one entry per deck with a hash of the deck and the images it uses.
# CI keys each deck's cache on this hash (plus the shared files), so a changed deck, or a changed
# figure, rebuilds exactly the decks that use it. Base R only.
source("scripts/deck-files.R")
slides <- Sys.glob("slides/*.qmd")
rows <- vapply(slides, function(f) {
  files <- c(f, referenced_images(f))
  files <- files[file.exists(files)]
  h <- tools::md5sum(sort(files))
  tf <- tempfile(); writeLines(paste(basename(names(h)), unname(h)), tf)
  hash <- unname(tools::md5sum(tf)); unlink(tf)
  sprintf('{"slide":"%s","hash":"%s"}', sub("\\.qmd$", "", basename(f)), hash)
}, "")
cat("[", paste(rows, collapse = ","), "]\n", sep = "")
