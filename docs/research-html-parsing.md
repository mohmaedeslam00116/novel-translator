# HTML Parsing Research: Chapter Extraction

## Recommendation

Use the `html` package (`pub.dev/packages/html`) as the parser — it is the standard pure-Dart DOM parser. For each target site, prefer site-specific CSS selectors; use `trafilatura`-style generic extraction only as a fallback. No maintained Dart port of Mozilla Readability exists, so a readability-style fallback must be reimplemented if needed.

## Library options

- `html` package: parses HTML into a `Document`; supports `querySelector`/`querySelectorAll` CSS selectors; pure Dart, all platforms. (pub.dev/packages/html)
- `trafilatura` (Dart port): generic main-text + metadata extraction with multiple output formats; built on `html`. Good fallback, but less precise than site selectors and may capture UI/boilerplate text. (pub.dev/packages/trafilatura)
- Readability-style: no maintained Dart port found; would require porting Mozilla Readability. Generic heuristics are less reliable on ad-heavy novel pages.

## Site-specific selectors

- Royal Road: `div.chapter-content` (RoyalRoadScraper, novelsave_sources). Must remove CSS-hidden anti-scrape messages.
- AO3: chapter body in `div#workskin` / `div.userstuff` (FanFicFare / ao3downloader). Extract `#chapters .userstuff`.
- Scribble Hub: `#chp_raw`; title `.chapter-title`.
- NovelFull: `div#chapter-content`; strip `h3, h2, .adsbygoogle, script, ins, .ads, .ads-holder`; title from `.chapter-text`.
- FreeWebNovel: `#article > p` (or `#article`); title `#main1 ... .top > span`.

## Heuristics

1. Try the site-specific selector first.
2. Strip `script`, `style`, ads, and hidden elements.
3. Fallback: `trafilatura` extract, or largest-text-block heuristic (max inner text among `article`/`div`/`main`, excluding `nav`/`aside`/`footer`).
4. Normalize HTML entities and whitespace; preserve paragraph breaks.

## Royal Road anti-scraping

Royal Road injects rotating "taken without permission" messages with randomly named CSS classes that are `display:none` via an inline `<style>` element. Naive text extraction includes them. Parse the inline style rules and drop elements whose classes are hidden. (Mozilla readability issue 984)

## Sources

- pub.dev/packages/html
- pub.dev/packages/trafilatura
- github.com/sgprinc/RoyalRoadScraper
- github.com/m-haisham/novelsave_sources (royalroad.py, scribblehub.py, novelfull.py)
- github.com/otvegg/novel-scraper (freewebnovel.py)
- github.com/nianeyna/ao3downloader (parse_soup.py)
- github.com/mozilla/readability (issue 984)
