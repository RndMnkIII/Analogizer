# Analogizer website

A static website for Analogizer, ready for GitHub Pages. No build step, no dependencies, no API keys.

```
index.html  start.html  video.html  snac.html  cores.html  news.html  setup.html  hardware.html  jr.html  404.html
assets/css/site.css        theme (colours from Analogizer Toolbox)
assets/js/kb.js            knowledge base: the single source for tables, kit builder and the assistant
assets/js/i18n.js          language engine: EN | ES switch, detection and page translation
assets/js/i18n-es.js       Spanish translations of the page text (English text -> Spanish)
assets/js/assistant.js     Analogizer Jr., the assistant that answers questions (runs in the browser)
assets/js/jr.js            the pixel-art mascot: sprite engine, poses and animations (no image files)
assets/js/site.js          header, footer, tables, filters, news, kit builder
assets/img/                logo.svg and favicon.svg (the Analogizer symbol, same outline as the Toolbox core)
.nojekyll                  tells GitHub Pages to serve the files as they are
```

## Publish on GitHub Pages

The wiki is a separate repository and cannot serve custom CSS or JavaScript, so the site lives in the code repository.

In `RndMnkIII/Analogizer` the folder `docs/` already holds the product page (`docs/index.html`), so this site goes in its own sub-folder, `docs/guide/`:

1. Put this folder's contents in `docs/guide/` (so that `docs/guide/index.html` exists, next to `.nojekyll`).
2. Repository **Settings → Pages → Build and deployment → Deploy from a branch**, branch `main`, folder `/docs`. If the product page is already online, this is already set.
3. After a minute the site is at `https://rndmnkiii.github.io/Analogizer/guide/`. All links are relative, so it works under any sub-path. A custom sub-domain (for example `docs.analogizer-fpga.com`) is optional.
4. Keep the wiki as an archive, or replace its Home page with a link to the site. The product page can link to `guide/` too.

To test locally: `python3 -m http.server 8000` in this folder, then open http://localhost:8000.

## Keep it up to date

- **Cores, controllers, guns, news, FAQ:** edit `assets/js/kb.js` only. The tables, the kit builder and Analogizer Jr.’s answers all read from it. Text fields are `{en, es}`.
- **Add a core:** one entry in `cores` (`n` name, `v` version, `c` category, `s` SNAC ids, `u` release link, optional `note`).
- **Add a news item:** one entry in `news` (`kind`: `press`, `core` or `tool`; `date` as `YYYY-MM-DD`, `YYYY-MM` or empty).
- **Anything the wiki does not document** should be written as such (“not documented”), as the existing entries do. Analogizer Jr. repeats exactly what is in `kb.js`.

## Languages (English / Spanish)

The header has an **EN | ES** switch. The whole page, the tables, the kit builder and Analogizer Jr. follow it together. The first visit uses the browser language; the choice is then remembered (`localStorage`), and `?lang=es` or `?lang=en` forces one (handy for links).

- **Data-driven text** (cores, controllers, news, FAQ, the assistant) is already `{en, es}` in `kb.js`.
- **Page text** is written in English in the HTML files. In Spanish mode `i18n.js` looks up each text block in `i18n-es.js` (the English text is the key) and swaps it. A block with no entry simply stays in English, so nothing breaks.
- **Change or add a translation:** edit or add an entry in `assets/js/i18n-es.js`. The key must be the exact English text as it appears in the page (HTML tags included, whitespace is normalised). To list what is still untranslated, open any page with `?lang=es`, open the browser console and run `AzI18n.missing()` (text that is already Spanish because it comes from `kb.js` also shows up; ignore it).
- **Text written by `site.js`** (tabs, footer, labels) uses `T('English', 'Español')`.

## Things to check before publishing

- `assets/img/logo.svg` and `favicon.svg` use the Analogizer symbol with the same outline as the Toolbox core (`tools/logo_shape.py` in AnalogizerToolbox), cut widened a little for small sizes. Colour: `#00aefc`.
- The font (Space Grotesk, SIL OFL) loads from Google Fonts. To self-host it, download the files into `assets/fonts/` and swap the `<link>` for an `@font-face`.
- The Mega Drive Justifier entry comes from the author’s notes, not the public wiki. Confirm or remove it.
- The cores list is a snapshot of the wiki’s “Supported Cores” page; newer cores need adding.

## About Analogizer Jr.

The assistant is rule-based: it normalises the question, extracts display, controller, region and board revision, and fills in the kit from `kb.js`. It runs in the browser, in Spanish and English, with no running cost. When something is not in the knowledge base he says so instead of guessing.

The mascot is drawn in code (`assets/js/jr.js`) on a 40×38 pixel grid, so there are no image files to maintain. Each kind of answer has its own pose (see `jr.html` for the full sheet):

| Situation | Pose |
|---|---|
| Chat opens, hello | `wave` |
| You are typing | `listen` |
| Working out a kit / looking something up | `think` / `search` |
| Kit ready | `thumbs` |
| Needs your TV or your controller | `crt` / `pad` |
| Light guns | `aim` |
| Cores list, news, links | `point` |
| Documented explanation / handy tip | `explain` / `idea` |
| Not documented, nothing matches | `sorry` / `confused` |
| Thanks / start over | `love` / `wink` |
| A minute of silence | `sleep` |

To add a pose, add an entry to `POSES` in `jr.js` (eyes, brows, mouth, arms, optional prop and effects) and, if it should react to a kind of answer, map it in `assistant.js` (`FAQ_MOOD` for documented answers, the `mood` field of each reply). The page `jr.html?still` freezes the animations (handy for screenshots). Animations stop when the visitor has `prefers-reduced-motion` on.

A phase-2 option is to send unmatched questions to an LLM through a small proxy (for example a Cloudflare Worker that holds the API key, with rate limiting), giving it `kb.js` as context. It adds cost and the risk of wrong answers, so it is not included.
