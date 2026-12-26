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

`category`: consoles, computers, arcade, native. `config`: pocket, file, jt.
Optional: `pin_version`, `url`, `"track": false` (do not read releases), `page` and `wiki` (own texts).

Give your repos the `analogizer` topic: the Action opens an issue for any that is not listed.
Repos in `exclude` never show up.

## New releases

The Action **Update cores** runs every 6 hours, or by hand from the Actions tab.
GitHub disables scheduled workflows of a public repository after 60 days without activity.

## Locally

    python3 tools/site/build.py --fetch
