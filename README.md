# Slides

Quarto (reveal.js) slides on microbiome data science and multi-omics with R/Bioconductor.
Published by GitHub Actions to GitHub Pages: a home page plus one self-contained HTML file per deck.

```
slides/<name>.qmd         one file per deck
slides/figures/            figures, shared by all decks (link them as figures/<file>)
references.bib            shared bibliography (applies to every deck)
theme/tokens.css          brand colours, light and dark   <- edit to restyle everything
theme/mia.scss            slide layout and reusable components (.card, .pill, .flow, .cta, ...)
theme/theme-toggle.html   light/dark toggle (button, or press "d")
_quarto.yml               options shared by all decks (theme, logo, footer, transitions, ...)
R/live.R                  live data helpers: screenshots and downloads that fall back to cache/
cache/                    last good copy of every live screenshot and download (commit it)
slides.yml                home page: sections, order, descriptions
index.qmd                 the home page (a Quarto file; cards come from the decks' front matter and slides.yml)
site/                     helpers and CSS of the home page (index.R, style.css)
scripts/check-slides.R    lint: decks may not set their own theme/CSS; images must exist
scripts/plan.R            CI build matrix: a hash per deck of the .qmd and the images it uses
DESCRIPTION               every R dependency (CRAN + current Bioconductor release)
```

## Adding or editing a deck

1. Create `slides/<name>.qmd` (use `YYYY-MM-DD-name`, or `YYYY-MM-name` if
   the day is unknown, for talks and courses; the home page shows the date from
   the name). Front matter needs only `title`, and optionally `subtitle`,
   `author`, `date`, and `execute:` options. **Do not** set `theme`, `css`,
   `logo`, `footer` or similar; they come from `_quarto.yml` and the check fails
   otherwise.
   Speaker notes go in a `::: notes` block at the end of every slide. The title slide cannot take a notes block
   (Quarto would add a blank slide); use `title-slide-attributes:` with `data-notes: "..."` in the front matter instead.
   Link to other decks with relative links, e.g. `[Data containers](data-containers.html)`.
2. Put images in `slides/figures/` (reuse existing ones, name them for what they show) and cite from `references.bib`.
3. Add any new R package to `DESCRIPTION`.
4. Optionally place it in a section in `slides.yml`; otherwise it appears under "More".
5. Preview: `quarto preview slides/<name>.qmd`. Press `d` to flip light/dark.

## Colours and modes

Brand colours: Bioconductor blue `#1a81c2`, Bioconductor green `#87b13f`, mia brown `#704214` (`theme/tokens.css`).
They are used unchanged for fills and accents in light and dark mode; only text uses lighter variants (`--*-ink`)
where a dark background needs the contrast. Every slide and the home page carry the blue-green-brown stripe at the top.
Light/dark follows the OS; press `d` (or the button, top left) to flip it.
Figures and screenshots get a white card in dark mode; add `{.no-card}` to an image to opt out.

## Live data and screenshots

Decks must not call `webshot()`, `BiocPkgTools::biocDownloadStats()` and the like directly (the check fails).
Add `source("../R/live.R")` in a hidden setup chunk and use `live_screenshot(url, name = ...)`,
`live_bioc_download_stats()`, `live_bioc_pkg_list()`, `live_bioc_pkg_rank(pkg)`, `live_read_delim(url)` or
`live_data(name, expr)` for anything else. Each tries the live source (screenshots wait up to 90 s, twice);
on success the result is saved in `cache/`, on failure the last good copy from `cache/` is used with a warning.
Only a never-cached failure stops a data call; a screenshot then shows a placeholder.
Run a local render and commit `cache/` to refresh the fallbacks; `LIVE_OFFLINE=true` uses the cache only.

## Build

On every push, each deck is built in its own job and cached on a hash of the deck, the images it links, and the shared files
(`_quarto.yml`, `theme/`, `assets/`, `references.bib`, `DESCRIPTION`). Editing a deck, or a figure it uses, rebuilds
that deck only (and the other decks using that figure); editing the theme or `DESCRIPTION` rebuilds all. Pull requests build but do not deploy.
Locally: `quarto render` (all decks), then `quarto render index.qmd` for the home page; output is in `_site/`.

Dependencies come from the Bioconductor release that matches the R version in CI (`r-version: release`).
