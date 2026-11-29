# Robust access to live data (web pages, download statistics, ...) for the slides.
#
# Every function tries the live source first. If that works, the result is stored in cache/ (commit it!).
# If the source is unreachable, the last good copy from cache/ is used and a warning is printed, so a slow
# or unavailable website never breaks a build. Only if there is no cached copy either does a function fail
# (screenshots then fall back to a placeholder image rather than failing).
#
# Use from a deck (the working directory of a deck is slides/):
#
#   ```{r}
#   #| include: false
#   source("../R/live.R")
#   ```
#
#   live_screenshot("https://eurobioc2026.bioconductor.org/", name = "eurobioc2026-website")
#   df <- live_bioc_download_stats()
#
# Set the environment variable LIVE_OFFLINE=true to skip the live sources and use the cache only.

# ---- Locations ---------------------------------------------------------------------------------------------------

project_root <- function() {
  d <- Sys.getenv("QUARTO_PROJECT_DIR")
  if (nzchar(d)) return(normalizePath(d))
  d <- normalizePath(getwd())
  while (!file.exists(file.path(d, "_quarto.yml"))) {
    parent <- dirname(d)
    if (parent == d) stop("Could not find the project root (_quarto.yml)")
    d <- parent
  }
  d
}

cache_path <- function(type, file) {
  dir <- file.path(project_root(), "cache", type)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  file.path(dir, file)
}

live_offline <- function() tolower(Sys.getenv("LIVE_OFFLINE")) %in% c("true", "1", "yes")

# ---- Data --------------------------------------------------------------------------------------------------------

#' Evaluate `expr` (typically a download); cache the result, or fall back to the cached copy on failure.
#' @param name unique, file-system friendly name of this piece of data
live_data <- function(name, expr) {
  path <- cache_path("data", paste0(name, ".rds"))
  result <- NULL
  failure <- "offline mode"
  if (!live_offline()) {
    result <- tryCatch(expr, error = function(e) { failure <<- conditionMessage(e); NULL })
    if (!is.null(result)) {
      saveRDS(result, path)
      return(restore_methods(result))
    }
  }
  if (file.exists(path)) {
    warning(sprintf("live data '%s' unavailable (%s); using the copy cached on %s", name,
                    trimws(substr(failure, 1, 120)), format(file.mtime(path), "%Y-%m-%d")), call. = FALSE)
    return(restore_methods(readRDS(path)))
  }
  stop(sprintf("live data '%s' unavailable (%s) and there is no cached copy", name, failure), call. = FALSE)
}

# An object read back from the cache behaves like a live one only if the packages that define its classes are
# loaded: downloading a tibble loads 'tibble' as a side effect, reading it from disk does not, and without it
# `x[i, "col"]` silently returns a vector instead of a one-column table.
restore_methods <- function(x) {
  if (inherits(x, "tbl_df")) loadNamespace("tibble")
  if (inherits(x, "biocPkgList")) loadNamespace("BiocPkgTools")
  x
}

#' Tab-separated table from a URL, e.g. Bioconductor download statistics for one package and year.
live_read_delim <- function(url, name = NULL, ...) {
  name <- name %||% gsub("[^A-Za-z0-9._-]+", "-", sub("^https?://", "", url))
  live_data(name, utils::read.delim(url, ...))
}

live_bioc_download_stats <- function() live_data("bioc-download-stats", BiocPkgTools::biocDownloadStats())
live_bioc_pkg_list <- function() live_data("bioc-pkg-list", BiocPkgTools::biocPkgList())
live_bioc_pkg_rank <- function(pkg) live_data(paste0("bioc-pkg-rank-", pkg), BiocPkgTools::pkgDownloadRank(pkg))

# ---- Screenshots -------------------------------------------------------------------------------------------------

