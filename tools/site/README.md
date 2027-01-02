# Core lists

Every core list (product pages EN/ES, guide, wiki table) is generated. Do not edit them by hand.

- `docs/data/cores.json`: hand-edited data (name, category, repo, controllers, notes).
- `docs/data/releases.json`: written by the Action (version and dates from GitHub releases).

## Add a core

Add an entry to `cores.json` and push to `main`:

```json
{ "name": "My core", "repo": "RndMnkIII/my-core", "category": "arcade", "config": "file",
  "snac": ["db15", "nes", "snes", "psx"], "note": { "en": "", "es": "" } }
```

`category`: consoles, computers, arcade, native. `config`: pocket, file, jt, fixed (nothing to configure).
Optional: `pin_version`, `url`, `"track": false` (do not read releases), `page` and `wiki` (own texts).

Give your repos the `analogizer` topic: the Action opens an issue for any that is not listed.
Repos in `exclude` never show up.

## New releases

The Action **Update cores** runs every 6 hours, or by hand from the Actions tab.
GitHub disables scheduled workflows of a public repository after 60 days without activity.

## Locally

    python3 tools/site/build.py --fetch

## News

Edit `docs/data/news.json` (GitHub web editor is fine) and commit to `main`. Add a block at the top of `"news"`,
followed by a comma:

```json
{
  "date": "2027-01-15",
  "kind": "press",
  "title": "Title of the article",
  "url": "https://example.com/article",
  "src": "RetroRGB",
  "sum": { "en": "What it says.", "es": "Qué cuenta." }
}
```

| Field | Value |
|---|---|
| `date` | `YYYY-MM-DD`, `YYYY-MM` or `""`; the pages sort by it, newest first |
| `kind` | `news` (general news) or `press` (article, video, review): section News & articles. `core` or `tool`: section New cores & tools |
| `title` | text, or `{ "en": "...", "es": "..." }` |
| `url` | link of the card |
| `src` | optional, shown next to the date |
| social icon | automatic: Reddit, X or YouTube, from the `url`; a `src` starting with `r/` also means Reddit |
| `sum` | summary; without `es` the English text is shown |

The guide home shows the three newest. The page updates a couple of minutes after the commit. If the file has a
mistake, the Action fails saying which entry, and the site keeps the previous news.
