#!/usr/bin/env Rscript
# Reports slides whose content runs past the slide area (overflow at the bottom or the sides), for built decks.
# Usage: Rscript scripts/check-overflow.R [deck ...]     (decks are _site/slides/<deck>.html; default: all)
suppressPackageStartupMessages(library(chromote))
args <- commandArgs(TRUE)
decks <- if (length(args)) args else sub("\\.html$", "", basename(Sys.glob("_site/slides/*.html")))
js <- "
(async () => {
  const out = [];
  const cfg = Reveal.getConfig();
  const H = cfg.height, W = cfg.width;
  const slides = Reveal.getSlides();
  for (let i = 0; i < slides.length; i++) {
    const s = slides[i];
    const indices = Reveal.getIndices(s);
    Reveal.slide(indices.h, indices.v, 99);   // show all fragments
    await new Promise(r => setTimeout(r, 120));
    const scale = Reveal.getScale();
    const top = document.querySelector('.slides').getBoundingClientRect();
    const sr = s.getBoundingClientRect();
    let maxB = 0, maxR = 0, who = '';
    for (const el of s.querySelectorAll('*')) {
      if (el.closest('aside.notes') || el.closest('.slide-background')) continue;
      const cs = getComputedStyle(el);
      if (cs.display === 'none' || cs.visibility === 'hidden' || el.offsetParent === null && cs.position !== 'fixed') continue;
      const r = el.getBoundingClientRect();
      if (r.width === 0 || r.height === 0) continue;
      const b = (r.bottom - top.top) / scale, rt = (r.right - top.left) / scale;
      if (b > maxB) { maxB = b; who = el.tagName.toLowerCase() + (el.className && typeof el.className === 'string' ? '.' + el.className.split(' ')[0] : ''); }
      if (rt > maxR) maxR = rt;
    }
    const title = (s.querySelector('h1,h2') || {}).textContent || '';
    out.push({ n: i + 1, id: s.id || '', title: title.trim().slice(0, 50), bottom: Math.round(maxB), right: Math.round(maxR), H, W, who, scrollable: s.classList.contains('scrollable') });
  }
  return JSON.stringify(out);
})()"
b <- ChromoteSession$new(width = 1280, height = 720)
b$default_timeout <- 60
for (d in decks) {
  f <- normalizePath(file.path("_site", "slides", paste0(d, ".html")), mustWork = FALSE)
  if (!file.exists(f)) next
  b$Page$navigate(paste0("file://", f)); b$Page$loadEventFired(); Sys.sleep(2.5)
  r <- b$Runtime$evaluate(js, awaitPromise = TRUE, returnByValue = TRUE)
  s <- jsonlite::fromJSON(r$result$value)
  bad <- s[!s$scrollable & (s$bottom > s$H - 35 | s$right > s$W + 2), ]
  cat(sprintf("%-34s %3d slides, %d overflow\n", d, nrow(s), nrow(bad)))
  if (nrow(bad)) for (k in seq_len(nrow(bad))) cat(sprintf("   slide %2d '%s' bottom=%d/%d right=%d/%d (%s)\n", bad$n[k], bad$title[k], bad$bottom[k], bad$H[k], bad$right[k], bad$W[k], bad$who[k]))
}
b$close()