#' Screenshot of a web page, shown as a figure.
#'
#' The page is tried `tries` times, each allowed `timeout` seconds to load (chromote's own default of 10 s is
#' too short for many sites). A successful screenshot replaces the cached one in cache/screenshots/. When the
#' page cannot be captured, the cached screenshot is used; with none, a labelled placeholder is shown.
#'
#' @param name unique, file-system friendly name; names the cached file
#' @param cliprect optional c(top, left, width, height) crop, as in webshot2::webshot()
live_screenshot <- function(url, name, cliprect = NULL, vwidth = 992, vheight = 744,
                            delay = 2, timeout = 90, tries = 2) {
  path <- cache_path("screenshots", paste0(name, ".png"))
  failure <- "offline mode"
  if (!live_offline()) {
    failure <- "no attempt succeeded"
    tmp <- tempfile(fileext = ".png")
    # Headless Chrome happily screenshots its own error page, so check the page first
    if (!url_ok(url)) {
      tries <- 0
      failure <- "page not reachable (no connection, 404/410 or server error)"
    }
    for (i in seq_len(tries)) {
      ok <- tryCatch({
        capture_page(url, tmp, cliprect, vwidth, vheight, delay, timeout)
        file.exists(tmp) && file.size(tmp) > 0 && !is_blank_image(tmp)
      }, error = function(e) { failure <<- conditionMessage(e); FALSE })
      if (ok) {
        file.copy(tmp, path, overwrite = TRUE)
        return(knitr::include_graphics(path))
      }
    }
  }
  if (file.exists(path)) {
    warning(sprintf("screenshot of %s failed (%s); using the copy cached on %s", url,
                    trimws(substr(failure, 1, 120)), format(file.mtime(path), "%Y-%m-%d")), call. = FALSE)
  } else {
    warning(sprintf("screenshot of %s failed (%s) and there is no cached copy; showing a placeholder",
                    url, trimws(substr(failure, 1, 120))), call. = FALSE)
    ph <- tempfile(fileext = ".png")   # a placeholder is never kept as the "last good" copy
    placeholder_png(ph, url)
    return(knitr::include_graphics(ph))
  }
  knitr::include_graphics(path)
}

# A page that is still loading (or blocked) can come back as a blank image. Such a capture must never replace
# the last good copy, so treat an image with (almost) no variation in brightness as a failed attempt.
is_blank_image <- function(file) {
  px <- tryCatch({
    img <- magick::image_convert(magick::image_read(file), colorspace = "Gray")
    as.integer(magick::image_data(img, channels = "gray"))
  }, error = function(e) NULL)
  if (is.null(px)) return(file.size(file) < 6000)   # cannot inspect: fall back on file size
  stats::sd(px) < 3
}

# TRUE unless there is no connection, or the server says 404/410 or a 5xx error. 401/403 pass: some sites
# refuse scripts but serve browsers.
url_ok <- function(url, timeout = 30) {
  h <- tryCatch(curlGetHeaders(url, redirect = TRUE, timeout = timeout), error = function(e) NULL)
  if (is.null(h)) return(FALSE)
  status <- attr(h, "status")
  !(status %in% c(404L, 410L) || status >= 500L)
}

capture_page <- function(url, file, cliprect, vwidth, vheight, delay, timeout) {
  if (identical(Sys.getenv("CI"), "true") && is.null(getOption("live.chrome_args_set"))) {
    # GitHub runners need the sandbox disabled for headless Chrome
    chromote::set_chrome_args(c(chromote::default_chrome_args(), "--no-sandbox"))
    options(live.chrome_args_set = TRUE)
  }
  browser <- chromote::default_chromote_object()
  browser$default_timeout <- timeout
  args <- list(url = url, file = file, vwidth = vwidth, vheight = vheight, delay = delay, quiet = TRUE)
  if (!is.null(cliprect)) args$cliprect <- cliprect
  do.call(webshot2::webshot, args)
  invisible(file)
}

placeholder_png <- function(file, url) {
  grDevices::png(file, width = 992, height = 560)
  on.exit(grDevices::dev.off())
  graphics::par(mar = c(0, 0, 0, 0), bg = "#f3f7fa")
  graphics::plot.new()
  graphics::text(0.5, 0.58, "Screenshot not available", cex = 2.2, col = "#16222d", font = 2)
  graphics::text(0.5, 0.42, url, cex = 1.3, col = "#1a81c2")
}

`%||%` <- function(a, b) if (is.null(a)) b else a
