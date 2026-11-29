# Helpers for index.qmd (the home page): cards come from slides/*.qmd front matter; slides.yml only adds sections,
# order and descriptions. Needs only the 'yaml' package.
cfg <- yaml::read_yaml("slides.yml")
`%||%` <- function(a, b) if (is.null(a)) b else a
out <- "_site"   # decks that have been built there; a deck whose build failed is not linked
esc <- function(x) { x <- gsub("&", "&amp;", x, fixed = TRUE); x <- gsub("<", "&lt;", x, fixed = TRUE); gsub(">", "&gt;", x, fixed = TRUE) }

front_matter <- function(slug) {
  x <- readLines(file.path("slides", paste0(slug, ".qmd")), warn = FALSE, encoding = "UTF-8")
  end <- which(x == "---")[2]
  yaml::yaml.load(paste(x[2:(end - 1)], collapse = "\n"))
}
# The date shown on a card is the `date:` of the deck itself. An ISO date (2026-09-03) is shown as "3 Sep 2026";
# any other text (e.g. "September 2026") is shown as written.
deck_date <- function(fm) {
  d <- fm$date
  if (is.null(d) || !nzchar(as.character(d))) return("")
  d <- as.character(d)
  if (grepl("^\\d{4}-\\d{2}-\\d{2}$", d)) {
    p <- as.integer(strsplit(d, "-")[[1]])
    return(paste(p[3], month.abb[p[2]], p[1]))
  }
  if (grepl("^\\d{4}-\\d{2}$", d)) return(paste(month.abb[as.integer(substr(d, 6, 7))], substr(d, 1, 4)))
  d
}

# Sort key (yyyymmdd as a number) of a deck date (YYYY, YYYY-MM or YYYY-MM-DD); NA when the deck has no date.
date_key <- function(fm) {
  p <- as.integer(strsplit(as.character(fm$date %||% ""), "-")[[1]])
  if (!length(p) || is.na(p[1])) return(NA_real_)
  p <- c(p, 0L, 0L)[1:3]
  p[1] * 10000 + p[2] * 100 + p[3]
}
# Dated decks first, newest first; decks without a date keep their listed order after them.
by_date <- function(slugs) {
  k <- vapply(slugs, function(s) date_key(front_matter(s)), 0)
  slugs[order(is.na(k), -k, seq_along(slugs), na.last = TRUE)]
}

all_slugs <- sub("\\.qmd$", "", basename(Sys.glob("slides/*.qmd")))
# A deck whose build failed has no page: do not link to it (only checked when decks have been built at all)
built <- sub("\\.html$", "", basename(Sys.glob(file.path(out, "slides", "*.html"))))
if (length(built)) all_slugs <- intersect(all_slugs, built)
cards <- function(slugs, desc) {
  items <- vapply(slugs, function(s) {
    fm <- front_matter(s)
    title <- fm$title %||% fm$pagetitle %||% s
    sub <- desc[[s]] %||% fm$subtitle %||% ""
    date <- deck_date(fm)
    sprintf('<li data-q="%s"><a href="slides/%s.html" target="_blank" rel="noopener"><strong>%s</strong>%s%s</a></li>',
            esc(tolower(paste(title, sub, s))), s, esc(title),
            if (nzchar(sub)) sprintf("<span>%s</span>", esc(sub)) else "",
            if (nzchar(date)) sprintf("<time>%s</time>", date) else "")
  }, "")
  paste(items, collapse = "\n")
}
listed <- character()
sections <- character()
for (name in names(cfg$sections)) {
  sec <- cfg$sections[[name]]
  desc <- list()                      # an entry may be "- slug" or "- slug: description"
  slugs <- vapply(sec$slides, function(s) {
    if (is.list(s)) { desc[[names(s)]] <<- s[[1]]; names(s) } else s
  }, "")
  slugs <- by_date(intersect(slugs, all_slugs))  # deleted slides are dropped; dated ones sorted by date
  listed <- c(listed, slugs)
  if (length(slugs))
    sections <- c(sections, sprintf('<section><h2>%s</h2>%s<ul>\n%s\n</ul></section>', esc(name),
                                    if (!is.null(sec$description)) sprintf("<p class=\"lead\">%s</p>", esc(sec$description)) else "",
                                    cards(slugs, desc)))
}
rest <- setdiff(all_slugs, listed)
if (length(rest)) sections <- c(sections, sprintf('<section><h2>More</h2><ul>\n%s\n</ul></section>', cards(rest, list())))

icons <- list(
  "project website" = '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 3 2 12h3v8h5v-6h4v6h5v-8h3z"/></svg>',
  "github" = '<svg viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27s1.36.09 2 .27c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8z"/></svg>')
footer <- paste(vapply(names(cfg$links), function(n)
  sprintf('<a href="%s" title="%s">%s</a>', cfg$links[[n]], esc(n), icons[[tolower(n)]] %||% esc(n)), ""), collapse = "")


home <- list(title = cfg$title, intro = cfg$intro, logo = cfg$logo, sections = paste(sections, collapse = "\n"), footer = footer,
             n = length(all_slugs))
